#!/bin/bash
# ============================================================
# EC2 MQTT Broker Setup Script
#
# Sets up Mosquitto MQTT broker on AWS EC2 for drone-to-drone
# LTE relay communication.
#
# Run once on your EC2 Ubuntu instance.
#
# Prerequisites:
#   - EC2 instance with IPv6 enabled (VPC, subnet, route table)
#   - Security group rules:
#     TCP 1883 from ::/0 (IPv6)
#     TCP 1883 from 0.0.0.0/0 (IPv4, optional)
#     TCP 22 from your IP (SSH)
#
# Usage: sudo ./ec2_setup.sh
# ============================================================

set -e

if [ "$EUID" -ne 0 ]; then
    echo "Please run as root: sudo ./ec2_setup.sh"
    exit 1
fi

echo "========================================"
echo "  EC2 MQTT Broker Setup"
echo "========================================"
echo ""

# Get IP addresses
echo "Getting IP addresses..."
IPV4=$(curl -s http://checkip.amazonaws.com)
IPV6=$(curl -s http://v6.ident.me 2>/dev/null || echo "NOT AVAILABLE")
echo "  IPv4: $IPV4"
echo "  IPv6: $IPV6"
echo ""

# Install Mosquitto
echo "Installing Mosquitto MQTT broker..."
apt update -qq
apt install -y mosquitto mosquitto-clients

# Configure for IPv6 and external access
echo "Configuring Mosquitto..."
cat > /etc/mosquitto/conf.d/drone-relay.conf << 'EOF'
# NavigateIO Drone LTE Relay - MQTT Configuration
listener 1883 ::
allow_anonymous true
log_type error
log_type warning
log_type notice
max_keepalive 60
persistent_client_expiration 1h
EOF

# Restart and enable
systemctl restart mosquitto
systemctl enable mosquitto

echo ""
echo "Verifying..."
systemctl status mosquitto --no-pager -l | head -5
echo ""
echo "Listening on:"
ss -tlnp | grep 1883
echo ""

echo "========================================"
echo "  SETUP COMPLETE"
echo "========================================"
echo ""
echo "  EC2 IPv4: $IPV4"
echo "  EC2 IPv6: $IPV6"
echo ""
echo "  MQTT broker running on port 1883"
echo ""
echo "  Security group rules needed:"
echo "    TCP 1883 from ::/0     (for Pi LTE IPv6)"
echo "    TCP 1883 from 0.0.0.0/0 (for IPv4 clients)"
echo ""
echo "  Test locally:"
echo "    mosquitto_sub -t 'test/#' -v &"
echo "    mosquitto_pub -t 'test/hello' -m 'working'"
echo ""
echo "  Use this IPv6 in lte_bridge.py on each Pi:"
echo "    EC2_IPV6 = \"$IPV6\""
echo "========================================"
