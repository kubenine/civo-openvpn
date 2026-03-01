terraform {
  required_version = ">= 1.3"

  required_providers {
    civo = {
      source  = "civo/civo"
      version = "~> 1.1"
    }
    null = {
      source  = "hashicorp/null"
      version = "~> 3.0"
    }
  }
}

provider "civo" {
  # Token is read from the CIVO_TOKEN environment variable automatically
  region = var.region
}

# ─── SSH Key ────────────────────────────────────────────────────────────────────

resource "civo_ssh_key" "vpn" {
  name       = "${var.server_name}-key"
  public_key = file(var.ssh_public_key_path)
}

# ─── Network ────────────────────────────────────────────────────────────────────

resource "civo_network" "vpn" {
  label = "${var.server_name}-network"
}

# ─── Firewall ───────────────────────────────────────────────────────────────────

resource "civo_firewall" "vpn" {
  name                 = "${var.server_name}-firewall"
  network_id           = civo_network.vpn.id
  create_default_rules = false

  ingress_rule {
    label      = "ssh"
    protocol   = "tcp"
    port_range = "22"
    cidr       = ["0.0.0.0/0"]
    action     = "allow"
  }

  ingress_rule {
    label      = "openvpn"
    protocol   = var.vpn_protocol
    port_range = tostring(var.vpn_port)
    cidr       = ["0.0.0.0/0"]
    action     = "allow"
  }

  egress_rule {
    label      = "all-tcp"
    protocol   = "tcp"
    port_range = "1-65535"
    cidr       = ["0.0.0.0/0"]
    action     = "allow"
  }

  egress_rule {
    label      = "all-udp"
    protocol   = "udp"
    port_range = "1-65535"
    cidr       = ["0.0.0.0/0"]
    action     = "allow"
  }
}

# ─── Disk Image ─────────────────────────────────────────────────────────────────

data "civo_disk_image" "debian" {
  filter {
    key    = "name"
    values = ["debian-11"]
  }
}

# ─── Instance ───────────────────────────────────────────────────────────────────

resource "civo_instance" "vpn" {
  hostname    = var.server_name
  size        = var.instance_size
  disk_image  = element(data.civo_disk_image.debian.diskimages, 0).id
  network_id  = civo_network.vpn.id
  firewall_id = civo_firewall.vpn.id
  sshkey_id   = civo_ssh_key.vpn.id
  notes       = "OpenVPN server managed by Terraform"
}

# ─── OpenVPN Installation ────────────────────────────────────────────────────────
#
# Uses angristan/openvpn-install with the new CLI interface (--endpoint, --port, etc.)
# After installation the .ovpn client config is copied to the local machine.

resource "null_resource" "install_openvpn" {
  depends_on = [civo_instance.vpn]

  triggers = {
    instance_id = civo_instance.vpn.id
  }

  connection {
    type        = "ssh"
    host        = civo_instance.vpn.public_ip
    user        = "civo"   # Civo Debian images use 'civo', not 'root'
    private_key = file(var.ssh_private_key_path)
    timeout     = "5m"
  }

  # Wait for cloud-init / apt locks to settle, then install OpenVPN
  provisioner "remote-exec" {
    inline = [
      # Wait for any background apt processes (cloud-init, unattended-upgrades)
      "while sudo fuser /var/lib/dpkg/lock-frontend >/dev/null 2>&1; do sleep 2; done",
      # Remove broken bullseye-backports repo present in Civo's Debian 11 image
      "sudo rm -f /etc/apt/sources.list.d/backports.list",
      "sudo apt-get update -y -qq",
      "sudo apt-get install -y -qq curl",

      # Download the installer
      "sudo curl -fsSL https://raw.githubusercontent.com/angristan/openvpn-install/master/openvpn-install.sh -o /root/openvpn-install.sh",
      "sudo chmod +x /root/openvpn-install.sh",

      # Install OpenVPN using the new CLI interface
      join(" ", [
        "sudo /root/openvpn-install.sh install",
        "--endpoint ${civo_instance.vpn.public_ip}",
        "--port ${var.vpn_port}",
        "--protocol ${var.vpn_protocol}",
        "--dns ${var.dns_provider}",
        "--client ${var.client_name}",
      ]),

      # The installer writes the .ovpn to ~/client.ovpn which resolves to
      # /home/civo/client.ovpn (SUDO_USER home dir detection by the script)
    ]
  }

  # Copy the generated .ovpn profile to the local machine
  provisioner "local-exec" {
    command = <<-EOT
      scp \
        -o StrictHostKeyChecking=no \
        -o UserKnownHostsFile=/dev/null \
        -i ${var.ssh_private_key_path} \
        civo@${civo_instance.vpn.public_ip}:/home/civo/${var.client_name}.ovpn \
        ${path.module}/${var.client_name}.ovpn
    EOT
  }
}
