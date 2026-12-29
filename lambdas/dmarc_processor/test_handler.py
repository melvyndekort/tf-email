"""Tests for the DMARC/TLS-RPT processor Lambda handler."""

import os
from unittest.mock import MagicMock, Mock, patch

from parsedmarc import InvalidDMARCReport

import handler as handler_module
from handler import _ntfy_token, handler


def _s3_event(bucket="test-bucket", key="dmarc/report.xml"):
    """Build a minimal S3-triggered Lambda event for one object."""
    return {"Records": [{"s3": {"bucket": {"name": bucket}, "object": {"key": key}}}]}


@patch("handler.parse_report_file")
@patch("handler._s3")
def test_handler_clean_aggregate_report_sends_no_alert(mock_s3, mock_parse):
    """A fully-passing aggregate record produces no finding and no alert."""
    mock_s3.return_value.get_object.return_value = {
        "Body": Mock(read=lambda: b"<xml/>")
    }
    mock_parse.return_value = {
        "report_type": "aggregate",
        "report": {
            "report_metadata": {"org_name": "google.com"},
            "records": [
                {
                    "count": 10,
                    "source": {"ip_address": "1.2.3.4"},
                    "alignment": {"spf": True, "dkim": True, "dmarc": True},
                    "policy_evaluated": {
                        "disposition": "none",
                        "spf": "pass",
                        "dkim": "pass",
                    },
                }
            ],
        },
    }

    with patch("handler._notify") as mock_notify:
        result = handler(_s3_event(), None)

    mock_notify.assert_not_called()
    assert result["findings"] == 0


@patch("handler.parse_report_file")
@patch("handler._s3")
def test_handler_failing_aggregate_record_sends_alert(mock_s3, mock_parse):
    """A rejected/misaligned aggregate record produces exactly one alert."""
    mock_s3.return_value.get_object.return_value = {
        "Body": Mock(read=lambda: b"<xml/>")
    }
    mock_parse.return_value = {
        "report_type": "aggregate",
        "report": {
            "report_metadata": {"org_name": "evil.example"},
            "policy_published": {"domain": "melvyn.dev"},
            "records": [
                {
                    "count": 3,
                    "source": {"ip_address": "9.9.9.9"},
                    "alignment": {"spf": False, "dkim": False, "dmarc": False},
                    "policy_evaluated": {
                        "disposition": "reject",
                        "spf": "fail",
                        "dkim": "fail",
                    },
                }
            ],
        },
    }

    with patch("handler._notify") as mock_notify:
        result = handler(_s3_event(), None)

    mock_notify.assert_called_once()
    assert "for melvyn.dev from 9.9.9.9" in mock_notify.call_args.args[1]
    assert result["findings"] == 1


@patch("handler.parse_report_file")
@patch("handler._s3")
def test_handler_smtp_tls_failures_send_alert(mock_s3, mock_parse):
    """A TLS-RPT report with failed sessions produces exactly one alert."""
    mock_s3.return_value.get_object.return_value = {"Body": Mock(read=lambda: b"{}")}
    mock_parse.return_value = {
        "report_type": "smtp_tls",
        "report": {
            "organization_name": "outlook.com",
            "policies": [
                {
                    "policy_domain": "mdekort.nl",
                    "failed_session_count": 2,
                    "successful_session_count": 100,
                }
            ],
        },
    }

    with patch("handler._notify") as mock_notify:
        result = handler(_s3_event(key="dmarc/tlsrpt.json"), None)

    mock_notify.assert_called_once()
    assert result["findings"] == 1


@patch("handler.parse_report_file")
@patch("handler._s3")
def test_handler_unparseable_report_does_not_raise(mock_s3, mock_parse):
    """An unparseable object is logged and skipped, not raised."""
    mock_s3.return_value.get_object.return_value = {
        "Body": Mock(read=lambda: b"garbage")
    }
    mock_parse.side_effect = InvalidDMARCReport("not a report")

    result = handler(_s3_event(), None)

    assert result["findings"] == 0


def test_notify_posts_to_ntfy_with_auth_header():
    """_notify builds the request with the ntfy token as a bearer header."""
    with (
        patch.dict(os.environ, {"NTFY_URL": "https://ntfy.mdekort.nl/mail-alerts"}),
        patch("handler._ntfy_token", return_value="secret-token"),
        patch("handler.requests.post") as mock_post,
    ):
        mock_post.return_value = MagicMock(raise_for_status=lambda: None)
        handler_module._notify("title", "message")  # pylint: disable=protected-access

    _, kwargs = mock_post.call_args
    assert mock_post.call_args.args[0] == "https://ntfy.mdekort.nl/mail-alerts"
    assert kwargs["headers"]["Authorization"] == "Bearer secret-token"


def test_ntfy_token_reads_decrypted_ssm_parameter():
    """The token comes from SSM with decryption and is cached after the first read."""
    _ntfy_token.cache_clear()
    with patch("handler._ssm") as mock_ssm:
        mock_ssm.return_value.get_parameter.return_value = {
            "Parameter": {"Value": "secret-token"}
        }
        assert _ntfy_token() == "secret-token"
        assert _ntfy_token() == "secret-token"
    mock_ssm.return_value.get_parameter.assert_called_once()
    assert (
        mock_ssm.return_value.get_parameter.call_args.kwargs["WithDecryption"] is True
    )
    _ntfy_token.cache_clear()
