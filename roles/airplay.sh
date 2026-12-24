# Classic AirPlay from any iPhone/Mac app (shairport-sync). Sourced by bootstrap.sh.

sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq shairport-sync
install_config "$REPO_ROOT/config/shairport-sync.conf" /etc/shairport-sync.conf shairport-sync
sudo systemctl enable --now shairport-sync
