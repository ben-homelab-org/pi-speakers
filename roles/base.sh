# Every speaker Pi: packages, Wi-Fi, jack output and level, Tailscale, and the
# pull-timer that keeps it on main. Sourced by bootstrap.sh.

sudo apt-get update -qq
sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq alsa-utils curl git

install_config "$REPO_ROOT/config/wifi-powersave-off.conf" \
    /etc/NetworkManager/conf.d/wifi-powersave-off.conf NetworkManager

install_config "$REPO_ROOT/config/asound.conf" /etc/asound.conf shairport-sync cast-audio
sudo amixer -q -c Headphones sset PCM "$HEADPHONE_LEVEL" unmute
sudo alsactl store

if ! command -v tailscale >/dev/null; then
    curl -fsSL https://tailscale.com/install.sh | sh
fi
sudo systemctl enable --now tailscaled
tailscale status >/dev/null 2>&1 || echo "  not logged in: run 'sudo tailscale up --ssh --advertise-tags=tag:server --hostname=$(hostname -s | tr '[:upper:]' '[:lower:]')' once"

# The repo is public: pull anonymously, no GitHub key on the Pi.
git -C "$REPO_ROOT" remote set-url origin https://github.com/ben-homelab-org/pi-speakers.git
sed "s|@REPO_ROOT@|$REPO_ROOT|g; s|@USER@|$USER|g" "$REPO_ROOT/config/pi-speakers-pull.service" \
    > "${TMPDIR:-/tmp}/pi-speakers-pull.service"
install_config "${TMPDIR:-/tmp}/pi-speakers-pull.service" /etc/systemd/system/pi-speakers-pull.service
install_config "$REPO_ROOT/config/pi-speakers-pull.timer" /etc/systemd/system/pi-speakers-pull.timer
sudo systemctl enable --now pi-speakers-pull.timer
