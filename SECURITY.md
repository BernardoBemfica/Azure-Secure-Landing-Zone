# Security policy

## Reporting a vulnerability

Please report security issues privately through GitHub's **Report a vulnerability** button (Security tab → Advisories), not in public issues. You'll get an acknowledgement within 5 working days.

## How this repository protects itself

| Area | Control |
| --- | --- |
| Pipeline credentials | No secrets for Azure. GitHub OIDC tokens are exchanged for short-lived Entra ID tokens, trusted only for the `dev-plan` and `dev-apply` environments. |
| Change approval | `apply` runs only from `main`, in the `dev-apply` environment with required reviewers. |
| Third-party actions | Pinned to full commit SHAs; Dependabot proposes updates. Tags can be moved by an attacker; SHAs cannot (see the March 2026 `trivy-action` tag hijack, GHSA-69fq-xp46-6x23). |
| Runner egress | `step-security/harden-runner` audits outbound network calls of every job. |
| Token scope | Workflows default to `contents: read`; each job asks only for what it needs. `persist-credentials: false` on every checkout. |
| Secrets in code | Gitleaks on full history in CI and as a pre-commit hook; enable GitHub secret scanning and push protection in repository settings. |
| Supply chain | SPDX and CycloneDX SBOMs for every change to `main`, attested to the release tarball with Sigstore. |

## Recommended repository settings

- Branch protection on `main`: require pull requests, require the `ci` checks, block force pushes.
- Settings → Code security: enable Dependabot alerts, secret scanning and push protection.
- Settings → Actions → General: "Read repository contents" as the default workflow permission; require approval for workflows from outside collaborators.
