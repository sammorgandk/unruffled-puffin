# module-kms changelog

## v1.0.0

- Initial release. One customer-managed KMS key per client/environment with
  automatic rotation, a 30-day deletion window, and a key policy that limits
  data-plane use to designated IAM roles, the AutoScaling service-linked role,
  CloudWatch Logs, and in-account calls arriving via an allow-listed set of
  services (`kms:ViaService`).
