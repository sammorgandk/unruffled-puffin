# Infrastructure Engineer — Take-Home Exercise

**Time Expectation:** 3 hours (see submission instructions for extra credit)

**Tooling Policy:** AI tools (Copilot, Claude, ChatGPT, etc.) are explicitly permitted and encouraged. We use them daily. We are evaluating your judgment, architecture instincts, and ability to defend your decisions — not your ability to write boilerplate by hand.

---

## The Starting State

This repository manages cloud infrastructure for two enterprise clients. Each client runs in its own isolated AWS environment with a VPC, an EKS cluster, and an RDS (PostgreSQL) instance. There are two environments per client: `staging` and `production`.

> You are not expected to run this code — AWS credentials are not provided and no real environment exists. Treat this as a codebase you've inherited on day one and are being asked to improve.

```
infra-repo/
├── client-a/
│   ├── staging/
│   │   ├── main.tf          # VPC, EKS, RDS all defined inline
│   │   ├── variables.tf
│   │   └── outputs.tf
│   └── production/
│       ├── main.tf          # Uses the local vpc module — staging does not
│       ├── variables.tf
│       └── outputs.tf
├── client-b/
│   ├── staging/
│   │   ├── main.tf          # Copy-paste of client-a/staging with minor edits
│   │   ├── variables.tf
│   │   └── outputs.tf
│   └── production/
│       ├── main.tf          # Copy-paste again, all inline, no module usage
│       ├── variables.tf
│       └── outputs.tf
└── modules/
    └── vpc/                 # Module exists but is not versioned, not consistently used
        ├── main.tf
        ├── variables.tf
        └── outputs.tf
```

### Data classification and compliance requirements

Both clients operate in regulated industries and their environments handle **Protected Health Information (PHI)** and **Personally Identifiable Information (PII)**. This has direct infrastructure implications:

- All data at rest — including RDS storage, EKS persistent volumes, and any EBS volumes attached to nodes — **must be encrypted**
- Encryption must use **customer-managed KMS keys (CMKs)**, one per client, so that each client's data is cryptographically isolated from other clients
- Key policies must ensure that only the relevant client's AWS resources and designated IAM roles can use the key for encrypt/decrypt operations
- This is a contractual and compliance requirement, not a preference — any environment missing CMK-based encryption is out of compliance

### Known issues

This codebase has several problems you should identify, reason about, and address in your submission. We won't enumerate them all here — part of the exercise is spotting them.

### Tooling

- **Terraform** ≥ 1.3 assumed throughout
- **AWS provider** `~> 4.0` (as declared in each root module)
- AI tools are explicitly permitted — see the Tooling Policy above

---

## Part 1: Repository Refactoring and Multi-Client/Multi-Version Architecture

**Approximate time: 2 hours**

#### 1. Re-organize the Repository

Design and create a new folder structure that cleanly separates:

- Reusable module source code from client-specific configuration
- Client configuration from environment configuration (dev / staging / prod)
- Module releases from module development

Your structure must be ready to scale to N clients and M environments per client without requiring structural changes.

#### 2. Module Refactoring and Release Strategy

Investigate the starting code, identify what is repetitive and extractable as a module, and design a module release and versioning strategy that satisfies all of the following constraints — and explain the tradeoffs you considered:

- Client A can be pinned to `module-vpc v1.0.0`
- Client B can be independently upgraded to `module-vpc v1.1.0`
- A breaking change to a module cannot accidentally affect a client that hasn't opted in
- A new engineer can understand how to release a new module version without tribal knowledge
- The strategy must be practical for a growing team of 10–20 engineers

**Tradeoff question you must address:** A monorepo with Git tags versus a separate dedicated module registry repository versus a published Terraform registry — what are the real-world tradeoffs between these approaches, and which did you choose and why? There is no universally correct answer. We want to see your reasoning.

#### 3. Demonstrate Version Pinning in Code

Show concretely, with actual Terraform configuration snippets, how:

- Client A's environment references `module-vpc` at `v1.0.0`
- Client B's environment references `module-vpc` at `v1.1.0`
- A hypothetical `v1.1.0` introduces a new input variable (`enable_flow_logs = bool`) that is optional with a default, and does not break Client A

#### 4. Handle a Realistic Complication

One of the following scenarios applies to your design. Choose one and explain how your architecture handles it:

**Option A — State migration:** Client A's infrastructure was originally deployed with the old flat structure. Their Terraform state file already exists in S3 and references resources by their old addresses. How do you migrate their state to work with your new modular structure without destroying and recreating any real infrastructure?

**Option B — Environment promotion:** A change to the EKS module has been tested in Client B's dev environment and is ready to promote to Client B's staging. Walk through the exact workflow an engineer would follow — the commands they'd run, the PR they'd open, and how the pipeline would respond.

#### 5. Documentation

**Without AI assistance**, write a concise `DECISIONS.md` covering:

- Your new repository structure and the reasoning behind it
- Your module versioning strategy and why you chose it over the alternatives
- How your design handles the "realistic complication" you selected above
- One thing you would do differently with more time

---

## Part 2: CI/CD Pipeline Design

**Approximate time: 1 hour**

#### 1. Image Build and Publish Pipeline

Design a CI/CD pipeline that takes application source code (assume a simple `Dockerfile` is present in the app repo) and produces a deployment-ready, traceable container image.

Your pipeline must include:

- Docker image build
- Any testing or verification steps you feel are necessary prior to pushing the image to a long-term repository
- Image tagging using a scheme that provides both immutability and traceability — specify the exact tag format and explain why you chose it
- Push to AWS ECR

You may express this as GitHub Actions YAML, another CI tool's syntax, or detailed pseudo-code. The format matters less than the specificity of your decisions.

**Specificity requirement:** Don't just say "tag with the Git SHA." Explain the full tag format, how you handle the `latest` tag (or why you don't), and how an on-call engineer could look at a running pod and trace it back to the exact commit and pipeline run that built it.

#### 2. Pipeline Hardening: Handle a Failure Mode

Describe how your pipeline handles one of the following failure scenarios:

**Option A:** The security scan finds a CRITICAL severity CVE in a base image that has no upstream fix yet. The business needs to ship. What does your pipeline do, and what is the escalation path?

**Option B:** Two engineers push commits to the same application repository within seconds of each other. Both pipeline runs attempt to push images to ECR simultaneously. What happens, and how do you prevent a race condition from corrupting the `latest` tag or overwriting a valid image?

#### 3. Connecting Image CI to Environment CD

After a successfully built and tagged image lands in ECR, describe the exact mechanism by which that image gets deployed to Client B's staging environment — and not accidentally to Client A's environment or to Client B's prod environment.

Be specific about:

- What triggers the deployment (e.g., a tag event, a manual approval, a webhook)
- How the correct image tag is passed to the deployment tooling
- How environment and client isolation is enforced at the pipeline level
- How your answer connects to the module versioning strategy from Part 1

---

## Submission Instructions

Commit all work to a new Git repository and share the link. The repository should contain your restructured Terraform layout with representative file contents, and your `DECISIONS.md`.

**3-hour checkpoint:** At the 3-hour mark, commit and push whatever you have with the message `chore: 3-hour submission`. You may continue working and push a follow-up commit tagged `extra-credit` — clearly note in your `DECISIONS.md` what was completed in the first 3 hours and what was added after.

We're as interested in how you think as in what you build. For anything you didn't get to, a well-reasoned explanation of your approach is just as valuable as a working implementation.

---

Your submission will be reviewed before a 60-minute debrief call where we'll ask you to walk through your decisions and discuss alternatives.
