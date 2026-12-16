# Threat model (STRIDE)

Scope: the landing zone in `environments/dev` and the GitHub pipelines that deploy it. Assets: workload secrets in Key Vault, the network boundary, the Terraform state, and the identities that can change the subscription.

## Trust boundaries

1. Internet ↔ hub (Azure Firewall public IP)
2. Hub ↔ spokes (VNet peering, routed through the firewall)
3. Spoke ↔ PaaS (Private Endpoints)
4. GitHub ↔ Entra ID (OIDC federation)
5. Pull-request authors ↔ the `main` branch (review and branch protection)

## Threats and mitigations

| # | STRIDE | Threat | Mitigation in this repo | Residual risk / next step |
| --- | --- | --- | --- | --- |
| 1 | Spoofing | Stolen pipeline credential used to deploy | No secrets exist: OIDC tokens are short-lived and trusted only for the `dev-plan` / `dev-apply` environments | A compromised reviewer account could approve a malicious apply → require 2 reviewers for production |
| 2 | Spoofing | Workload impersonated to read secrets | Managed identity + Key Vault RBAC (Secrets User only); vault reachable only via Private Endpoint | Anything running in the spoke can use the identity → scope one identity per workload |
| 3 | Tampering | Malicious change merged through a PR | Branch protection, required CI checks, environment approval before apply | Reviewer fatigue → keep PRs small; CODEOWNERS on `modules/` |
| 4 | Tampering | Compromised third-party GitHub Action (e.g. 2026 `trivy-action` tag hijack) | Actions pinned to commit SHAs; `harden-runner` audits egress; least-privilege `GITHUB_TOKEN`; no Azure credential in CI jobs | Move `harden-runner` from `audit` to `block` with an allow-list once baseline traffic is known |
| 5 | Tampering | Terraform state edited or read | State in Azure Storage with Entra ID auth only (no shared keys), versioning on; plan identity is read-only | Add a resource lock and soft delete on the state account |
| 6 | Repudiation | Admin change with no trace | Activity Log exported to Log Analytics; PIM activations require justification; every change is a commit + PR | Forward to Microsoft Sentinel with analytics rules (planned) |
| 7 | Information disclosure | Secret committed to the repo | Gitleaks on full history in CI and pre-commit; GitHub push protection | Rotate immediately if a finding ever fires |
| 8 | Information disclosure | Data exfiltration from a spoke | Default-deny egress through the firewall with an FQDN allow-list; no default outbound access | Premium tier adds TLS inspection and IDPS (`firewall_sku_tier = "Premium"`) |
| 9 | Information disclosure | Key Vault exposed to the internet | `public_network_access_enabled = false`, network ACL default Deny, custom Checkov policy CKV2_LZ_4, MCSB audit | — |
| 10 | Information disclosure | Data stored outside approved regions (LGPD/GDPR) | Allowed-locations policy (Deny) | Add the policy at management-group scope when there are more subscriptions |
| 11 | Denial of service | Volumetric attack on the firewall public IP | Zone-redundant Standard public IP and firewall | Azure DDoS Network Protection not enabled (cost); add for production |
| 12 | Elevation of privilege | Standing admin rights abused | PIM eligibility for Contributor; no permanent admin assignments in code | Add PIM approval and MFA-on-activation settings for the role |
| 13 | Elevation of privilege | Public IP added to a spoke to bypass the firewall | Azure Policy denies `Microsoft.Network/publicIPAddresses` in spoke resource groups; Checkov CKV2_LZ_3 | — |
| 14 | Elevation of privilege | Pipeline identity used beyond its purpose | Plan identity read-only; apply identity used only after approval; both scoped to one subscription | Replace Owner with Contributor + Resource Policy Contributor + constrained RBAC Administrator (docs/setup-oidc.md) |
