resource "aws_ssm_parameter" "delivery_client_cert" {
  name  = "/email/delivery/client-cert"
  type  = "SecureString"
  value = local.secrets.delivery_client_cert
}

resource "aws_ssm_parameter" "delivery_client_key" {
  name  = "/email/delivery/client-key"
  type  = "SecureString"
  value = local.secrets.delivery_client_key
}

