# Offline Hub

A Raspberry Pi that runs its own Wi-Fi network serving offline Wikipedia, travel and repair guides, and maps.

## Install (Raspberry Pi OS Bookworm, Ethernet plugged in)

    sudo apt install -y git
    git clone https://github.com/YOURNAME/offline-hub.git
    cd offline-hub
    nano config.env        # Wi-Fi name and password
    sudo ./setup.sh

The setup wizard asks:
1. **Where to store content:** a USB drive (it finds your drives and lets you pick; it is erased after you
   type its device name to confirm) or the SD card.
2. **What to download:** a checklist with sizes. Only ticked items are downloaded.

Then it installs and configures everything and turns on the hotspot last.
`sudo ./setup.sh --yes` skips the wizard (default content, storage as set in `config.env`).

## Day to day

- Add content: add a line to `manifest.psv`, then `sudo ./install.sh` (menu) or `sudo ./install.sh <id>`.
  Interrupted downloads resume and finished items are skipped.
- Edit your emergency info: `info.html` in your content folder (`OFFLINE_ROOT` in `config.env`, `/mnt/offline/hub` on a USB drive).
- Put PDFs in `content/docs/` and rerun `sudo ./setup.sh --skip-content --skip-hotspot`.

## Layout

| Path | Purpose |
|---|---|
| `config.env` | Wi-Fi settings, map area (storage path is set by the wizard) |
| `manifest.psv` | every downloadable item |
| `setup.sh` | runs everything |
| `install.sh` | content downloader/menu |
| `scripts/` | wizard, USB drive, packages, web assets, services, hotspot, map extract |
| `nginx/`, `www/` | web server config and pages |

## Notes

- Phones may say "no internet" or show a "sign in to network" notice; tapping it opens the hub.
- Only plain `http://` pages are redirected; HTTPS sites cannot be intercepted.
- Routing and address search are not provided; use Organic Maps/OsmAnd files on phones for that.
