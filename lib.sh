# Helpers sourced by bootstrap.sh and the roles.

step() { printf '\n==> %s\n' "$*"; }

# Install $1 to $2; restart the running units in $@ only if the file changed.
# Units this Pi doesn't have (its roles don't install them) are skipped.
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
        systemctl cat "$unit" >/dev/null 2>&1 || continue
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
