#!/bin/sh
# --- install Docker (with POSIX-compatible root check)
set -e

echo "🔨🤖🔧 Starting Docker installation..."

# ✅ УНИВЕРСАЛЬНАЯ ПРОВЕРКА ROOT (работает в sh)
if [ "$(id -u)" -ne 0 ]; then
  echo "❗ Please run as root: curl -fsSL ... | sudo sh"
  exit 1
fi

# ✅ ПРОВЕРКА: установлен ли уже Docker?
if command -v docker >/dev/null 2>&1 && docker --version >/dev/null 2>&1; then
  echo "✅ Docker уже установлен. Пропускаем установку."
else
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
  usermod -aG docker "$CURRENT_USER"

  echo "🧪 Testing Docker installation..."
  docker --version
  docker compose version

  echo "✅ Docker installation completed!"
fi

echo "📥 Cloning wg-easy repository..."

# Используем текущую директорию + wg-easy
INSTALL_DIR="./wg-easy"

if [ -d "$INSTALL_DIR" ]; then
  echo "⚠️ Directory $INSTALL_DIR already exists. Pulling latest changes..."
  cd "$INSTALL_DIR"
  git pull
else
  git clone https://github.com/gsrlabs/wg-easy-install.git "$INSTALL_DIR"
  cd "$INSTALL_DIR"
fi

echo "🚀 Starting wg-easy container..."

docker compose pull
docker compose up -d

echo "⏳ Waiting a few seconds for container to start..."
sleep 5

if docker ps | grep -q wg-easy; then
  LOCAL_IP=$(hostname -I | awk '{print $1}')
  echo ""
  echo "✅ wg-easy успешно запущен!"
  echo "🌍 Web UI:"
  echo "http://$LOCAL_IP:51821"
  echo ""
else
  echo "❌ Ошибка запуска контейнера. Проверьте логи:"
  echo "docker logs wg-easy"
  exit 1
fi

