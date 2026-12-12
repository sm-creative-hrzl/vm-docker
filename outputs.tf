output "vmid" {
  value = module.docker_host.vmid
}

output "name" {
  value = module.docker_host.name
}

output "mac_address" {
  description = "Use this to find the DHCP lease; set a reservation and put the IP in the VM_HOST org variable."
  value       = module.docker_host.mac_address
}
