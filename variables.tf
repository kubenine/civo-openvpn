variable "server_name" {
  description = "Base name used for the instance hostname, SSH key, network, and firewall"
  type        = string
  default     = "openvpn-server"
}

variable "region" {
  description = "Civo region to deploy the VPN server"
  type        = string
  default     = "MUM1"
}

variable "instance_size" {
  description = "Civo instance size. g4s.xsmall (1CPU/1GB) is sufficient for a personal VPN."
  type        = string
  default     = "g4s.xsmall"
}

variable "ssh_public_key_path" {
  description = "Path to the SSH public key to be installed on the instance"
  type        = string
  default     = "~/.ssh/id_rsa.pub"
}

variable "ssh_private_key_path" {
  description = "Path to the SSH private key used to connect after provisioning"
  type        = string
  default     = "~/.ssh/id_rsa"
}

variable "vpn_port" {
  description = "Port OpenVPN will listen on"
  type        = number
  default     = 1194
}

variable "vpn_protocol" {
  description = "Transport protocol for OpenVPN: udp (recommended) or tcp"
  type        = string
  default     = "udp"

  validation {
    condition     = contains(["udp", "tcp"], var.vpn_protocol)
    error_message = "vpn_protocol must be 'udp' or 'tcp'."
  }
}

variable "dns_provider" {
  description = <<-EOT
    DNS resolver for VPN clients. Supported values:
      system, unbound, cloudflare, quad9, quad9-uncensored,
      fdn, dnswatch, opendns, google, yandex, adguard, nextdns, custom
  EOT
  type        = string
  default     = "cloudflare"
}

variable "client_name" {
  description = "Name for the initial OpenVPN client profile (.ovpn file)"
  type        = string
  default     = "client"
}
