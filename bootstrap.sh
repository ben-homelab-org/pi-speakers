#!/usr/bin/env bash
# Provision this Pi as a network speaker: run the roles listed in
# hosts/<hostname>.env. Safe to re-run: every step checks state first, and
# services restart only when their config file changed.
# Runs as the login user with passwordless sudo.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HOST_ENV="$REPO_ROOT/hosts/$(hostname -s).env"
[[ -f "$HOST_ENV" ]] || { echo "no $HOST_ENV: add one for this Pi" >&2; exit 1; }

# shellcheck source=lib.sh
source "$REPO_ROOT/lib.sh"
# shellcheck source=/dev/null
source "$HOST_ENV"
export XDG_RUNTIME_DIR="/run/user/$UID"

for role in $ROLES; do
    step "$role"
    # shellcheck source=/dev/null
    source "$REPO_ROOT/roles/$role.sh"
done
