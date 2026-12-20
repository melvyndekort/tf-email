"""Tests for the delivery Lambda: parsing, policy, and relay behavior."""

import json
from unittest.mock import MagicMock, patch

import pytest

from mail_delivery import handler
from mail_delivery.handler import deliver, lambda_handler, parse_notification


def ses_notification(virus_status="PASS", source="sender@example.com", recipients=None):
    return {
        "mail": {"source": source},
        "receipt": {
            "virusVerdict": {"status": virus_status},
            "recipients": recipients or ["melvyn@mdekort.nl"],
            "action": {"bucketName": "mdekort-mail-123", "objectKey": "inbound/abc"},
        },
    }


# --- parse_notification -----------------------------------------------------


def test_parse_notification_sns_envelope():
    """An SNS envelope with a JSON-encoded Message field is unwrapped."""
    note = ses_notification()
    body = json.dumps({"Type": "Notification", "Message": json.dumps(note)})
    assert parse_notification(body) == note


def test_parse_notification_raw():
    """A raw SES notification (no SNS envelope) is returned as-is."""
    note = ses_notification()
    assert parse_notification(json.dumps(note)) == note


# --- deliver ------------------------------------------------------------


def test_deliver_skips_virus_fail():
    """A FAIL virus verdict is dropped without touching S3 or SMTP."""
    note = ses_notification(virus_status="FAIL")
    with patch.object(handler, "_s3") as mock_s3, patch("smtplib.SMTP") as mock_smtp:
        deliver(note, "smtp.mdekort.nl", 2525)
        mock_s3.assert_not_called()
        mock_smtp.assert_not_called()


def test_deliver_success():
    """A clean message is fetched from S3 and relayed via STARTTLS+sendmail."""
    note = ses_notification()
    mock_body = MagicMock()
    mock_body.read.return_value = b"raw mail bytes"

    with patch.object(handler, "_s3") as mock_s3_fn, patch(
        "mail_delivery.handler.get_tls_context"
    ) as mock_ctx, patch("smtplib.SMTP") as mock_smtp_cls:
        mock_s3_fn.return_value.get_object.return_value = {"Body": mock_body}
        smtp_instance = mock_smtp_cls.return_value.__enter__.return_value
        smtp_instance.sendmail.return_value = {}

        deliver(note, "smtp.mdekort.nl", 2525)

        mock_s3_fn.return_value.get_object.assert_called_once_with(
            Bucket="mdekort-mail-123", Key="inbound/abc"
        )
        smtp_instance.starttls.assert_called_once_with(context=mock_ctx.return_value)
        smtp_instance.sendmail.assert_called_once_with(
            "sender@example.com", ["melvyn@mdekort.nl"], b"raw mail bytes"
        )


def test_deliver_raises_on_refused_recipients():
    """Any refused recipient raises so the SQS message is retried."""
    note = ses_notification()
    mock_body = MagicMock()
    mock_body.read.return_value = b"raw mail bytes"

    with patch.object(handler, "_s3") as mock_s3_fn, patch(
        "mail_delivery.handler.get_tls_context"
    ), patch("smtplib.SMTP") as mock_smtp_cls:
        mock_s3_fn.return_value.get_object.return_value = {"Body": mock_body}
        smtp_instance = mock_smtp_cls.return_value.__enter__.return_value
        smtp_instance.sendmail.return_value = {"melvyn@mdekort.nl": (550, b"unknown user")}

        with pytest.raises(RuntimeError, match="refused"):
            deliver(note, "smtp.mdekort.nl", 2525)


# --- lambda_handler -------------------------------------------------------


def test_lambda_handler_empty_records():
    """An empty batch is a no-op success with no failures."""
    assert lambda_handler({"Records": []}, {}) == {"batchItemFailures": []}


def test_lambda_handler_success_reports_no_failures():
    """A successfully delivered record produces an empty failures list."""
    note = ses_notification()
    body = json.dumps(note)
    event = {"Records": [{"messageId": "msg-1", "body": body}]}

    with patch("mail_delivery.handler.deliver") as mock_deliver:
        mock_deliver.return_value = None
        result = lambda_handler(event, {})

    assert result == {"batchItemFailures": []}
    mock_deliver.assert_called_once()


def test_lambda_handler_failure_reports_item_failure():
    """A record whose delivery raises is reported as a batch item failure."""
    event = {"Records": [{"messageId": "msg-1", "body": json.dumps(ses_notification())}]}

    with patch("mail_delivery.handler.deliver", side_effect=RuntimeError("boom")):
        result = lambda_handler(event, {})

    assert result == {"batchItemFailures": [{"itemIdentifier": "msg-1"}]}


def test_lambda_handler_malformed_body_is_a_failure_not_a_crash():
    """Invalid JSON in a record body fails that record instead of raising."""
    event = {"Records": [{"messageId": "msg-1", "body": "not json"}]}

    result = lambda_handler(event, {})

    assert result == {"batchItemFailures": [{"itemIdentifier": "msg-1"}]}


def test_lambda_handler_mixed_batch():
    """One failing record doesn't stop the rest of the batch from processing."""
    good = {"messageId": "good", "body": json.dumps(ses_notification())}
    bad = {"messageId": "bad", "body": "not json"}
    event = {"Records": [good, bad]}

    with patch("mail_delivery.handler.deliver") as mock_deliver:
        mock_deliver.return_value = None
        result = lambda_handler(event, {})

    assert result == {"batchItemFailures": [{"itemIdentifier": "bad"}]}


def test_lambda_handler_respects_relay_host_port_env(monkeypatch):
    """RELAY_HOST/RELAY_PORT env vars override the defaults."""
    monkeypatch.setenv("RELAY_HOST", "other.example.com")
    monkeypatch.setenv("RELAY_PORT", "9999")
    event = {"Records": [{"messageId": "msg-1", "body": json.dumps(ses_notification())}]}

    with patch("mail_delivery.handler.deliver") as mock_deliver:
        mock_deliver.return_value = None
        lambda_handler(event, {})

    mock_deliver.assert_called_once_with(ses_notification(), "other.example.com", 9999)


# --- get_tls_context --------------------------------------------------------


def test_get_tls_context_is_cached():
    """SSM is only queried once per container lifetime for the cert/key."""
    handler.TLS_CONTEXT = None
    handler.SSM = MagicMock()
    handler.SSM.get_parameter.return_value = {"Parameter": {"Value": "dummy"}}

    with patch("ssl.create_default_context") as mock_ctx, patch("builtins.open", MagicMock()):
        first = handler.get_tls_context()
        second = handler.get_tls_context()

    assert first is second
    assert handler.SSM.get_parameter.call_count == 2  # cert + key, once each

    handler.TLS_CONTEXT = None
    handler.SSM = None
