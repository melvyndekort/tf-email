"""Lambda that relays one inbound SES mail from S3 to home Postfix over mutual TLS."""

import os
import smtplib
import ssl
from functools import cache

import boto3

CERT_PARAM = "/email/delivery/client-cert"
KEY_PARAM = "/email/delivery/client-key"
CERT_PATH = "/tmp/client.pem"
KEY_PATH = "/tmp/client.key"


@cache
def _s3():
    return boto3.client("s3")


@cache
def _ssm():
    return boto3.client("ssm")


@cache
def get_tls_context():
    """Build (and cache for the container's lifetime) the mutual-TLS context.

    Verifies the relay's server certificate (Let's Encrypt, via the default
    trust store) and presents the Lambda's own client certificate, which
    Postfix pins by public-key fingerprint.
    """
    for name, path in ((CERT_PARAM, CERT_PATH), (KEY_PARAM, KEY_PATH)):
        parameter = _ssm().get_parameter(Name=name, WithDecryption=True)["Parameter"]
        with open(path, "w", encoding="utf-8") as f:
            f.write(parameter["Value"])

    ctx = ssl.create_default_context()
    ctx.load_cert_chain(CERT_PATH, KEY_PATH)
    return ctx


if os.environ.get("AWS_LAMBDA_FUNCTION_NAME"):
    get_tls_context()


class PermanentDeliveryError(Exception):
    """A recipient or the server permanently rejected the mail (5xx).

    Retrying would not help; Step Functions is configured to skip its retry
    loop for this error and dead-letter immediately.
    """


class TransientDeliveryError(Exception):
    """A temporary failure (4xx, connection error); retrying may succeed."""


def _raise_for_refused(refused):
    """Raise Permanent/TransientDeliveryError based on the refusal codes."""
    if all(500 <= code < 600 for code, _ in refused.values()):
        raise PermanentDeliveryError(f"recipients refused: {refused}")
    raise TransientDeliveryError(f"recipients refused: {refused}")


def lambda_handler(event, _context):
    """Deliver the mail described by an SES notification. Raises on any failure."""
    receipt = event["receipt"]
    action = receipt["action"]
    raw = (
        _s3()
        .get_object(Bucket=action["bucketName"], Key=action["objectKey"])["Body"]
        .read()
    )

    host = os.environ.get("RELAY_HOST", "smtp.mdekort.nl")
    port = int(os.environ.get("RELAY_PORT", "2525"))
    try:
        with smtplib.SMTP(host, port, timeout=20) as smtp:
            smtp.starttls(context=get_tls_context())
            refused = smtp.sendmail(event["mail"]["source"], receipt["recipients"], raw)
    except smtplib.SMTPRecipientsRefused as exc:
        _raise_for_refused(exc.recipients)
    except smtplib.SMTPResponseException as exc:
        if 500 <= exc.smtp_code < 600:
            raise PermanentDeliveryError(str(exc)) from exc
        raise TransientDeliveryError(str(exc)) from exc
    except (smtplib.SMTPException, OSError) as exc:
        raise TransientDeliveryError(str(exc)) from exc

    if refused:
        _raise_for_refused(refused)
