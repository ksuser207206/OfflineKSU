# Offline Hub

A Raspberry Pi 3 that runs its own Wi-Fi network serving offline Wikipedia, maps and documents.

## Install (Raspberry Pi OS Bookworm, Ethernet plugged in)

    sudo apt install -y git
    git clone https://github.com/YOURNAME/offline-hub.git
    cd offline-hub
    nano config.env        # SSID, password, drive location
    sudo ./setup.sh        # interactive: pick content from a checklist
    # or: sudo ./setup.sh --yes   (defaults, no prompts)

`setup.sh` does everything: packages, pmtiles CLI, web-map assets, nginx, kiwix-serve service,
content download, and the hotspot (last, since it takes over Wi-Fi).

## Day to day

- Add or change downloads: edit `manifest.psv`, then `sudo ./install.sh`. It resumes interrupted downloads and skips finished ones.
- Edit your emergency info: `/srv/offline/www/info.html` on the Pi.
- Put PDFs in `content/docs/` and rerun `sudo ./setup.sh --skip-content --skip-hotspot`.
- Use a USB SSD: mount it, set `OFFLINE_ROOT` in `config.env` before first setup.

## Layout

| Path | Purpose |
|---|---|
| `config.env` | all settings |
| `manifest.psv` | list of downloadable content |
| `setup.sh` | runs everything |
| `install.sh` | content downloader/menu |
| `scripts/` | package, web asset, service, hotspot, map-extract steps |
| `nginx/`, `www/` | web server config and pages |

## Notes

- Phones may say "no internet" or show a "sign in to network" notice; tapping it opens the hub.
- Only plain `http://` pages are redirected; HTTPS sites cannot be intercepted.
- Routing and address search are not provided; use Organic Maps/OsmAnd files on phones for that.
