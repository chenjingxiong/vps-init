#!/bin/bash
#
# VPS Initialization Script
# Author: OpenClaw
# Description: Automated VPS setup with Docker, 1Panel, Fail2ban, BBR3, and security configurations
# Compatible with: Debian/Ubuntu systems
#
# Usage: sudo bash vps-init.sh
#

set -e  # Exit on any error

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Logging function
log() {
    echo -e "${GREEN}[$(date +'%Y-%m-%d %H:%M:%S')]${NC} $1"
}

warn() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Check if running as root
check_root() {
    if [[ $EUID -ne 0 ]]; then
        error "This script must be run as root (use sudo)"
        exit 1
    fi
}

# Detect OS
detect_os() {
    if [[ -f /etc/os-release ]]; then
        . /etc/os-release
        OS=$ID
        VERSION=$VERSION_ID
    else
        error "Cannot detect OS version"
        exit 1
    fi
    log "Detected OS: $OS $VERSION"
}

# Update system packages
update_system() {
    log "=== Updating System Packages ==="
    apt-get update -y
    apt-get upgrade -y
    apt-get full-upgrade -y
    apt-get install -y curl wget git gnupg lsb-release software-properties-common ca-certificates
    log "✓ System updated successfully"
}

# Configure IPv4 priority
configure_ipv4_priority() {
    log "=== Configuring IPv4 Priority ==="
    cat > /etc/gai.conf << 'EOF'
# Prefer IPv4 over IPv6
precedence  ::1/128       50
precedence  ::/0          40
precedence  2002::/16     30
precedence ::/96          20
precedence ::ffff:0:0/96  100
EOF
    log "✓ IPv4 priority configured"
}

# Install Docker
install_docker() {
    log "=== Installing Docker ==="
    
    # Remove old versions if any
    apt-get remove -y docker docker-engine docker.io containerd runc || true
    
    # Add Docker's official GPG key
    install -m 0755 -d /etc/apt/keyrings
    curl -fsSL https://download.docker.com/linux/$OS/gpg | gpg --dearmor -o /etc/apt/keyrings/docker.gpg
    chmod a+r /etc/apt/keyrings/docker.gpg
    
    # Set up the repository
    echo \
      "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/$OS \
      $(. /etc/os-release && echo "$VERSION_CODENAME") stable" | \
      tee /etc/apt/sources.list.d/docker.list > /dev/null
    
    # Install Docker Engine
    apt-get update -y
    apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
    
    # Enable and start Docker
    systemctl enable docker
    systemctl start docker
    
    # Add current user to docker group (if user exists)
    if [[ -n $SUDO_USER ]]; then
        usermod -aG docker $SUDO_USER
        log "✓ Added user $SUDO_USER to docker group"
    fi
    
    log "✓ Docker installed successfully"
    docker --version
}

