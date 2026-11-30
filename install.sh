#!/usr/bin/env bash
# HVM Panel V10 Ultra - one-line installer (free & open source)
# Optional env: HVM_URL, HVM_DIR (default /root/hvm), HVM_SERVICE=1 (create a systemd service)
set -euo pipefail

HVM_URL="${HVM_URL:-https://files.catbox.moe/ln05ax.zip}"
HVM_DIR="${HVM_DIR:-/root/hvm}"
HVM_SERVICE="${HVM_SERVICE:-1}"

logo() {
cat <<'LOGO'

  _   ___     ____  __   ____   _    _   _ _____ _
 | | | \ \   / /  \/  | |  _ \ / \  | \ | | ____| |
 | |_| |\ \ / /| |\/| | | |_) / _ \ |  \| |  _| | |
 |  _  | \ V / | |  | | |  __/ ___ \| |\  | |___| |___
 |_| |_|  \_/  |_|  |_| |_| /_/   \_\_| \_|_____|_____|

        HVM PANEL  V10  ULTRA
        Made by Papia Gamers
LOGO
}

say() { printf '\n\033[1;36m==> %s\033[0m\n' "$*"; }
die() { printf '\033[1;31mERROR: %s\033[0m\n' "$*" >&2; exit 1; }

printf "\033[1;35m"; logo; printf "\033[0m"
[ "$(id -u)" -eq 0 ] || die "Run this script as root (sudo -i)."
command -v apt-get >/dev/null || die "Only Debian/Ubuntu (apt) is supported by this installer."

say "HVM Panel V10 Ultra - installing system packages"
export DEBIAN_FRONTEND=noninteractive
apt-get update -y
apt-get install -y curl unzip python3 python3-pip python3-venv conntrack

TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT

say "Downloading HVM from $HVM_URL"
curl -fL --retry 3 -o "$TMP/hvm.zip" "$HVM_URL" || die "Download failed."
unzip -tq "$TMP/hvm.zip" >/dev/null || die "Downloaded file is not a valid zip."

say "Extracting to $HVM_DIR"
unzip -q "$TMP/hvm.zip" -d "$TMP/x"
SRC="$(dirname "$(find "$TMP/x" -name hvm.py -not -path '*/__pycache__/*' | head -1)")"
[ -f "$SRC/hvm.py" ] || die "hvm.py not found inside the zip."
if [ -d "$HVM_DIR" ]; then
  BK="${HVM_DIR}.bak.$(date +%s)"
  say "Existing install found - backing up to $BK"
  mv "$HVM_DIR" "$BK"
  # keep the existing database/config if present
  for f in "$BK"/*.db "$BK"/.env "$BK"/instance; do
    [ -e "$f" ] && { mkdir -p "$SRC"; cp -a "$f" "$SRC/" ; }
  done
fi
mkdir -p "$(dirname "$HVM_DIR")"
mv "$SRC" "$HVM_DIR"

say "Installing Python requirements"
cd "$HVM_DIR"
pip install -r requirements.txt --break-system-packages --ignore-installed \
  || pip install -r requirements.txt --ignore-installed

if [ "$HVM_SERVICE" = "1" ] && command -v systemctl >/dev/null; then
  say "Creating systemd service (hvm)"
  cat > /etc/systemd/system/hvm.service <<EOF
[Unit]
Description=HVM Panel V10 Ultra
After=network.target

[Service]
Type=simple
WorkingDirectory=$HVM_DIR
ExecStart=$(command -v python3) $HVM_DIR/hvm.py
Restart=always
RestartSec=3

[Install]
WantedBy=multi-user.target
EOF
  systemctl daemon-reload
  systemctl enable --now hvm
  sleep 2
  systemctl --no-pager --lines=5 status hvm || true
fi

IP="$(curl -fsS https://api.ipify.org 2>/dev/null || hostname -I | awk '{print $1}')"
printf '\033[1;35m'; logo; printf '\033[0m'
cat <<EOF

================  INSTALLATION COMPLETE  ================
 Panel URL      : http://$IP:5000
 Installed in   : $HVM_DIR
 Main file      : $HVM_DIR/hvm.py
 Requirements   : $HVM_DIR/requirements.txt (installed)
 Service        : /etc/systemd/system/hvm.service
 Backup of old  : ${BK:-none}
 Install guide  : $HVM_DIR/INSTALL.md

 Useful commands:
   Status   : systemctl status hvm
   Logs     : journalctl -u hvm -f
   Restart  : systemctl restart hvm
   Stop     : systemctl stop hvm
 (open port 5000 in your firewall / cloud security group)
 HVM Panel V10 Ultra - Made by Papia Gamers
EOF
