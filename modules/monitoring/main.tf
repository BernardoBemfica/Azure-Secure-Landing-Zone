# Central logging for the landing zone: one Log Analytics workspace that every
# other module sends diagnostics to, plus the subscription Activity Log.

resource "azurerm_log_analytics_workspace" "this" {
  name                = "log-${var.name_prefix}"
  location            = var.location
  resource_group_name = var.resource_group_name
  sku                 = "PerGB2018"
  retention_in_days   = var.retention_in_days

  # Only Entra ID (RBAC) access to the workspace; no shared keys.
  local_authentication_enabled = false

  tags = var.tags
}

# Send the subscription Activity Log (who changed what, policy and security
# events) to the workspace so control-plane changes are queryable with KQL.
resource "azurerm_monitor_diagnostic_setting" "activity_log" {
  name                       = "diag-activitylog-to-law"
  target_resource_id         = var.subscription_id
  log_analytics_workspace_id = azurerm_log_analytics_workspace.this.id

  dynamic "enabled_log" {
    for_each = toset(["Administrative", "Security", "Policy", "Alert", "Recommendation", "ServiceHealth"])
    content {
      category = enabled_log.value
    }
  }
}