# Install Docker Compose standalone
install_docker_compose() {
    log "=== Installing Docker Compose Standalone ==="
    
    # Get latest version
    DOCKER_COMPOSE_VERSION=$(curl -s https://api.github.com/repos/docker/compose/releases/latest | grep 'tag_name' | cut -d\" -f4)
    
    # Download and install
    curl -SL "https://github.com/docker/compose/releases/download/${DOCKER_COMPOSE_VERSION}/docker-compose-$(uname -s)-$(uname -m)" \
        -o /usr/local/bin/docker-compose
    chmod +x /usr/local/bin/docker-compose
    
    log "✓ Docker Compose standalone installed"
    docker-compose --version
}

# Install 1Panel
install_1panel() {
    log "=== Installing 1Panel ==="
    
    # Download and run 1Panel installation script
    curl -sSL https://resource.fit2cloud.com/1panel/package/quick_start.sh -o /tmp/1panel_install.sh
    bash /tmp/1panel_install.sh
    
    log "✓ 1Panel installed successfully"
    log "📌 Access 1Panel at: http://<your-server-ip>:10086"
    log "📌 Check login credentials: cat /opt/1panel/conf/app.yaml"
}

# Install and configure Fail2ban
install_fail2ban() {
    log "=== Installing and Configuring Fail2ban ==="
    
    # Install Fail2ban
    apt-get install -y fail2ban
    
    # Create custom jail configuration
    cat > /etc/fail2ban/jail.local << 'EOF'
[DEFAULT]
bantime = 3600
findtime = 600
maxretry = 5
destemail = root@localhost
sendername = Fail2Ban
action = %(action_mwl)s

[sshd]
enabled = true
port = ssh
logpath = /var/log/auth.log
maxretry = 3
bantime = 3600

[nginx-http-auth]
enabled = true
port = http,https
logpath = /var/log/nginx/error.log
maxretry = 5
bantime = 3600

[nginx-limit-req]
enabled = true
port = http,https
logpath = /var/log/nginx/error.log
maxretry = 10
findtime = 600
bantime = 3600
EOF
    
    # Enable and start Fail2ban
    systemctl enable fail2ban
    systemctl restart fail2ban
    
    log "✓ Fail2ban installed and configured"
    fail2ban-client version
    log "📌 Status: fail2ban-client status"
    log "📌 SSH jail: fail2ban-client status sshd"
}

# Enable BBR3 TCP congestion control
enable_bbr3() {
    log "=== Enabling BBR3 TCP Congestion Control ==="
    
    # Load BBR3 kernel module
    modprobe tcp_bbr
    
    # Add to /etc/modules-load.d to load on boot
    echo "tcp_bbr" > /etc/modules-load.d/bbr.conf
    
    # Configure kernel parameters
    cat > /etc/sysctl.d/99-bbr.conf << 'EOF'
net.core.default_qdisc = fq
net.ipv4.tcp_congestion_control = bbr
net.core.rmem_max = 16777216
net.core.wmem_max = 16777216
net.ipv4.tcp_rmem = 4096 87380 16777216
net.ipv4.tcp_wmem = 4096 65536 16777216
net.ipv4.tcp_no_metrics_save = 1
net.ipv4.tcp_fastopen = 3
net.ipv4.tcp_slow_start_after_idle = 0
EOF
    
    # Apply sysctl settings
    sysctl -p /etc/sysctl.d/99-bbr.conf
    
    log "✓ BBR3 enabled"
    log "📌 Verify: sysctl net.ipv4.tcp_congestion_control"
    log "📌 Verify: lsmod | grep bbr"
}

# Configure UFW firewall
configure_firewall() {
    log "=== Configuring UFW Firewall ==="
    
    # Install UFW if not present
    apt-get install -y ufw
    
    # Reset to default
    ufw --force reset
    
    # Default policies
    ufw default deny incoming
    ufw default allow outgoing
    
    # Allow SSH (change port if needed)
    ufw allow 22/tcp comment 'SSH'
    
    # Allow 1Panel
    ufw allow 10086/tcp comment '1Panel'
    
    # Allow HTTP/HTTPS
    ufw allow 80/tcp comment 'HTTP'
    ufw allow 443/tcp comment 'HTTPS'
    
    # Enable firewall
    ufw --force enable
    
    log "✓ UFW firewall configured"
    log "📌 Status: ufw status verbose"
}

# System optimizations
optimize_system() {
    log "=== Applying System Optimizations ==="
    
    # Kernel optimizations
    cat > /etc/sysctl.d/99-sysctl.conf << 'EOF'
# System optimization settings
fs.file-max = 2097152
fs.inotify.max_user_instances = 512
fs.inotify.max_user_watches = 8192

# Network optimizations
net.core.somaxconn = 1024
net.core.netdev_max_backlog = 5000
net.ipv4.tcp_max_syn_backlog = 8192
net.ipv4.ip_local_port_range = 10000 65535
net.ipv4.tcp_tw_reuse = 1
net.ipv4.tcp_fin_timeout = 30
net.ipv4.tcp_keepalive_time = 1200
net.ipv4.tcp_keepalive_probes = 3
net.ipv4.tcp_keepalive_intvl = 15

# Swap optimization
vm.swappiness = 10
vm.dirty_ratio = 15
vm.dirty_background_ratio = 5

# Process scheduling
kernel.sched_min_granularity_ns = 10000000
kernel.sched_wakeup_granularity_ns = 15000000
EOF
    
    # Apply sysctl settings
    sysctl -p /etc/sysctl.d/99-sysctl.conf
    
    # Increase file descriptor limits
    cat > /etc/security/limits.d/99-limits.conf << 'EOF'
* soft nofile 65536
* hard nofile 65536
* soft nproc 65536
* hard nproc 65536
EOF
    
    log "✓ System optimizations applied"
}

# Print summary and next steps
print_summary() {
    log ""
    log "========================================"
    log "  VPS Initialization Complete! ✓"
    log "========================================"
    log ""
    log "Installed Components:"
    log "  • System packages updated"
    log "  • Docker + Docker Compose"
    log "  • 1Panel (Server Management)"
    log "  • Fail2ban (Security)"
    log "  • BBR3 (TCP Optimization)"
    log "  • UFW Firewall"
    log "  • System Optimizations"
    log ""
    log "Next Steps:"
    log "  1. Access 1Panel: http://<server-ip>:10086"
    log "  2. Check credentials: cat /opt/1panel/conf/app.yaml"
    log "  3. Install OpenResty through 1Panel Web Interface:"
    log "     - Log in to 1Panel"
    log "     - Go to App Store"
    log "     - Search and install OpenResty"
    log ""
    log "Useful Commands:"
    log "  • Docker status: systemctl status docker"
    log "  • Fail2ban status: fail2ban-client status"
    log "  • Firewall status: ufw status"
    log "  • Check BBR: sysctl net.ipv4.tcp_congestion_control"
    log "  • View logs: journalctl -u docker -f"
    log ""
    log "⚠️  Don't forget to:"
    log "  • Change default passwords"
    log "  • Configure SSH keys instead of password auth"
    log "  • Backup important data regularly"
    log ""
}

# Main execution
main() {
    log "Starting VPS initialization..."
    log ""
    
    check_root
    detect_os
    update_system
    configure_ipv4_priority
    install_docker
    install_docker_compose
    install_1panel
    install_fail2ban
    enable_bbr3
    configure_firewall
    optimize_system
    
    print_summary
    
    log "✅ Initialization completed successfully!"
}

# Run main function
main "$@"
