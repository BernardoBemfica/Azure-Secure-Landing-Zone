# Azure secure landing zone

[![ci](https://github.com/OWNER/azure-secure-landing-zone/actions/workflows/ci.yml/badge.svg)](https://github.com/OWNER/azure-secure-landing-zone/actions/workflows/ci.yml)
[![sbom](https://github.com/OWNER/azure-secure-landing-zone/actions/workflows/sbom.yml/badge.svg)](https://github.com/OWNER/azure-secure-landing-zone/actions/workflows/sbom.yml)

A small, secure-by-default Azure landing zone in Terraform, delivered through a GitHub Actions pipeline that scans every change for misconfigurations and leaked secrets, deploys without stored credentials, and publishes a signed SBOM.

It is intentionally compact (one hub, one spoke, one Key Vault) so every control is easy to read, test and explain.

## What it builds

- **Hub-spoke network**: Azure Firewall (threat intelligence Deny, DNS proxy, HTTPS FQDN allow-list) as the only way in or out; spokes have no public IPs and no default outbound access, and route `0.0.0.0/0` through the firewall.
- **Private PaaS**: Key Vault with RBAC, purge protection and public access disabled, reachable only through a Private Endpoint with private DNS.
- **Identity**: workload managed identity with Key Vault Secrets User; platform admins PIM-eligible for Contributor instead of holding standing access.
- **Governance**: Azure Policy assignments for Microsoft cloud security benchmark v2, allowed locations (LGPD/GDPR residency), a required owner tag, and a public-IP deny on spokes; Defender for Cloud CSPM, Key Vault and ARM plans.
- **Logging**: Activity Log, firewall and Key Vault diagnostics in one Log Analytics workspace (Entra ID auth only), ready for KQL and Sentinel.

See [docs/architecture.md](docs/architecture.md) for diagrams and design decisions.

## What the pipeline checks

| Stage | Tool | Fails the build on |
| --- | --- | --- |
| Format and validity | `terraform fmt`, `terraform validate`, TFLint (azurerm ruleset) | Unformatted code, invalid config, provider-specific errors |
| IaC policy | Checkov built-in checks + 4 custom policies in `policies/checkov/` | Any failed check; results also appear in GitHub code scanning |
| IaC misconfiguration | Trivy (`config` scan) | High or critical findings |
| Secrets | Gitleaks over the full git history | Any detected secret |
| Workflow security | actionlint | Invalid or unsafe workflow syntax |
| Dependencies | Dependency review (PRs) | New dependencies with high-severity advisories |
| Supply chain | Syft SPDX + CycloneDX SBOM, Sigstore attestation | Runs on every change to `main` and every release |
| Deployment | `terraform plan` / `apply` with OIDC | `apply` waits for a required reviewer on the `dev-apply` environment |

Every third-party action is pinned to a commit SHA and kept current by Dependabot. See [SECURITY.md](SECURITY.md).

## Repository layout

```
environments/dev/      root module: wires the modules together, backend, provider
modules/
  hub-network/         VNet, Azure Firewall + policy, private DNS zones
  spoke-network/       VNet, subnets, NSGs, route table, peering, DNS links
  key-vault/           Key Vault, Private Endpoint, diagnostics, managed identity
  monitoring/          Log Analytics, Activity Log export
  governance/          Azure Policy, Defender for Cloud, PIM eligibility
policies/checkov/      custom policy-as-code checks (CKV2_LZ_1..4)
.github/workflows/     ci.yml, terraform.yml, sbom.yml
docs/                  architecture, threat model, controls mapping, OIDC setup
```

## Run the checks locally

```bash
pip install checkov pre-commit
checkov --config-file .checkov.yaml        # built-in + custom policies
pre-commit install && pre-commit run -a    # fmt, TFLint, Checkov, Gitleaks
```

## Deploy (optional)

The `terraform` workflow stays skipped until you connect a subscription. [docs/setup-oidc.md](docs/setup-oidc.md) walks through remote state, two federated identities (read-only plan, approved apply) and the GitHub environments.

Azure Firewall is the main cost driver. Set `deploy_firewall = false` to plan or test everything else without it.

## Documentation

- [Architecture and design decisions](docs/architecture.md)
- [Threat model (STRIDE)](docs/threat-model.md)
- [Controls mapping: MCSB and NIST CSF 2.0](docs/controls-mapping.md)
- [Connecting the pipeline to Azure](docs/setup-oidc.md)

## License

[MIT](LICENSE)
