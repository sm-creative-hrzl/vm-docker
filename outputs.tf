output "vmid" {
  value = module.docker_host.vmid
}

output "name" {
  value = module.docker_host.name
}

output "mac_address" {
  description = "MAC of the primary NIC (handy for a DHCP reservation)."
  value       = module.docker_host.mac_address
}

output "pve_node" {
  description = "Proxmox node hosting the VM (used by the deploy workflow to query the guest agent)."
  value       = var.pve_node
}

output "base_domain" {
  description = "Base domain passed to scripts/provision.sh."
  value       = var.base_domain
}
