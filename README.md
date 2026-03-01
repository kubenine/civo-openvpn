# civo-openvpn

Deploy a personal OpenVPN server on [Civo](https://www.civo.com/) in under 5 minutes using Terraform.

![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.3-623CE4?logo=terraform)

---

## Prerequisites

- A [Civo account](https://dashboard.civo.com/signup) with an API token
- [Terraform](https://developer.hashicorp.com/terraform/install) ≥ 1.3
- An SSH key pair (`~/.ssh/id_rsa` + `~/.ssh/id_rsa.pub` by default)

---

## Quick Start

1. **Clone the repo**

   ```bash
   git clone https://github.com/youruser/civo-openvpn.git
   cd civo-openvpn
   ```

2. **Set your Civo API token**

   ```bash
   export CIVO_TOKEN="your-civo-api-token"
   ```

3. **Configure your variables**

   ```bash
   cp terraform.tfvars.example terraform.tfvars
   # Edit terraform.tfvars — at minimum set your region
   ```

4. **Provision**

   ```bash
   terraform init && terraform apply
   ```

   After ~3 minutes, `client.ovpn` will be downloaded to the current directory.

5. **Connect**

   Import `client.ovpn` into your VPN client:
   - **macOS**: [Tunnelblick](https://tunnelblick.net/) — drag and drop the file
   - **Windows / iOS / Android**: [OpenVPN Connect](https://openvpn.net/client/)
   - **Linux**: `sudo nmcli connection import type openvpn file client.ovpn`

---

## Variables

| Name | Default | Description |
|------|---------|-------------|
| `server_name` | `openvpn-server` | Base name for the instance, SSH key, network, and firewall |
| `region` | `MUM1` | Civo region to deploy into (see below) |
| `instance_size` | `g4s.xsmall` | Civo instance size (1 CPU / 1 GB is sufficient) |
| `ssh_public_key_path` | `~/.ssh/id_rsa.pub` | Path to your SSH public key |
| `ssh_private_key_path` | `~/.ssh/id_rsa` | Path to your SSH private key |
| `vpn_port` | `1194` | Port OpenVPN listens on |
| `vpn_protocol` | `udp` | Transport protocol: `udp` (recommended) or `tcp` |
| `dns_provider` | `cloudflare` | DNS resolver for VPN clients (see options below) |
| `client_name` | `client` | Name for the generated `.ovpn` profile |

**DNS provider options:** `system`, `unbound`, `cloudflare`, `quad9`, `google`, `adguard`, `nextdns`, `custom`

---

## Available Regions

| Code | Location |
|------|----------|
| `LON1` | London, UK |
| `NYC1` | New York, USA |
| `FRA1` | Frankfurt, Germany |
| `PHX1` | Phoenix, USA |
| `MUM1` | Mumbai, India |

---

## Cleanup

```bash
terraform destroy
```

This removes the VM, firewall, network, and SSH key from your Civo account. The local `client.ovpn` file is not deleted automatically.

---

## How It Works

Terraform provisions a Debian 11 instance on Civo with a dedicated network and firewall that allows SSH and OpenVPN traffic. It then SSHes into the instance and runs [angristan/openvpn-install](https://github.com/angristan/openvpn-install) using its CLI interface (`--endpoint`, `--port`, `--protocol`, `--dns`, `--client`) to perform a fully automated installation. Once complete, the generated `.ovpn` client profile is copied to your local machine via `scp`.
