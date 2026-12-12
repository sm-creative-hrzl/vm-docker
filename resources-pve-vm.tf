###############################################################################
# Proxmox VM — Ubuntu Server (installed manually from ISO, then provisioned
# with scripts/provision.sh)
###############################################################################

module "docker_host" {
  source = "github.com/sm-creative-hrzl/pve-vm-module//pve-vm?ref=feat/ubuntu-provision-template"

  pve_node          = var.pve_node
  vm_type           = var.vm_type
  wait_for_agent_ip = var.wait_for_agent_ip
  workload_name     = var.workload_name
  description       = var.description
  tags              = var.common_tags

  iso_datastore_id = var.iso_datastore_id
  iso_file_name    = var.iso_file_name

  cpu       = var.vm_cpu
  memory    = var.vm_memory
  disk_size = var.vm_disk_size

  datastore_id           = var.vm_datastore_id
  cloudinit_datastore_id = var.cloudinit_datastore_id

  network_bridge = var.network_bridge
  vlan_id        = var.vlan_id
}
