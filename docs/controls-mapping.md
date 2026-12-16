# Controls mapping

How each control in this repo maps to the Microsoft cloud security benchmark (MCSB) and NIST CSF 2.0, and which automated check enforces it.

| Control | Where | MCSB | NIST CSF 2.0 | Enforced by |
| --- | --- | --- | --- | --- |
| Hub-spoke segmentation, NSG on every subnet | `modules/spoke-network` | NS-1 | PR.IR-01 | Checkov CKV2_LZ_2 |
| Central egress firewall, threat intel Deny, FQDN allow-list | `modules/hub-network` | NS-3 | PR.IR-01, DE.CM-01 | Checkov built-ins |
| No default outbound access, no public IPs in spokes | `modules/spoke-network`, `modules/governance` | NS-1, NS-2 | PR.IR-01 | Checkov CKV2_LZ_3; Azure Policy (Deny) |
| Key Vault private: Private Endpoint, public access off | `modules/key-vault` | NS-2, DP-8 | PR.DS-01 | Checkov CKV2_LZ_4; MCSB v2 audit |
| Key Vault RBAC, purge protection, soft delete | `modules/key-vault` | DP-8, PA-7 | PR.AA-05, PR.DS-01 | Checkov built-ins, CKV2_LZ_4 |
| Managed identity for workload secret access | `modules/key-vault` | IM-3 | PR.AA-01 | Code review |
| PIM eligibility instead of standing Contributor | `modules/governance` | PA-1, PA-2 | PR.AA-05 | Code review |
| OIDC federation, no pipeline secrets | `.github/workflows/terraform.yml` | IM-3, DS-6 | PR.AA-01, GV.SC-07 | zizmor, actionlint |
| Central logging: Activity Log, Firewall, Key Vault to Log Analytics | `modules/monitoring` and others | LT-3, LT-5 | DE.CM-01, DE.CM-09 | Checkov CKV2_LZ_1 |
| Defender for Cloud plans (CSPM, Key Vault, ARM) | `modules/governance` | LT-1, PV-5 | DE.CM-09, ID.RA-01 | Code review |
| MCSB v2 assignment (posture assessment, Secure Score) | `modules/governance` | PV-2 | ID.RA-01, GV.PO-01 | Azure Policy |
| Allowed locations (LGPD/GDPR residency) | `modules/governance` | — | GV.OC-03 | Azure Policy (Deny) |
| Owner tag on resource groups | `modules/governance`, `environments/dev` | AM-1 | ID.AM-01 | Azure Policy (Deny); Terraform validation |
| IaC scanning before merge | `.github/workflows/ci.yml` | DS-6 | PR.PS-06 | Checkov, Trivy, TFLint |
| Secret scanning | `.github/workflows/ci.yml`, pre-commit | DS-6, IM-8 | PR.DS-01 | Gitleaks |
| Supply chain: SHA-pinned actions, Dependabot, SBOM + attestation | `.github/` | DS-6, AM-1 | GV.SC-04, GV.SC-07, ID.AM-02 | zizmor, Dependabot, `sbom.yml` |

## Accepted exceptions (inline `#checkov:skip`)

| Check | Resource | Reason |
| --- | --- | --- |
| CKV_AZURE_20 (security contact phone) | `azurerm_security_center_contact` | Alerts go to a monitored team mailbox; no personal phone number in a public repo. |
| CKV_AZURE_216 (firewall threat intel mode) | `azurerm_firewall` | Threat intelligence is set to Deny in the attached Firewall Policy, which takes precedence. |
| CKV_AZURE_220 (firewall IDPS) | `azurerm_firewall_policy` | IDPS needs the Premium tier; it switches to Deny automatically when `firewall_sku_tier = "Premium"`. |

## Custom Checkov policies (`policies/checkov/`)

| ID | Rule |
| --- | --- |
| CKV2_LZ_1 | Key Vaults and Azure Firewalls must send diagnostics to Log Analytics |
| CKV2_LZ_2 | Every subnet except AzureFirewallSubnet must be associated with an NSG |
| CKV2_LZ_3 | Workload subnets must disable default outbound internet access |
| CKV2_LZ_4 | Key Vault must be private: public access off, RBAC on, network default Deny |
