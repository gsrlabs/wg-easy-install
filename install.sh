#!/bin/bash
# --- install Docker
set -e

echo "🔨🤖🔧 Starting Docker installation..."

# Проверка root
if [ "$EUID" -ne 0 ]; then
  echo "❗ Please run as root: sudo bash install-docker.sh"
  exit 1
fi

echo "📦 Removing old Docker versions (if any)..."
apt-get remove -y docker docker-engine docker.io containerd runc || true

echo "📦 Updating system..."
apt-get update -y
apt-get upgrade -y

echo "📦 Installing required dependencies..."
apt-get install -y \
    ca-certificates \
    curl \
    gnupg \
    lsb-release

echo "🔑 Adding Docker GPG key..."
install -m 0755 -d /etc/apt/keyrings

curl -fsSL https://download.docker.com/linux/ubuntu/gpg | \
    gpg --dearmor -o /etc/apt/keyrings/docker.gpg

chmod a+r /etc/apt/keyrings/docker.gpg

echo "📦 Adding Docker repository..."
echo \
  "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] \
  https://download.docker.com/linux/ubuntu \
  $(lsb_release -cs) stable" | \
  tee /etc/apt/sources.list.d/docker.list > /dev/null

echo "📦 Installing Docker Engine + Compose..."
apt-get update -y
apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

echo "🚀 Enabling Docker service..."
systemctl enable docker
systemctl start docker

echo "👤 Adding current user to docker group..."
CURRENT_USER=${SUDO_USER:-$(whoami)}
usermod -aG docker $CURRENT_USER

echo "🧪 Testing Docker installation..."
docker --version
docker compose version

echo "✅ Docker installation completed!"
echo ""
echo "⚠️ IMPORTANT:"
echo "Log out and log back in (or reboot) to apply docker group permissions."
echo ""
echo "Run this to test:"
echo "docker run hello-world"

