##-----------------------------------------------------------------------------
# Standard Tagging Module – Applies standard tags to all resources for traceability
##-----------------------------------------------------------------------------
module "labels" {
  source          = "terraform-az-modules/tags/azurerm"
  version         = "1.0.2"
  name            = var.custom_name == null ? var.name : var.custom_name
  location        = var.location
  environment     = var.environment
  managedby       = var.managedby
  label_order     = var.label_order
  repository      = var.repository
  deployment_mode = var.deployment_mode
  extra_tags      = var.extra_tags
}

##-----------------------------------------------------------------------------
# Network Security Group – Creates a NSG with proper tagging and timeouts
##-----------------------------------------------------------------------------
resource "azurerm_network_security_group" "nsg" {
  count               = var.enabled ? 1 : 0
  name                = format(var.resource_position_prefix ? "nsg-%s" : "%s-nsg", local.name)
  resource_group_name = var.resource_group_name
  location            = var.location
  tags                = module.labels.tags

  timeouts {
    create = var.create
    update = var.update
    read   = var.read
    delete = var.delete
  }
}

##-----------------------------------------------------------------------------
# Inbound NSG Rules – Manage granular inbound traffic control with flexible rule definitions
##-----------------------------------------------------------------------------
resource "azurerm_network_security_rule" "inbound" {
  for_each                    = var.enabled ? { for rule in var.inbound_rules : rule.name => rule } : {}
  resource_group_name         = var.resource_group_name
  network_security_group_name = azurerm_network_security_group.nsg[0].name
  direction                   = "Inbound"
  name                        = each.value.name
  priority                    = each.value.priority
  access                      = each.value.access
  protocol                    = each.value.protocol
  # Rule attributes are optional() object attributes: always present, null when unset, so
  # lookup() defaults never apply. coalesce() gives an unset port range its "*" default.
  source_address_prefix        = each.value.source_address_prefix   // one address, all addresses or a service tag
  source_address_prefixes      = each.value.source_address_prefixes // two or more addresses
  source_port_range            = coalesce(each.value.source_port_range, "*") == "*" ? "*" : null
  source_port_ranges           = coalesce(each.value.source_port_range, "*") == "*" ? null : split(",", each.value.source_port_range)
  destination_address_prefix   = each.value.destination_address_prefixes == null ? coalesce(each.value.destination_address_prefix, "*") : each.value.destination_address_prefix
  destination_address_prefixes = each.value.destination_address_prefixes // two or more addresses
  destination_port_range       = coalesce(each.value.destination_port_range, "*") == "*" ? "*" : null
  destination_port_ranges      = coalesce(each.value.destination_port_range, "*") == "*" ? null : split(",", each.value.destination_port_range)
  description                  = each.value.description

  timeouts {
    create = var.create
    update = var.update
    read   = var.read
    delete = var.delete
  }
}

##-----------------------------------------------------------------------------
# Outbound NSG Rules – Manage granular outbound traffic control with flexible rule definitions
##-----------------------------------------------------------------------------
resource "azurerm_network_security_rule" "outbound" {
  for_each                    = var.enabled ? { for rule in var.outbound_rules : rule.name => rule } : {}
  resource_group_name         = var.resource_group_name
  network_security_group_name = azurerm_network_security_group.nsg[0].name
  direction                   = "Outbound"
  name                        = each.value.name
  priority                    = each.value.priority
  access                      = each.value.access
  protocol                    = each.value.protocol
  # Rule attributes are optional() object attributes: always present, null when unset, so
  # lookup() defaults never apply. coalesce() gives an unset port range its "*" default.
  source_address_prefix        = each.value.source_address_prefix   // one address, all addresses or a service tag
  source_address_prefixes      = each.value.source_address_prefixes // two or more addresses
  source_port_range            = coalesce(each.value.source_port_range, "*") == "*" ? "*" : null
  source_port_ranges           = coalesce(each.value.source_port_range, "*") == "*" ? null : split(",", each.value.source_port_range)
  destination_address_prefix   = each.value.destination_address_prefixes == null ? coalesce(each.value.destination_address_prefix, "*") : each.value.destination_address_prefix
  destination_address_prefixes = each.value.destination_address_prefixes // two or more addresses
  destination_port_range       = coalesce(each.value.destination_port_range, "*") == "*" ? "*" : null
  destination_port_ranges      = coalesce(each.value.destination_port_range, "*") == "*" ? null : split(",", each.value.destination_port_range)
  description                  = each.value.description

  timeouts {
    create = var.create
    update = var.update
    read   = var.read
    delete = var.delete
  }
}

##-----------------------------------------------------------------------------
## Below resource will associate above created network security group to subnet.
##-----------------------------------------------------------------------------
resource "azurerm_subnet_network_security_group_association" "nsg_subnet_association" {
  count                     = var.enabled && var.subnet_association ? length(var.subnet_ids) : 0
  subnet_id                 = element(var.subnet_ids, count.index)
  network_security_group_id = azurerm_network_security_group.nsg[0].id
}

##-----------------------------------------------------------------------------
## Below resource will associate above created network security group to network interface(nic).
##-----------------------------------------------------------------------------
resource "azurerm_network_interface_security_group_association" "nsg_nic_association" {
  count                     = var.enabled && var.nic_association ? length(var.nic_ids) : 0
  network_interface_id      = element(var.nic_ids, count.index)
  network_security_group_id = azurerm_network_security_group.nsg[0].id
}

##-----------------------------------------------------------------------------
# Diagnostic Settings – Enables log collection for auditing and monitoring
##-----------------------------------------------------------------------------
resource "azurerm_monitor_diagnostic_setting" "nsg_diagnostic" {
  count                          = var.enabled && var.enable_diagnostic ? 1 : 0
  name                           = format(var.resource_position_prefix ? "nsg-diagnostic-log-%s" : "%s-nsg-diagnostic-log", local.name)
  target_resource_id             = azurerm_network_security_group.nsg[0].id
  storage_account_id             = var.storage_account_id
  eventhub_name                  = var.eventhub_name
  eventhub_authorization_rule_id = var.eventhub_authorization_rule_id
  log_analytics_workspace_id     = var.log_analytics_workspace_id
  log_analytics_destination_type = var.log_analytics_destination_type

  dynamic "enabled_log" {
    for_each = var.logs
    content {
      category_group = lookup(enabled_log.value, "category_group", null)
      category       = lookup(enabled_log.value, "category", null)
    }
  }

  lifecycle {
    ignore_changes = [log_analytics_destination_type]
  }
}

