# Architecture

One subscription, one hub, one or more workload spokes. The hub is the only network with an internet-facing IP; spokes have no public IPs, no default outbound access, and send all internet-bound traffic through Azure Firewall.

```mermaid
flowchart LR
  internet((Internet))

  subgraph sub["Subscription: Azure Policy (MCSB v2, allowed locations, owner tag) · Defender for Cloud · PIM"]
    subgraph platform["rg-…-platform"]
      subgraph hub["Hub VNet 10.0.0.0/22"]
        afw["Azure Firewall<br/>policy: threat intel Deny,<br/>DNS proxy, FQDN allow-list"]
      end
      dns["Private DNS zone<br/>privatelink.vaultcore.azure.net"]
      law["Log Analytics<br/>(Entra ID auth only)"]
    end

    subgraph app1["rg-…-app1 (policy: deny public IPs)"]
      subgraph spoke["Spoke VNet 10.1.0.0/22"]
        wl["snet-workload<br/>NSG · UDR 0.0.0.0/0 → firewall<br/>no default outbound"]
        pe["snet-private-endpoints<br/>NSG"]
      end
      kv["Key Vault<br/>RBAC · purge protection<br/>public access off"]
      id["Managed identity<br/>Key Vault Secrets User"]
    end
  end

  internet <-->|"only path in/out"| afw
  hub <-->|peering| spoke
  wl -->|"egress"| afw
  pe -->|"Private Endpoint"| kv
  id -.->|"RBAC"| kv
  dns -.->|"linked"| hub
  dns -.->|"linked"| spoke
  afw -.->|"diagnostics"| law
  kv -.->|"audit logs"| law
```

## Delivery pipeline

```mermaid
flowchart LR
  pr["Pull request"] --> ci["ci.yml<br/>fmt · validate · TFLint<br/>Checkov + custom policies<br/>Trivy · Gitleaks · actionlint<br/>dependency review"]
  pr --> plan["terraform.yml: plan<br/>env dev-plan<br/>OIDC → read-only identity"]
  ci --> merge["Merge to main<br/>(branch protection)"]
  plan --> merge
  merge --> plan2["plan (job summary)"]
  plan2 --> approve{"Required reviewer<br/>approves dev-apply"}
  approve --> apply["apply<br/>OIDC → write identity"]
  merge --> sbom["sbom.yml<br/>Syft SPDX + CycloneDX<br/>Sigstore attestation"]
```

## Design decisions

| Decision | Why |
| --- | --- |
| Hub-spoke with Azure Firewall instead of per-spoke NAT | One egress point to inspect, log and allow-list; spokes stay identical and simple. |
| Firewall DNS proxy as spoke DNS | Private DNS zones linked to the hub resolve from every spoke, and FQDN rules see the lookups. |
| `default_outbound_access_enabled = false` on spoke subnets | Removes Azure's implicit outbound IP, which would bypass the firewall. |
| Key Vault with RBAC, not access policies | One permission model in Entra ID, visible in role assignments and eligible for PIM. |
| Managed identity for the workload | No client secrets to store, rotate or leak. |
| PIM eligibility instead of standing Contributor | Admin rights exist only when activated, with justification and an audit trail. |
| Two pipeline identities (plan, apply) | Pull requests, which anyone can open, never touch a credential that can change Azure. |
| Policy in two layers (Checkov before merge, Azure Policy after) | Checkov stops mistakes in code review; Azure Policy stops anything created outside Terraform. |
