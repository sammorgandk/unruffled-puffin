# Design decisions

Validation was limited to `terraform init`, `terraform validate`, and local state-migration tests with the `null` provider.
---

## Main design decisions
- Split the infra into having one root module and state for each client/env with each having its own separate AWS account. The providoer assums a deployment role and checks the account id.
- Resuable code now in modules directory withe the client-specific configuation in live directory. 
- Kept modules in the same repo and released them with per-module tags which feels like a manageable-level lift  without introducing too much complexity as with using separate repos or a registry
- Pinned each env to a module release --> upgrades would happen through a PR + CI check that envs only reference main branch.
- Used a separate kms key for each client/env
- Presereved resource names to avoid tf replacing them
- Separated the state split from resource address changes.
- Used dynamodb for state locking
- Used makefile for local tf commands 

## CI/CD decisions

- Build and scan images, push once image passes scan
- Used immutable image tags and deploy by digest so each deployment points to a specific build
- Kept PR images in a separate ECR repository with a shorter retention period
- Handled vuln exceptions through a reviewed, time-limited entry in `.trivyignore.yaml` file
- Have image CI open a PR updating client-b staging while promotion to prod requires a separate PR.
- Used Argo CD in each cluster so CI does not need cluster credentials --> staging syncs automatically while prod requires a manual sync