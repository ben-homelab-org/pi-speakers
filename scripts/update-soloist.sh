#!/usr/bin/env bash
# Install the latest Spotify Soloist build to ~/.local/bin and restart the
# service if it changed. Spotify publishes the build at a fixed URL and does
# not allow redistributing it, so each Pi fetches its own copy.
set -euo pipefail

URL=https://soloist-builds.spotifycdn.com/soloist_release_arm64.tar.gz
ARCHIVE="$HOME/.cache/soloist-dist/soloist.tar.gz"
BIN="$HOME/.local/bin/soloist"

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$(dirname "$ARCHIVE")"

# Download only when the published archive is newer than ours.
newer_than=()
[[ -f "$ARCHIVE" ]] && newer_than=(--time-cond "$ARCHIVE")
curl -fsSL --remote-time "${newer_than[@]}" -o "$tmp/download.tar.gz" "$URL"
[[ -s "$tmp/download.tar.gz" ]] && mv "$tmp/download.tar.gz" "$ARCHIVE"

tar -xzf "$ARCHIVE" -C "$tmp" soloist
if cmp -s "$tmp/soloist" "$BIN"; then
    echo "  unchanged $("$BIN" --version)"
    exit 0
fi
install -D -m 755 "$tmp/soloist" "$BIN"
echo "  installed $("$BIN" --version)"
if systemctl --user -q is-enabled soloist.service; then
    systemctl --user restart soloist.service
    echo "  restarted soloist"
fi
