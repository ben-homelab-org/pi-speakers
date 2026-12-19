# rpi3-config

Idempotent provisioning for **rpi3**, a headless Raspberry Pi 3 Model B+ on
the home Wi-Fi that acts as a network speaker on its 3.5 mm jack:

| Protocol | Service | Who can play |
|---|---|---|
| Spotify Connect | [Raspotify](https://github.com/dtcooper/raspotify) (librespot) | Anyone with Spotify Premium on the Wi-Fi |
| AirPlay (classic) | [shairport-sync](https://github.com/mikebrady/shairport-sync), Debian package | Any iPhone/Mac app |
| Google Cast | [cast-audio-receiver-lab](https://github.com/St4NNi/cast-audio-receiver-lab), podman Quadlet (`config/cast-audio.container`) | SoundCloud and other Cast apps, Android and iPhone |

All players share the jack: the Pi's headphone device has 8 hardware substreams that the firmware mixes (`config/asound.conf`).

## 1. Flash (headless)

1. Write Raspberry Pi OS Lite (64-bit) to the card.
2. On the card's boot partition, replace `user-data` with `cloud-init/user-data`.
3. Copy `cloud-init/network-config.example` there as `network-config`, with the
   Wi-Fi name and password filled in.

First boot takes about 2 minutes, then `ssh ben@rpi3.local`.

## 2. Provision

The org disables deploy keys, so the Pi pulls with jasperlake's GitHub key
(`~/.ssh/id_rsa` there), the same key jasperlake-config pulls with. From jasperlake:

```bash
scp ~/.ssh/id_rsa ben@rpi3.local:.ssh/github_id_rsa
ssh ben@rpi3.local 'printf "Host github.com\n    IdentityFile ~/.ssh/github_id_rsa\n    IdentitiesOnly yes\n" >> ~/.ssh/config'
```

Then on the Pi (check the host key against GitHub's published fingerprints on first connect):

```bash
git clone git@github.com:ben-homelab-org/rpi3-config.git ~/repos/rpi3-config
~/repos/rpi3-config/bootstrap.sh
sudo tailscale up --ssh --advertise-tags=tag:server --hostname=rpi3   # once, opens a login link
```

The tag is what lets other homelab machines reach rpi3: the tailnet ACL
(`homelab-common/tailscale/policy.hujson`) only grants traffic between tagged hosts.

`bootstrap.sh` also installs `rpi3-config-pull.timer`. Every 5 minutes it
fast-forwards `main` and re-runs `bootstrap.sh` when `main` moved. To change the Pi,
merge to `main`, not edit it in place.

Cast speakers are managed on the receiver's web UI at `http://rpi3.local:8788`
(no login; LAN only). `bootstrap.sh` creates the `rpi3` jack speaker on a fresh install.

Headphone level: `HEADPHONE_LEVEL` in `bootstrap.sh` (default `0dB`, unity gain; the scale tops out at +4dB, which can clip loud masters).
