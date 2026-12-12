###############################################################################
# Proxmox VM — Ubuntu Server (installed manually from ISO, then provisioned
# with scripts/provision.sh)
###############################################################################

# Changes when the autoinstall template changes; forces the snippet to be re-uploaded.
resource "terraform_data" "user_data_template" {
  input = filesha256("${path.module}/autoinstall/user-data.tftpl")
}

# Ubuntu autoinstall config, attached to the VM as a cloud-init (NoCloud) drive.
# Needs the datastore to have "snippets" content enabled (Datacenter > Storage).
resource "proxmox_virtual_environment_file" "user_data" {
  node_name    = var.pve_node
  datastore_id = var.snippets_datastore_id
  content_type = "snippets"

  source_raw {
    data = templatefile("${path.module}/autoinstall/user-data.tftpl", {
      hostname      = var.workload_name
      username      = var.vm_user
      password_hash = bcrypt(var.vm_password)
    })
    file_name = "${var.workload_name}-user-data.yaml"
  }

  # bcrypt() salts randomly, so the content differs on every plan. provision.sh
  # sets the real password anyway; the snippet is only re-uploaded when the
  # template file changes.
  lifecycle {
    ignore_changes       = [source_raw]
    replace_triggered_by = [terraform_data.user_data_template]
  }
}

module "docker_host" {
  source = "github.com/sm-creative-hrzl/pve-vm-module//pve-vm?ref=feat/ubuntu-provision-template"

  pve_node          = var.pve_node
  vm_type           = var.vm_type
  keyboard_layout   = var.keyboard_layout
  user_data_file_id = proxmox_virtual_environment_file.user_data.id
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
