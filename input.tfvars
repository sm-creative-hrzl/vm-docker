# pve_api_url, pve_token_id, pve_token_secret, pve_ssh_private_key, vm_user and vm_password come from the workflow env (TF_VAR_*).

# --- Proxmox ----------------------------------------------------------------
pve_node         = "pve-nzxt"
pve_tls_insecure = true
pve_ssh_username = "root"

# --- VM ---------------------------------------------------------------------
vm_type       = "linux"
workload_name = "docker-host"
description   = "Ubuntu docker host (Traefik, Gitea, Grafana/Prometheus, Authentik) — managed by Terraform"
common_tags   = ["terraform", "ubuntu", "docker"]

# Sized for Traefik + Gitea + Prometheus/Grafana + Authentik (~5-6 GiB in use).
vm_cpu       = 4
vm_memory    = 12288 # MiB
vm_disk_size = 100   # GiB

# --- ISO / storage / network ------------------------------------------------
snippets_datastore_id  = "local" # needs 'snippets' content enabled
iso_datastore_id       = "local"
iso_file_name          = "ubuntu-26.04-live-server-amd64.iso"
vm_datastore_id        = "local-lvm"
cloudinit_datastore_id = "local-lvm"
network_bridge         = "vmbr0"
vlan_id                = null

# --- Apps -------------------------------------------------------------------
base_domain       = "lab.smcreative.ch"
wait_for_agent_ip = false # no guest agent until provision.sh has run
keyboard_layout   = "de-ch"
