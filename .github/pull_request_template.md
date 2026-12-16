## What changes

<!-- One or two sentences. -->

## Security review

- [ ] No new public endpoints (public IPs, `public_network_access_enabled = true`)
- [ ] New subnets have an NSG and `default_outbound_access_enabled = false`
- [ ] New PaaS resources use a Private Endpoint and send diagnostics to Log Analytics
- [ ] Role assignments follow least privilege (scope, role, PIM where possible)
- [ ] Any `#checkov:skip` carries a reason and is added to `docs/controls-mapping.md`

## Plan

<!-- The `terraform / plan (dev)` job summary shows the plan. Note anything surprising. -->
