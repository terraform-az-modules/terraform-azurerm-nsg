mock_provider "azurerm" {
  mock_resource "azurerm_network_security_group" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-core-dev/providers/Microsoft.Network/networkSecurityGroups/nsg-core-dev-centralus"
    }
  }
}

variables {
  name                = "core"
  environment         = "dev"
  location            = "centralus"
  resource_group_name = "rg-core-dev"
}

# Every optional input at its default.
run "defaults" {
  command = plan

  assert {
    condition     = length(azurerm_network_security_group.nsg) == 1
    error_message = "One NSG is created by default."
  }

  assert {
    condition     = azurerm_network_security_group.nsg[0].name == "nsg-core-dev-cus"
    error_message = "NSG name is built from the labels with the nsg prefix."
  }

  assert {
    condition     = length(azurerm_network_security_rule.inbound) == 0 && length(azurerm_network_security_rule.outbound) == 0
    error_message = "No rules are created by default."
  }

  assert {
    condition     = length(azurerm_subnet_network_security_group_association.nsg_subnet_association) == 0 && length(azurerm_network_interface_security_group_association.nsg_nic_association) == 0
    error_message = "No associations are created by default."
  }

  assert {
    condition     = length(azurerm_monitor_diagnostic_setting.nsg_diagnostic) == 0
    error_message = "Diagnostic setting is off by default."
  }
}

# Rules that leave port ranges and the destination prefix unset take "*";
# comma separated port ranges become lists.
run "rules" {
  command = plan

  variables {
    inbound_rules = [
      {
        name                   = "ssh"
        priority               = 101
        access                 = "Allow"
        protocol               = "Tcp"
        source_address_prefix  = "VirtualNetwork"
        destination_port_range = "22"
      },
      {
        name                         = "web"
        priority                     = 102
        access                       = "Allow"
        protocol                     = "Tcp"
        source_address_prefixes      = ["10.0.1.0/24", "10.0.2.0/24"]
        source_port_range            = "80,443"
        destination_address_prefixes = ["10.0.3.0/24", "10.0.4.0/24"]
        destination_port_range       = "8080,8443"
      },
    ]
    outbound_rules = [
      {
        name                  = "deny-all"
        priority              = 4000
        access                = "Deny"
        protocol              = "*"
        source_address_prefix = "*"
      },
    ]
  }

  assert {
    condition     = azurerm_network_security_rule.inbound["ssh"].source_port_range == "*" && toset(azurerm_network_security_rule.inbound["ssh"].destination_port_ranges) == toset(["22"])
    error_message = "Unset source port range is *, a single destination port goes to destination_port_ranges."
  }

  assert {
    condition     = azurerm_network_security_rule.inbound["ssh"].destination_address_prefix == "*"
    error_message = "Unset destination address prefix defaults to *."
  }

  assert {
    condition     = toset(azurerm_network_security_rule.inbound["web"].source_port_ranges) == toset(["80", "443"]) && toset(azurerm_network_security_rule.inbound["web"].destination_port_ranges) == toset(["8080", "8443"])
    error_message = "Comma separated port ranges are split into lists."
  }

  assert {
    condition     = azurerm_network_security_rule.inbound["web"].destination_address_prefix == null
    error_message = "Destination address prefix stays null when prefixes are set."
  }

  assert {
    condition     = azurerm_network_security_rule.outbound["deny-all"].direction == "Outbound" && azurerm_network_security_rule.outbound["deny-all"].destination_port_range == "*" && azurerm_network_security_rule.outbound["deny-all"].source_port_range == "*"
    error_message = "Outbound rule with unset ports allows all ports."
  }
}

run "associations_and_diagnostics" {
  command = plan

  variables {
    subnet_ids                 = ["/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-core-dev/providers/Microsoft.Network/virtualNetworks/vnet-core-dev/subnets/subnet1"]
    nic_association            = true
    nic_ids                    = ["/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-core-dev/providers/Microsoft.Network/networkInterfaces/nic-1"]
    enable_diagnostic          = true
    log_analytics_workspace_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-core-dev/providers/Microsoft.OperationalInsights/workspaces/log-core-dev"
    logs                       = [{ category = "NetworkSecurityGroupEvent" }, { category_group = "allLogs" }]
  }

  assert {
    condition     = length(azurerm_subnet_network_security_group_association.nsg_subnet_association) == 1 && length(azurerm_network_interface_security_group_association.nsg_nic_association) == 1
    error_message = "One subnet and one NIC association are created."
  }

  assert {
    condition     = length(azurerm_monitor_diagnostic_setting.nsg_diagnostic) == 1 && length(azurerm_monitor_diagnostic_setting.nsg_diagnostic[0].enabled_log) == 2
    error_message = "Diagnostic setting is created with both log entries."
  }
}

run "disabled" {
  command = plan

  variables {
    enabled           = false
    subnet_ids        = ["/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-core-dev/providers/Microsoft.Network/virtualNetworks/vnet-core-dev/subnets/subnet1"]
    enable_diagnostic = true
    inbound_rules = [
      {
        name     = "ssh"
        priority = 101
        access   = "Allow"
        protocol = "Tcp"
      },
    ]
  }

  assert {
    condition     = length(azurerm_network_security_group.nsg) == 0 && length(azurerm_network_security_rule.inbound) == 0 && length(azurerm_subnet_network_security_group_association.nsg_subnet_association) == 0 && length(azurerm_monitor_diagnostic_setting.nsg_diagnostic) == 0
    error_message = "enabled = false creates nothing."
  }

  assert {
    condition     = output.id == null && output.network_security_group_id == null
    error_message = "Outputs are null when the module is disabled."
  }
}
