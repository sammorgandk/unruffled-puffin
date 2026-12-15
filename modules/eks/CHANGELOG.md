# module-eks changelog

## v1.0.1

**Patch.** Fixes a dependency cycle found when composing v1.0.0 with
module-kms: the EBS CSI IRSA role cannot be a key-policy principal because it
depends on the cluster, which depends on the key. The module now attaches an
`aws_kms_grant` for the CSI role to the CMK itself. Consumers must remove
`module.eks.ebs_csi_role_arn` from `key_user_role_arns`. v1.0.0 remains tagged
and is not usable in the reference composition — tags are never moved.

## v1.0.0

Initial extraction of the EKS resources that were copy-pasted inline across all
four legacy environments. Behavioural differences from the legacy inline code,
all driven by the PHI/PII requirements:

- Kubernetes Secrets envelope-encrypted with the client CMK (`encryption_config`).
- Worker nodes launched from a launch template with CMK-encrypted gp3 root
  volumes and IMDSv2 enforced (`hop_limit = 1`).
- Control-plane logging enabled; log group pre-created with CMK encryption.
- API endpoint private by default; public access is opt-in and CIDR-scoped.
- IAM OIDC provider created; EBS CSI driver installed as a managed addon with
  an IRSA role scoped to the client CMK, so PersistentVolumes can be encrypted
  with the same key.
- `cluster_role_name` / `node_role_name` overrides exist solely so migrating
  clusters can keep their legacy IAM role names (`role_arn` is ForceNew).
