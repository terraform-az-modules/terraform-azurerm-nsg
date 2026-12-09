module "wrapper" {
  source   = "../"
  for_each = var.items

  name                           = try(each.value.name, each.key)
  environment                    = try(each.value.environment, var.defaults.environment, "")
  label_order                    = try(each.value.label_order, var.defaults.label_order, ["name", "environment", "location"])
  resource_group_name            = try(each.value.resource_group_name, var.defaults.resource_group_name)
  location                       = try(each.value.location, var.defaults.location, "")
  enabled                        = try(each.value.enabled, var.defaults.enabled, true)
  inbound_rules                  = try(each.value.inbound_rules, var.defaults.inbound_rules, [])
  outbound_rules                 = try(each.value.outbound_rules, var.defaults.outbound_rules, [])
  subnet_association             = try(each.value.subnet_association, var.defaults.subnet_association, true)
  subnet_ids                     = try(each.value.subnet_ids, var.defaults.subnet_ids, [])
  nic_association                = try(each.value.nic_association, var.defaults.nic_association, false)
  nic_ids                        = try(each.value.nic_ids, var.defaults.nic_ids, [])
  enable_diagnostic              = try(each.value.enable_diagnostic, var.defaults.enable_diagnostic, false)
  log_analytics_workspace_id     = try(each.value.log_analytics_workspace_id, var.defaults.log_analytics_workspace_id, null)
  storage_account_id             = try(each.value.storage_account_id, var.defaults.storage_account_id, null)
  eventhub_name                  = try(each.value.eventhub_name, var.defaults.eventhub_name, null)
  eventhub_authorization_rule_id = try(each.value.eventhub_authorization_rule_id, var.defaults.eventhub_authorization_rule_id, null)
  logs                           = try(each.value.logs, var.defaults.logs, [])
  extra_tags                     = try(each.value.extra_tags, var.defaults.extra_tags, null)
}
