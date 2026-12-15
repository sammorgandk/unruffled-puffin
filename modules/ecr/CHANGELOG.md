# module-ecr changelog

## v1.0.0

- Initial release. ECR repository with `IMMUTABLE` tags, scan on push, and
  KMS encryption using a caller-supplied CMK.
- Lifecycle policy assembled from inputs: untagged expiry (always), optional
  `pr-*` count cap, optional whole-repository age expiry for dev repos.
- Optional repository policy granting pull-only actions to a list of
  principals (cross-account cluster node roles).
- Push permissions are intentionally not part of this module; they belong on
  the CI role's identity policy in the build account.
