###############################################################################
# Provider configuration (same backend + provider as terraform-pve-talos-kubernetes)
###############################################################################

terraform {
  required_version = "~> 1.15"
  backend "s3" {
    bucket = "terraform-state"
    key    = "vm-docker/terraform.tfstate"

    # MinIO requires path-style access and an explicit endpoint.
    endpoints = {
      s3 = "http://10.10.20.205:19000"
    }

    # Any non-empty string satisfies the region requirement for MinIO.
    region = "pve-nzxt"

    use_path_style = true

    # MinIO does not implement these AWS-specific API calls.
    skip_credentials_validation = true
    skip_metadata_api_check     = true
    skip_region_validation      = true
    skip_requesting_account_id  = true
  }
  required_providers {
    proxmox = {
      source  = "bpg/proxmox"
      version = "~> 0.100"
    }
  }
}

provider "proxmox" {
  endpoint  = var.pve_api_url
  api_token = "${var.pve_token_id}=${var.pve_token_secret}"
  insecure  = var.pve_tls_insecure

  ssh {
    username    = var.pve_ssh_username
    private_key = var.pve_ssh_private_key
  }
}
