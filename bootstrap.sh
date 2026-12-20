#!/usr/bin/env bash
# Provision rpi3 as a network speaker. Safe to re-run: every step checks state
# first, and services restart only when their config file changed.
# Runs as the login user with passwordless sudo (set by cloud-init/user-data).
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Headphone jack hardware level. The jack clips near the top of its range;
# lower this if the speaker distorts at full player volume.
HEADPHONE_LEVEL="${HEADPHONE_LEVEL:-0dB}"

step() { printf '\n==> %s\n' "$*"; }

# Install $1 to $2; restart the running units in $@ only if the file changed.
install_config() {
    local src="$1" dst="$2"; shift 2
    if sudo cmp -s "$src" "$dst"; then
        echo "  unchanged $dst"
        return
    fi
    sudo install -D -m 644 "$src" "$dst"
    echo "  installed $dst"
    sudo systemctl daemon-reload
    for unit in "$@"; do
        # try-restart: a unit that isn't running yet is started by its own step.
        sudo systemctl try-restart "$unit"
        echo "  restarted $unit"
    done
}

# install_config for a file owned by the login user; $@ are user units.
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

step "apt packages"
sudo apt-get update -qq
sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq \
    alsa-utils git podman shairport-sync
# PipeWire for Soloist only. Without recommends, so pipewire-alsa does not take
# over the ALSA default device that shairport-sync and the Cast receiver use.
sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq --no-install-recommends \
    pipewire pipewire-pulse wireplumber

step "wifi"
install_config "$REPO_ROOT/config/wifi-powersave-off.conf" \
    /etc/NetworkManager/conf.d/wifi-powersave-off.conf NetworkManager

step "audio output"
install_config "$REPO_ROOT/config/asound.conf" /etc/asound.conf shairport-sync cast-audio
sudo amixer -q -c Headphones sset PCM "$HEADPHONE_LEVEL" unmute
sudo alsactl store

step "players"
install_config "$REPO_ROOT/config/shairport-sync.conf" /etc/shairport-sync.conf shairport-sync
sudo systemctl enable --now shairport-sync

step "spotify (soloist)"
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
    echo "  run '~/.local/bin/soloist setup-api-key' and paste it, then re-run bootstrap.sh"
fi

step "cast receiver"
sudo install -d /var/lib/cast-audio
install_config "$REPO_ROOT/config/cast-audio.container" \
    /etc/containers/systemd/cast-audio.container cast-audio
sudo systemctl start cast-audio
# Speakers live in /var/lib/cast-audio; create the jack speaker on a fresh install.
routes="$(curl -fsS --retry 60 --retry-delay 5 --retry-all-errors http://localhost:8788/api/routes)"
if [[ "$routes" == *'"routes": []'* ]]; then
    id="$(curl -fsS -X POST http://localhost:8788/api/routes -H 'content-type: application/json' \
        -d '{"name": "rpi3", "backend": "mpv"}' | python3 -c 'import json,sys; print(json.load(sys.stdin)["id"])')"
    curl -fsS -X PATCH "http://localhost:8788/api/routes/$id" -H 'content-type: application/json' \
        -d '{"enabled": true}' >/dev/null
    echo "  created speaker rpi3"
else
    echo "  speakers already configured"
fi

step "tailscale"
if ! command -v tailscale >/dev/null; then
    curl -fsSL https://tailscale.com/install.sh | sh
fi
sudo systemctl enable --now tailscaled
tailscale status >/dev/null 2>&1 || echo "  not logged in: run 'sudo tailscale up --ssh --advertise-tags=tag:server --hostname=rpi3' once"

step "pull-timer"
sed "s|@REPO_ROOT@|$REPO_ROOT|g; s|@USER@|$USER|g" "$REPO_ROOT/config/rpi3-config-pull.service" \
    > "${TMPDIR:-/tmp}/rpi3-config-pull.service"
install_config "${TMPDIR:-/tmp}/rpi3-config-pull.service" /etc/systemd/system/rpi3-config-pull.service
install_config "$REPO_ROOT/config/rpi3-config-pull.timer" /etc/systemd/system/rpi3-config-pull.timer
sudo systemctl enable --now rpi3-config-pull.timer

step "done"
systemctl is-active shairport-sync cast-audio tailscaled rpi3-config-pull.timer
systemctl --user is-active pipewire wireplumber soloist soloist-update.timer
