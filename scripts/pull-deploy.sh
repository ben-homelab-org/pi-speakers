#!/usr/bin/env bash
# Run by rpi3-config-pull.timer: fast-forward main and re-run bootstrap.sh when
# HEAD moved. HEAD is recorded only after a successful run, so a failed deploy
# is retried on the next tick.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
STAMP="$HOME/.local/state/rpi3-config/deployed.sha"
mkdir -p "$(dirname "$STAMP")"

exec 9>"${XDG_RUNTIME_DIR:-/tmp}/rpi3-config-deploy.lock"
flock -n 9 || { echo "deploy already running; skipping"; exit 0; }

git -C "$REPO_ROOT" pull --ff-only origin main

head_sha="$(git -C "$REPO_ROOT" rev-parse HEAD)"
if [[ "$(cat "$STAMP" 2>/dev/null)" == "$head_sha" ]]; then
    echo "main unchanged (${head_sha:0:12})"
    exit 0
fi

bash "$REPO_ROOT/bootstrap.sh"
echo "$head_sha" > "$STAMP"
echo "deployed ${head_sha:0:12}"
