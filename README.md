# rpi4-config

Idempotent provisioning for **rpi4**, a headless Raspberry Pi 4 on the home
LAN that acts as a network speaker:

| Protocol | Service | Who can play |
|---|---|---|
| Spotify Connect | [Raspotify](https://github.com/dtcooper/raspotify) (librespot) — same setup as `berrypi` | Anyone with Spotify Premium on the Wi-Fi |
| AirPlay 2 | [shairport-sync](https://github.com/mikebrady/shairport-sync) | Any iOS/macOS app, SoundCloud included |
| Google Cast | [cast-audio-receiver-lab](https://github.com/St4NNi/cast-audio-receiver-lab) (unofficial, under evaluation) | Android apps, if their receiver is supported |

Output: 3.5 mm jack, shared through an ALSA `dmix` device so the players don't block each other.

Status: hardware arrives 2026-12-19; nothing provisioned yet.

## Step 1 — Flash (headless)

Raspberry Pi Imager 2.x → **Raspberry Pi OS Lite (64-bit)** → OS customisation:

- Hostname `rpi4`, user `ben`, SSH public key only (no password login)
- Wi-Fi SSID + password from 1Password, country `DE`
- Timezone `Europe/Berlin`

Imager writes these as cloud-init files (`user-data`, `network-config`) on
the boot partition; no keyboard or screen is needed. First boot takes a few
minutes, then `ssh ben@rpi4.local`.

## Step 2 — Provision

To be written once the Pi is on the network: `bootstrap.sh` (apt, Raspotify,
shairport-sync, shared ALSA output, Tailscale), safe to re-run.
