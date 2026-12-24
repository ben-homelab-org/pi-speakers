# Spotify Connect via Spotify Soloist, named after the hostname, on a lingering
# PipeWire user session. Needs Raspberry Pi OS Trixie (glibc 2.38+). Sourced by
# bootstrap.sh.

# Without recommends, so pipewire-alsa does not take over the ALSA default
# device that other players (shairport-sync, the Cast receiver) open directly.
sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq --no-install-recommends \
    pipewire pipewire-pulse wireplumber

# A lingering user manager runs PipeWire and Soloist without a login session.
sudo loginctl enable-linger "$USER"
sudo systemctl start "user@$UID.service"
install_user_config "$REPO_ROOT/config/wireplumber.conf" \
    "$HOME/.config/wireplumber/wireplumber.conf.d/50-pi-speakers.conf" wireplumber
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
    echo "  no API key: get it at https://developer.spotify.com/dashboard/soloist,"
    echo "  run '~/.local/bin/soloist setup-api-key' and paste it, then re-run bootstrap.sh"
fi
