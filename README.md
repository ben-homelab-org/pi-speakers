# pi-speakers

Idempotent provisioning for headless Raspberry Pis that play to their 3.5 mm
jack as network speakers. Each Pi runs the roles listed in
`hosts/<hostname>.env`:

| Pi | Where | Roles |
|---|---|---|
| `rpi3` | home, Pi 3B+ | base, soloist, airplay, cast |
| `BerryPi` | in-laws', Pi 4 | base, soloist |

| Role | What | Who can play |
|---|---|---|
| `base` | Wi-Fi power save off, jack as ALSA default at `HEADPHONE_LEVEL`, Tailscale, pull-timer | — |
| `soloist` | [Spotify Soloist](https://github.com/spotify/soloist), Spotify's official headless client, on PipeWire. The Spotify Connect device is named after the hostname | Spotify app users on the Wi-Fi |
| `airplay` | [shairport-sync](https://github.com/mikebrady/shairport-sync), classic AirPlay | Any iPhone/Mac app |
| `cast` | [cast-audio-receiver-lab](https://github.com/St4NNi/cast-audio-receiver-lab), podman Quadlet (`config/cast-audio.container`) | SoundCloud and other Cast apps, Android and iPhone |

Not librespot/Raspotify: Spotify no longer serves audio keys to librespot for
accounts that haven't used such a device within the past year
([librespot#1649](https://github.com/librespot-org/librespot/issues/1649)).

All players share the jack: the Pi's headphone device has 8 hardware substreams
that the firmware mixes (`config/asound.conf`).

## 1. Flash (headless)

Raspberry Pi OS Lite (64-bit), Trixie or newer (Soloist needs glibc 2.38+).

1. Write the image to the card.
2. On the card's boot partition, replace `user-data` with `cloud-init/user-data`
   (set `hostname` to the Pi's name).
3. Copy `cloud-init/network-config.example` there as `network-config`, with the
   Wi-Fi name and password filled in.

First boot takes about 2 minutes, then `ssh ben@<hostname>.local`.

## 2. Provision

Add `hosts/<hostname>.env` for a new Pi, then on the Pi:

```bash
git clone https://github.com/ben-homelab-org/pi-speakers.git ~/repos/pi-speakers
~/repos/pi-speakers/bootstrap.sh
sudo tailscale up --ssh --advertise-tags=tag:server --hostname=<hostname>   # once, opens a login link
```

The tag is what lets other homelab machines reach the Pi: the tailnet ACL
(`homelab-common/tailscale/policy.hujson`) only grants traffic between tagged hosts.

`pi-speakers-pull.timer` (installed by `base`) fast-forwards `main` every 5
minutes and re-runs `bootstrap.sh` when `main` moved. To change a Pi, merge to
`main`, not edit it in place.

Soloist needs the account's API key once per Pi: copy it from
<https://developer.spotify.com/dashboard/soloist> (one key per Spotify account;
rotating it means setting it again on every Pi), run
`~/.local/bin/soloist setup-api-key` on the Pi with Soloist stopped
(`systemctl --user stop soloist`), paste it, and re-run `bootstrap.sh`.
Spotify's builds expire after 90 days; `soloist-update.timer` (user unit)
installs the latest one daily. PipeWire uses a software mixer and starts new
speakers at full volume (`config/wireplumber.conf`), so listeners set the level
in the Spotify app and the jack stays at `HEADPHONE_LEVEL`.

Cast speakers are managed on the receiver's web UI at `http://<hostname>.local:8788`
(no login; LAN only). The `cast` role creates the jack speaker on a fresh install.

Headphone level: `HEADPHONE_LEVEL` in `hosts/<hostname>.env` (`0dB` is unity
gain; the scale tops out at +4dB, which can clip loud masters).
