#!/usr/bin/env bash
# Provision rpi3 as a network speaker. Safe to re-run: every step checks state
# first, and services restart only when their config file changed.
# Runs as the login user with passwordless sudo (set by cloud-init/user-data).
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Headphone jack hardware level. The jack clips near the top of its range;
# lower this if the speaker distorts at full player volume.
HEADPHONE_LEVEL="${HEADPHONE_LEVEL:-90%}"

step() { printf '\n==> %s\n' "$*"; }

# Install $1 to $2; restart the units in $@ only if the file changed.
install_config() {
    local src="$1" dst="$2"; shift 2
    if sudo cmp -s "$src" "$dst"; then
        echo "  unchanged $dst"
        return
    fi
    sudo install -D -m 644 "$src" "$dst"
    echo "  installed $dst"
    for unit in "$@"; do
        sudo systemctl restart "$unit"
        echo "  restarted $unit"
    done
}

step "apt packages"
RASPOTIFY_KEY=/usr/share/keyrings/raspotify_key.asc
RASPOTIFY_LIST=/etc/apt/sources.list.d/raspotify.list
if [[ ! -f "$RASPOTIFY_KEY" ]]; then
    sudo curl -fsSL https://dtcooper.github.io/raspotify/key.asc -o "$RASPOTIFY_KEY"
    sudo chmod 644 "$RASPOTIFY_KEY"
fi
echo "deb [signed-by=$RASPOTIFY_KEY] https://dtcooper.github.io/raspotify raspotify main" \
    | sudo tee "$RASPOTIFY_LIST" >/dev/null
sudo apt-get update -qq
sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq \
    alsa-utils git raspotify shairport-sync

step "wifi"
install_config "$REPO_ROOT/config/wifi-powersave-off.conf" \
    /etc/NetworkManager/conf.d/wifi-powersave-off.conf NetworkManager

step "audio output"
install_config "$REPO_ROOT/config/asound.conf" /etc/asound.conf raspotify shairport-sync
sudo amixer -q -c Headphones sset PCM "$HEADPHONE_LEVEL" unmute
sudo alsactl store

step "players"
install_config "$REPO_ROOT/config/raspotify.conf" /etc/raspotify/conf raspotify
install_config "$REPO_ROOT/config/shairport-sync.conf" /etc/shairport-sync.conf shairport-sync
sudo systemctl enable --now raspotify shairport-sync

step "tailscale"
if ! command -v tailscale >/dev/null; then
    curl -fsSL https://tailscale.com/install.sh | sh
fi
sudo systemctl enable --now tailscaled
tailscale status >/dev/null 2>&1 || echo "  not logged in: run 'sudo tailscale up' once"

step "pull-timer"
sed "s|@REPO_ROOT@|$REPO_ROOT|g; s|@USER@|$USER|g" "$REPO_ROOT/config/rpi3-config-pull.service" \
    > "${TMPDIR:-/tmp}/rpi3-config-pull.service"
install_config "${TMPDIR:-/tmp}/rpi3-config-pull.service" /etc/systemd/system/rpi3-config-pull.service
install_config "$REPO_ROOT/config/rpi3-config-pull.timer" /etc/systemd/system/rpi3-config-pull.timer
sudo systemctl daemon-reload
sudo systemctl enable --now rpi3-config-pull.timer

step "done"
systemctl is-active raspotify shairport-sync tailscaled rpi3-config-pull.timer
