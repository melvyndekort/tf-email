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
    with smtplib.SMTP(host, port, timeout=20) as smtp:
        smtp.starttls(context=get_tls_context())
        refused = smtp.sendmail(event["mail"]["source"], receipt["recipients"], raw)
    if refused:
        raise RuntimeError(f"recipients refused: {refused}")
