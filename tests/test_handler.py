"""Tests for the delivery Lambda's relay behavior."""

import importlib
import smtplib
from unittest.mock import MagicMock, patch

import pytest

from mail_delivery import handler
from mail_delivery.handler import lambda_handler


def ses_notification():
    """Build the SES notification the state machine passes to the Lambda."""
    return {
        "mail": {"source": "sender@example.com"},
        "receipt": {
            "recipients": ["melvyn@mdekort.nl"],
            "action": {"bucketName": "mdekort-mail-123", "objectKey": "inbound/abc"},
        },
    }


@pytest.fixture(name="relay")
def relay_fixture():
    """Fake S3, TLS context and SMTP; yields the three mocks."""
    body = MagicMock()
    body.read.return_value = b"raw mail bytes"
    with (
        patch.object(handler, "_s3") as s3,
        patch("mail_delivery.handler.get_tls_context") as tls,
        patch("smtplib.SMTP") as smtp,
    ):
        s3.return_value.get_object.return_value = {"Body": body}
        smtp.return_value.__enter__.return_value.sendmail.return_value = {}
        yield s3, tls, smtp


def test_delivers_mail_from_s3_over_starttls(relay):
    """The raw message is fetched from S3 and relayed via STARTTLS+sendmail."""
    s3, tls, smtp = relay

    lambda_handler(ses_notification(), {})

    s3.return_value.get_object.assert_called_once_with(
        Bucket="mdekort-mail-123", Key="inbound/abc"
    )
    smtp.assert_called_once_with("smtp.mdekort.nl", 2525, timeout=20)
    session = smtp.return_value.__enter__.return_value
    session.starttls.assert_called_once_with(context=tls.return_value)
    session.sendmail.assert_called_once_with(
        "sender@example.com", ["melvyn@mdekort.nl"], b"raw mail bytes"
    )


def test_refused_recipient_5xx_is_permanent(relay):
    """A 5xx refusal raises PermanentDeliveryError (no point retrying)."""
    _, _, smtp = relay
    session = smtp.return_value.__enter__.return_value
    session.sendmail.return_value = {"melvyn@mdekort.nl": (550, b"unknown user")}

    with pytest.raises(handler.PermanentDeliveryError, match="refused"):
        lambda_handler(ses_notification(), {})


def test_refused_recipient_4xx_is_transient(relay):
    """A 4xx refusal raises TransientDeliveryError (Step Functions will retry)."""
    _, _, smtp = relay
    session = smtp.return_value.__enter__.return_value
    session.sendmail.return_value = {"melvyn@mdekort.nl": (450, b"mailbox busy")}

    with pytest.raises(handler.TransientDeliveryError, match="refused"):
        lambda_handler(ses_notification(), {})


def test_sendmail_raising_smtprecipientsrefused_5xx_is_permanent(relay):
    """smtplib raising SMTPRecipientsRefused directly (all refused) is classified too."""
    _, _, smtp = relay
    session = smtp.return_value.__enter__.return_value
    session.sendmail.side_effect = smtplib.SMTPRecipientsRefused(
        {"melvyn@mdekort.nl": (554, b"relay access denied")}
    )

    with pytest.raises(handler.PermanentDeliveryError):
        lambda_handler(ses_notification(), {})


def test_connection_error_is_transient(relay):
    """A connection-level failure raises TransientDeliveryError."""
    _, _, smtp = relay
    smtp.side_effect = OSError("connection refused")

    with pytest.raises(handler.TransientDeliveryError):
        lambda_handler(ses_notification(), {})


def test_smtp_response_exception_5xx_is_permanent(relay):
    """A bare SMTPResponseException (e.g. during STARTTLS) is classified by code."""
    _, _, smtp = relay
    session = smtp.return_value.__enter__.return_value
    session.starttls.side_effect = smtplib.SMTPResponseException(530, b"must issue a STARTTLS")

    with pytest.raises(handler.PermanentDeliveryError):
        lambda_handler(ses_notification(), {})


def test_smtp_response_exception_4xx_is_transient(relay):
    """A bare SMTPResponseException with a 4xx code is transient."""
    _, _, smtp = relay
    session = smtp.return_value.__enter__.return_value
    session.starttls.side_effect = smtplib.SMTPResponseException(451, b"temporary failure")

    with pytest.raises(handler.TransientDeliveryError):
        lambda_handler(ses_notification(), {})


def test_relay_host_and_port_from_env(relay, monkeypatch):
    """RELAY_HOST/RELAY_PORT env vars override the defaults."""
    _, _, smtp = relay
    monkeypatch.setenv("RELAY_HOST", "other.example.com")
    monkeypatch.setenv("RELAY_PORT", "9999")

    lambda_handler(ses_notification(), {})

    smtp.assert_called_once_with("other.example.com", 9999, timeout=20)


def test_get_tls_context_is_cached():
    """SSM is only queried once per container lifetime for the cert/key."""
    handler.get_tls_context.cache_clear()
    with (
        patch.object(handler, "_ssm") as ssm,
        patch("ssl.create_default_context"),
        patch("builtins.open", MagicMock()),
    ):
        ssm.return_value.get_parameter.return_value = {"Parameter": {"Value": "dummy"}}

        assert handler.get_tls_context() is handler.get_tls_context()
        assert ssm.return_value.get_parameter.call_count == 2

    handler.get_tls_context.cache_clear()


@pytest.mark.parametrize("name", ["s3", "ssm"])
def test_aws_clients_are_cached(name):
    """Each boto3 client is created once per container."""
    factory = getattr(handler, f"_{name}")
    factory.cache_clear()
    with patch("boto3.client") as client:
        assert factory() is factory()
    client.assert_called_once_with(name)
    factory.cache_clear()


@pytest.mark.parametrize("function_name, fetches", [("mail-delivery", 2), (None, 0)])
def test_tls_context_is_built_during_init_only_in_lambda(
    monkeypatch, function_name, fetches
):
    """Importing the module inside Lambda loads the certificate; elsewhere it does not."""
    if function_name:
        monkeypatch.setenv("AWS_LAMBDA_FUNCTION_NAME", function_name)
    else:
        monkeypatch.delenv("AWS_LAMBDA_FUNCTION_NAME", raising=False)

    with (
        patch("boto3.client") as client,
        patch("ssl.create_default_context"),
        patch("builtins.open", MagicMock()),
    ):
        client.return_value.get_parameter.return_value = {
            "Parameter": {"Value": "dummy"}
        }
        importlib.reload(handler)

        assert client.return_value.get_parameter.call_count == fetches

    monkeypatch.delenv("AWS_LAMBDA_FUNCTION_NAME", raising=False)
    importlib.reload(handler)
