#!/bin/bash
set -euo pipefail

trap 'echo "❌ Script lỗi tại dòng $LINENO"; exit 1' ERR
echo "======================================"
echo "Script auto setup"
echo "======================================"
echo ""

if ! sudo -n true 2>/dev/null; then
  echo "⚠️  Script cần quyền sudo. Vui lòng nhập password:"
  sudo -v
fi

echo "🔄 [1/9] Updating system & prerequisites..."
sudo apt update -qq
sudo DEBIAN_FRONTEND=noninteractive apt upgrade -y -qq
sudo DEBIAN_FRONTEND=noninteractive apt install -y -qq \
  curl software-properties-common ca-certificates gnupg

echo "📡 [2/9] Installing Tailscale (nếu chưa có)..."
if ! command -v tailscale &>/dev/null; then
  curl -fsSL https://tailscale.com/install.sh | sh
else
  echo "   ✓ Tailscale already installed"
fi

echo "🧰 [3/9] Ensuring tailscaled service..."
sudo systemctl enable --now tailscaled

echo "🔐 [4/9] Connecting to Tailscale..."
: "${TS_AUTH_KEY:?TS_AUTH_KEY chưa đặt. Chạy: export TS_AUTH_KEY='tskey-auth-...'}"
sudo tailscale up --auth-key="${TS_AUTH_KEY}"

echo "🖥️  [5/9] Installing XFCE Desktop..."
sudo DEBIAN_FRONTEND=noninteractive apt install -y -qq xfce4 xfce4-goodies \
  xauth dbus-x11

echo "🔌 [6/9] Adding X2Go PPA..."
sudo add-apt-repository ppa:x2go/stable -y
sudo apt update -qq

echo "📦 [7/9] Installing X2Go Server..."
sudo DEBIAN_FRONTEND=noninteractive apt install -y -qq x2goserver x2goserver-xsession

echo "🚀 [8/9] Enabling X2Go Server service..."
sudo systemctl enable --now x2goserver || true  # một số bản không có unit, X2Go vẫn hoạt động

echo "⚙️  [9/9] Creating ~/.xsession for XFCE..."
printf '%s\n' '#!/bin/bash' 'startxfce4' | tee "$HOME/.xsession" >/dev/null
chmod +x "$HOME/.xsession"

echo ""
echo "======================================"
echo "  ✅ Setup hoàn tất!"
echo "======================================"
echo ""

TAIL_IP="$(tailscale ip -4 | head -n1 || true)"
USER_NAME="$(whoami)"

echo "📍 Tailscale IP: ${TAIL_IP:-N/A}"
echo "👤 Username: $USER_NAME"
echo ""
echo "======================================"
