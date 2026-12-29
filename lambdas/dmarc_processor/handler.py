"""DMARC/TLS-RPT report processing Lambda handler.

Parses reports with parsedmarc (OSS) and sends a ntfy alert only when a
report shows something worth looking at — no metrics, no dashboard.
"""

import logging
import os
import tempfile
from functools import cache

import boto3
import requests
from parsedmarc import InvalidDMARCReport, ParserError, parse_report_file

LOGGER = logging.getLogger()
LOGGER.setLevel(logging.INFO)

NTFY_TOKEN_PARAM = "/email/dmarc/ntfy-token"


@cache
def _s3():
    return boto3.client("s3")


@cache
def _ssm():
    return boto3.client("ssm")


@cache
def _ntfy_token():
    return _ssm().get_parameter(Name=NTFY_TOKEN_PARAM, WithDecryption=True)[
        "Parameter"
    ]["Value"]


def _notify(title, message):
    """Send one alert to ntfy. Logs but never raises on a notify failure."""
    url = os.environ["NTFY_URL"]
    try:
        response = requests.post(
            url,
            data=message.encode("utf-8"),
            headers={
                "Title": title,
                "Priority": "high",
                "Tags": "warning,email",
                "Authorization": f"Bearer {_ntfy_token()}",
            },
            timeout=10,
        )
        response.raise_for_status()
    except requests.RequestException as exc:
        LOGGER.error("Failed to send ntfy alert: %s", exc)


def _aggregate_findings(report):
    """Return a list of human-readable findings for one aggregate report's bad records."""
    findings = []
    metadata = report.get("report_metadata", {})
    domain = report.get("policy_published", {}).get("domain", "unknown")
    for record in report.get("records", []):
        policy = record.get("policy_evaluated", {})
        alignment = record.get("alignment", {})
        disposition = policy.get("disposition", "none")
        if disposition != "none" or not alignment.get("dmarc", True):
            source = record.get("source", {})
            findings.append(
                f"{metadata.get('org_name', 'unknown')} reported {record.get('count', '?')} "
                f"email(s) for {domain} from {source.get('ip_address', 'unknown')} "
                f"(disposition={disposition}, spf={policy.get('spf')}, dkim={policy.get('dkim')})"
            )
    return findings


def _smtp_tls_findings(report):
    """Return a list of human-readable findings for one SMTP TLS report's failures."""
    findings = []
    for policy in report.get("policies", []):
        failures = policy.get("failed_session_count", 0)
        if failures:
            findings.append(
                f"{report.get('organization_name', 'unknown')} reported {failures} "
                f"failed TLS session(s) for {policy.get('policy_domain', 'unknown')}"
            )
    return findings


def _process_s3_object(bucket, key):
    """Download, parse, and alert on one report object. Returns the finding count."""
    LOGGER.info("Processing report: %s", key)
    raw = _s3().get_object(Bucket=bucket, Key=key)["Body"].read()

    with tempfile.NamedTemporaryFile(delete=False) as tmp:
        tmp.write(raw)
        tmp_path = tmp.name

    try:
        results = parse_report_file(tmp_path, always_use_local_files=True)
    finally:
        os.unlink(tmp_path)

    report = results.get("report")
    report_type = results.get("report_type")

    findings = []
    if report_type == "aggregate":
        findings = _aggregate_findings(report)
    elif report_type == "smtp_tls":
        findings = _smtp_tls_findings(report)
    else:
        LOGGER.info("No actionable report type found in %s (type=%s)", key, report_type)

    if findings:
        LOGGER.warning("Findings in %s: %s", key, findings)
        _notify(f"DMARC/TLS-RPT alert ({key})", "\n".join(findings))
    else:
        LOGGER.info("Report %s is clean, nothing to alert on", key)

    return len(findings)


def handler(event, _context):
    """Process DMARC/TLS-RPT reports from S3 events."""
    total_findings = 0
    for record in event["Records"]:
        bucket = record["s3"]["bucket"]["name"]
        key = record["s3"]["object"]["key"]
        try:
            total_findings += _process_s3_object(bucket, key)
        except (InvalidDMARCReport, ParserError) as exc:
            LOGGER.error("Could not parse %s as a DMARC/TLS-RPT report: %s", key, exc)
        except Exception as exc:  # pylint: disable=broad-except
            LOGGER.error("Error processing %s: %s", key, str(exc))
            raise

    return {"statusCode": 200, "findings": total_findings}
