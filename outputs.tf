output "server_public_ip" {
  description = "Public IP address of the OpenVPN server"
  value       = civo_instance.vpn.public_ip
}

output "server_hostname" {
  description = "Hostname of the OpenVPN server"
  value       = civo_instance.vpn.hostname
}

output "ovpn_profile_path" {
  description = "Local path to the downloaded .ovpn client profile"
  value       = "${path.module}/${var.client_name}.ovpn"
}

output "ssh_command" {
  description = "SSH command to connect to the VPN server"
  value       = "ssh -i ${var.ssh_private_key_path} civo@${civo_instance.vpn.public_ip}"
}

output "vpn_endpoint" {
  description = "OpenVPN connection endpoint"
  value       = "${civo_instance.vpn.public_ip}:${var.vpn_port}/${var.vpn_protocol}"
}
