# VPS Initialization Script

A comprehensive automated setup script for fresh VPS instances running Debian/Ubuntu.

## Features

✅ **System Update** - Updates all system packages to the latest version  
✅ **Docker Installation** - Installs the latest Docker with Docker Compose  
✅ **Docker Compose** - Standalone Docker Compose for container orchestration  
✅ **1Panel** - Modern server management panel with web interface  
✅ **Fail2ban** - Security protection against brute-force attacks  
✅ **IPv4 Priority** - Configures system to prefer IPv4 connections  
✅ **BBR3** - Enables BBR3 TCP congestion control for better network performance  
✅ **UFW Firewall** - Automated firewall configuration with sensible defaults  
✅ **System Optimization** - Kernel and system parameter tuning  

## Compatibility

- Debian 10/11/12
- Ubuntu 18.04/20.04/22.04/24.04

## Quick Start

```bash
# Download the script
curl -O https://raw.githubusercontent.com/YOUR_USERNAME/vps-init/main/vps-init.sh

# Make it executable
chmod +x vps-init.sh

# Run with sudo
sudo bash vps-init.sh
```

Or clone this repository:

```bash
git clone https://github.com/YOUR_USERNAME/vps-init.git
cd vps-init
sudo bash vps-init.sh
```

## What Gets Installed

### Docker & Docker Compose
- Latest Docker Engine with BuildKit and Compose Plugin
- Standalone Docker Compose binary
- Current user added to docker group

### 1Panel
- Modern web-based server management panel
- Accessible at `http://<your-server-ip>:10086`
- Credentials stored in `/opt/1panel/conf/app.yaml`

### Fail2ban
- SSH protection (3 attempts → 1 hour ban)
- Nginx HTTP authentication protection
- Nginx rate limiting protection

### Network Optimizations
- BBR3 TCP congestion control
- Optimized kernel parameters
- Increased file descriptor limits
- IPv4 priority configuration

### Firewall (UFW)
- Default deny incoming traffic
- Allow SSH (port 22)
- Allow HTTP (port 80)
- Allow HTTPS (port 443)
- Allow 1Panel (port 10086)

## Post-Installation Steps

### 1. Access 1Panel

```bash
# Check 1Panel credentials
cat /opt/1panel/conf/app.yaml
```

Then visit: `http://<your-server-ip>:10086`

### 2. Install OpenResty via 1Panel

1. Log in to 1Panel
2. Navigate to **App Store**
3. Search for **OpenResty**
4. Click **Install**
5. Configure as needed

### 3. Security Best Practices

```bash
# Change default passwords
# Configure SSH key authentication (recommended)
# Disable password authentication in /etc/ssh/sshd_config

# Check Fail2ban status
fail2ban-client status

# Check firewall status
ufw status verbose

# Verify BBR3 is active
sysctl net.ipv4.tcp_congestion_control
lsmod | grep bbr
```

### 4. Useful Commands

```bash
# Docker
systemctl status docker
docker --version
docker-compose --version

# 1Panel
systemctl status 1panel
cat /opt/1panel/conf/app.yaml

# Fail2ban
fail2ban-client status
fail2ban-client status sshd
fail2ban-client unbanip <IP_ADDRESS>

# Firewall
ufw status
ufw allow <PORT>/tcp
ufw delete allow <PORT>/tcp

# Logs
journalctl -u docker -f
journalctl -u 1panel -f
tail -f /var/log/auth.log
```

## Customization

### Modify SSH Port

Edit the script and change the port in the `configure_firewall()` function:

```bash
ufw allow 2222/tcp comment 'SSH'
```

Then update `/etc/ssh/sshd_config` with `Port 2222` and restart SSH.

### Change Firewall Rules

Modify the `configure_firewall()` function in the script to add or remove ports.

### Adjust Fail2ban Settings

Edit `/etc/fail2ban/jail.local` after installation or modify the script's `install_fail2ban()` function.

## Troubleshooting

### 1Panel Not Accessible

```bash
# Check if service is running
systemctl status 1panel

# Check firewall
ufw status

# Check port
ss -tlnp | grep 10086
```

### Docker Not Working

```bash
# Check service
systemctl status docker

# Test docker
docker run hello-world

# Check if user is in docker group
groups
```

### BBR3 Not Active

```bash
# Load module manually
modprobe tcp_bbr

# Check sysctl
sysctl net.ipv4.tcp_congestion_control

# Check module
lsmod | grep bbr
```

## Uninstallation

To remove installed components:

```bash
# Remove Docker
apt-get purge -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

# Remove 1Panel
bash /usr/local/bin/1panel uninstall

# Remove Fail2ban
apt-get purge -y fail2ban

# Disable UFW
ufw disable
```

## License

MIT License - Feel free to use and modify as needed.

## Contributing

Contributions are welcome! Please feel free to submit issues or pull requests.

## Author

Created with OpenClaw

---

**Note:** Always backup important data before running initialization scripts on production servers.
