###############################################################################
# Proxmox VE connection + VM sizing variables
###############################################################################

# --- Connection -------------------------------------------------------------

variable "pve_api_url" {
  description = "Proxmox VE API endpoint, e.g. https://pve01.example.com:8006/"
  type        = string
}

variable "pve_token_id" {
  description = "Proxmox API token ID, e.g. root@pam!terraform"
  type        = string
  sensitive   = true
}

variable "pve_token_secret" {
  description = "Proxmox API token secret (UUID)."
  type        = string
  sensitive   = true
}

variable "pve_node" {
  description = "Name of the Proxmox node on which to create the VM."
  type        = string
}

variable "pve_tls_insecure" {
  description = "Skip TLS verification against the Proxmox API (homelabs often use self-signed certs)."
  type        = bool
}

variable "pve_ssh_username" {
  description = "SSH username the Proxmox provider uses for host-side operations."
  type        = string
}

variable "pve_ssh_private_key" {
  description = "Private key (org secret PVE_SSH_PRIVATE_KEY via TF_VAR_pve_ssh_private_key) authorised for pve_ssh_username on the node. Needed to upload the autoinstall snippet."
  type        = string
  sensitive   = true
}

# --- VM ---------------------------------------------------------------------

variable "vm_type" {
  description = "pve-vm-module recipe (talos, linux, win11, custom)."
  type        = string
}

variable "base_domain" {
  description = "Base domain for the Traefik hostnames (git.<d>, grafana.<d>, auth.<d>); passed to provisioning."
  type        = string
}

variable "description" {
  description = "Human-readable VM description shown in Proxmox."
  type        = string
}

variable "workload_name" {
  description = "Workload name. The VM is named linux-<workload_name>."
  type        = string
}

variable "common_tags" {
  description = "Tags applied to the Proxmox VM."
  type        = list(string)
}

# Sized for Traefik + Gitea + Prometheus/Grafana + Authentik (~5-6 GiB in use).
variable "vm_cpu" {
  description = "vCPU cores."
  type        = number
}

variable "vm_memory" {
  description = "Memory (MiB)."
  type        = number
}

variable "vm_disk_size" {
  description = "Boot disk size (GiB). Holds Docker images, Gitea repos and Prometheus data."
  type        = number
}

# --- ISO / storage / network ------------------------------------------------

variable "iso_datastore_id" {
  description = "Datastore holding the ISO. Must support 'iso' content (e.g. local)."
  type        = string
}

variable "iso_file_name" {
  description = "Ubuntu Server ISO already uploaded to iso_datastore_id."
  type        = string
}

variable "vm_datastore_id" {
  description = "Datastore for the VM boot disk."
  type        = string
}

variable "cloudinit_datastore_id" {
  description = "Datastore for the cloud-init drive (unused by the linux recipe, required by the module)."
  type        = string
}

variable "network_bridge" {
  description = "Proxmox bridge the VM NIC attaches to."
  type        = string
}

variable "vlan_id" {
  description = "Optional VLAN tag. null disables tagging."
  type        = number
}

variable "wait_for_agent_ip" {
  description = "Wait for the QEMU guest agent to report an IP. false: the installer ISO has no agent, so a clean apply must not wait."
  type        = bool
}

variable "vm_user" {
  description = "Initial OS user created by the autoinstall (org secret VM_USER via TF_VAR_vm_user)."
  type        = string
  sensitive   = true
}

variable "vm_password" {
  description = "Initial OS password (org secret VM_PASSWORD via TF_VAR_vm_password)."
  type        = string
  sensitive   = true
}

variable "snippets_datastore_id" {
  description = "Datastore with 'snippets' content enabled, holding the autoinstall user-data."
  type        = string
}

variable "keyboard_layout" {
  description = "Proxmox console keyboard layout for the VM (de-ch = Swiss German)."
  type        = string
}
