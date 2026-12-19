# rpi3-config

Idempotent provisioning for **rpi3**, a headless Raspberry Pi 3 Model B+ on
the home Wi-Fi that acts as a network speaker on its 3.5 mm jack:

| Protocol | Service | Who can play |
|---|---|---|
| Spotify Connect | [Raspotify](https://github.com/dtcooper/raspotify) (librespot) | Anyone with Spotify Premium on the Wi-Fi |
| AirPlay (classic) | [shairport-sync](https://github.com/mikebrady/shairport-sync), Debian package | Any iPhone/Mac app |
| Google Cast | not yet: [cast-audio-receiver-lab](https://github.com/St4NNi/cast-audio-receiver-lab) under evaluation | — |

All players share the jack: the Pi's headphone device has 8 hardware substreams that the firmware mixes (`config/asound.conf`).

## 1. Flash (headless)

1. Write Raspberry Pi OS Lite (64-bit) to the card.
2. On the card's boot partition, replace `user-data` with `cloud-init/user-data`.
3. Copy `cloud-init/network-config.example` there as `network-config`, with the
   Wi-Fi name and password filled in.

First boot takes about 2 minutes, then `ssh ben@rpi3.local`.

## 2. Provision

```bash
ssh-keygen -t ed25519 -N '' -f ~/.ssh/id_ed25519   # add the .pub as a read-only deploy key
git clone git@github.com:ben-homelab-org/rpi3-config.git ~/repos/rpi3-config
~/repos/rpi3-config/bootstrap.sh
sudo tailscale up    # once, opens a login link
```

`bootstrap.sh` also installs `rpi3-config-pull.timer`. Every 5 minutes it
fast-forwards `main` and re-runs `bootstrap.sh` when `main` moved. To change the Pi,
merge to `main`, not edit it in place.

Headphone level: `HEADPHONE_LEVEL` in `bootstrap.sh` (default `0dB`, unity gain; the scale tops out at +4dB, which can clip loud masters).
