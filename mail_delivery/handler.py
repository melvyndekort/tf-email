"""SQS-triggered Lambda that relays inbound SES mail to home Postfix over mutual TLS."""

import json
import os
import smtplib
import ssl

import boto3

S3 = None
SSM = None
TLS_CONTEXT = None

CERT_PARAM = "/email/delivery/client-cert"
KEY_PARAM = "/email/delivery/client-key"
CERT_PATH = "/tmp/client.pem"
KEY_PATH = "/tmp/client.key"

# Retry delay in minutes after the 1st, 2nd, ... failed delivery (about 6 hours
# in total). Once exhausted the queue's default visibility timeout applies and
# maxReceiveCount then moves the message to the dead-letter queue.
BACKOFF_MINUTES = (5, 5, 5, 10, 10, 10, 15, 15, 15, 30, 30, 30, 60, 60, 60)

SQS = None


def _s3():
    global S3
    if S3 is None:
        S3 = boto3.client("s3")
    return S3


def _ssm():
    global SSM
    if SSM is None:
        SSM = boto3.client("ssm")
    return SSM


def _sqs():
    global SQS
    if SQS is None:
        SQS = boto3.client("sqs")
    return SQS


def backoff_seconds(receive_count):
    """Seconds to wait before retrying after the given (1-based) receive, or None."""
    if 1 <= receive_count <= len(BACKOFF_MINUTES):
        return BACKOFF_MINUTES[receive_count - 1] * 60
    return None


def schedule_retry(record):
    """Delay the redelivery of a failed record according to BACKOFF_MINUTES."""
    delay = backoff_seconds(
        int(record.get("attributes", {}).get("ApproximateReceiveCount", 0))
    )
    if delay is None:
        return
    _, _, _, region, account, name = record["eventSourceARN"].split(":")
    _sqs().change_message_visibility(
        QueueUrl=f"https://sqs.{region}.amazonaws.com/{account}/{name}",
        ReceiptHandle=record["receiptHandle"],
        VisibilityTimeout=delay,
    )


def get_tls_context():
    """Build (and cache for the container's lifetime) the mutual-TLS context.

    Verifies the relay's server certificate (Let's Encrypt, via the default
    trust store) and presents the Lambda's own client certificate, which
    Postfix pins by public-key fingerprint.
    """
    global TLS_CONTEXT
    if TLS_CONTEXT is not None:
        return TLS_CONTEXT

    cert = _ssm().get_parameter(Name=CERT_PARAM, WithDecryption=True)["Parameter"][
        "Value"
    ]
    key = _ssm().get_parameter(Name=KEY_PARAM, WithDecryption=True)["Parameter"][
        "Value"
    ]
    with open(CERT_PATH, "w") as f:
        f.write(cert)
    with open(KEY_PATH, "w") as f:
        f.write(key)

    ctx = ssl.create_default_context()
    ctx.load_cert_chain(CERT_PATH, KEY_PATH)
    TLS_CONTEXT = ctx
    return TLS_CONTEXT


def parse_notification(body):
    """Extract the SES notification from an SQS record body.

    The body is either the raw SES notification (if the SNS subscription
    delivers raw messages) or an SNS envelope wrapping it in a "Message"
    field (JSON-encoded string).
    """
    decoded = json.loads(body)
    if "Message" in decoded:
        return json.loads(decoded["Message"])
    return decoded


def deliver(notification, host, port):
    """Fetch the raw mail from S3 and relay it to Postfix. Raises on any failure."""
    mail = notification["mail"]
    receipt = notification["receipt"]

    if receipt.get("virusVerdict", {}).get("status") == "FAIL":
        return  # policy: silently drop infected mail

    action = receipt["action"]
    raw = (
        _s3()
        .get_object(Bucket=action["bucketName"], Key=action["objectKey"])["Body"]
        .read()
    )

    with smtplib.SMTP(host, port, timeout=20) as smtp:
        smtp.starttls(context=get_tls_context())
        refused = smtp.sendmail(mail["source"], receipt["recipients"], raw)
    if refused:
        raise RuntimeError(f"recipients refused: {refused}")


def lambda_handler(event, context):
    host = os.environ.get("RELAY_HOST", "smtp.mdekort.nl")
    port = int(os.environ.get("RELAY_PORT", "2525"))

    failures = []
    for record in event.get("Records", []):
        try:
            notification = parse_notification(record["body"])
            deliver(notification, host, port)
        except Exception as e:  # noqa: BLE001 - any failure means "retry this message"
            print(f"delivery failed for {record.get('messageId')}: {e}")
            failures.append({"itemIdentifier": record["messageId"]})
            try:
                schedule_retry(record)
            except Exception as retry_err:  # noqa: BLE001 - fall back to the queue's default delay
                print(
                    f"could not schedule backoff for {record.get('messageId')}: {retry_err}"
                )

    return {"batchItemFailures": failures}
