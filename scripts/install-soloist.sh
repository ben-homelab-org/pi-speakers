#!/usr/bin/env bash
# Install Spotify Soloist (Spotify Connect, named after the hostname) on a
# Raspberry Pi OS Trixie host, as the login user. Safe to re-run. Used by
# bootstrap.sh on rpi3, and run over SSH on other Pis (see README).
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# Install $1 to $2 for the login user; restart the running user units in $@
# only if the file changed.
install_user_config() {
    local src="$1" dst="$2"; shift 2
    if cmp -s "$src" "$dst"; then
        echo "  unchanged $dst"
        return
    fi
    install -D -m 644 "$src" "$dst"
    echo "  installed $dst"
    systemctl --user daemon-reload
    for unit in "$@"; do
        systemctl --user try-restart "$unit"
        echo "  restarted $unit"
    done
}

# Without recommends, so pipewire-alsa does not take over the ALSA default
# device that other players (shairport-sync, the Cast receiver) open directly.
sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq --no-install-recommends \
    curl pipewire pipewire-pulse wireplumber

# A lingering user manager runs PipeWire and Soloist without a login session.
sudo loginctl enable-linger "$USER"
sudo systemctl start "user@$UID.service"
export XDG_RUNTIME_DIR="/run/user/$UID"
install_user_config "$REPO_ROOT/config/wireplumber-rpi3.conf" \
    "$HOME/.config/wireplumber/wireplumber.conf.d/50-rpi3.conf" wireplumber
systemctl --user enable --now pipewire pipewire-pulse wireplumber
sed "s|@REPO_ROOT@|$REPO_ROOT|g" "$REPO_ROOT/config/soloist-update.service" \
    > "${TMPDIR:-/tmp}/soloist-update.service"
install_user_config "${TMPDIR:-/tmp}/soloist-update.service" \
    "$HOME/.config/systemd/user/soloist-update.service"
install_user_config "$REPO_ROOT/config/soloist-update.timer" \
    "$HOME/.config/systemd/user/soloist-update.timer"
install_user_config "$REPO_ROOT/config/soloist.service" \
    "$HOME/.config/systemd/user/soloist.service" soloist
systemctl --user enable --now soloist-update.timer
bash "$REPO_ROOT/scripts/update-soloist.sh"
SOLOIST_DATA="$HOME/.local/share/soloist"
if [[ -s "$SOLOIST_DATA/credentials/api_key" ]]; then
    chmod -R go-rwx "$SOLOIST_DATA"
    systemctl --user enable --now soloist
else
    echo "  no API key: generate one at https://developer.spotify.com/dashboard/soloist,"
    echo "  run '~/.local/bin/soloist setup-api-key' and paste it, then re-run this script"
fi
