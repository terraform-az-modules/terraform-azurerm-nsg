output "security_group_id" {
  value       = module.nsg.id
  description = "Network Security Group ID."
}

output "security_group_name" {
  value       = module.nsg.name
  description = "Network Security Group name."
}
