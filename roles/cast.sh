# Google Cast receiver (SoundCloud and other Cast apps) in podman, managed by
# Quadlet as cast-audio.service. Sourced by bootstrap.sh.

sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq podman
sudo install -d /var/lib/cast-audio
install_config "$REPO_ROOT/config/cast-audio.container" \
    /etc/containers/systemd/cast-audio.container cast-audio
sudo systemctl start cast-audio
# Speakers live in /var/lib/cast-audio; create the jack speaker on a fresh install.
routes="$(curl -fsS --retry 60 --retry-delay 5 --retry-all-errors http://localhost:8788/api/routes)"
if [[ "$routes" == *'"routes": []'* ]]; then
    id="$(curl -fsS -X POST http://localhost:8788/api/routes -H 'content-type: application/json' \
        -d "{\"name\": \"$(hostname -s)\", \"backend\": \"mpv\"}" | python3 -c 'import json,sys; print(json.load(sys.stdin)["id"])')"
    curl -fsS -X PATCH "http://localhost:8788/api/routes/$id" -H 'content-type: application/json' \
        -d '{"enabled": true}' >/dev/null
    echo "  created speaker $(hostname -s)"
else
    echo "  speakers already configured"
fi
