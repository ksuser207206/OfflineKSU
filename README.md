# Offline Hub

Turn a Raspberry Pi into a Wi-Fi hub that works with no internet or cell service. Anyone who connects
with a phone gets offline Wikipedia, medical reference, travel and repair guides, and a street-level map
of the US, Canada and Mexico.

## What you need

- Raspberry Pi 3 (or newer) and a power supply (5V, 2.5A). A USB power bank works for camping.
- microSD card, 16GB or larger (holds the operating system)
- USB drive, 128GB or larger (holds the content; an SSD is faster and lasts longer than a flash drive)
- A laptop and an Ethernet cable
- A router with internet, for the Pi to download content during setup

Plan on 3 to 8 hours for the downloads. Everything after that works with no internet.

## Part 1: Prepare the SD card (on your laptop)

1. Install Raspberry Pi Imager from raspberrypi.com/software.
2. Choose device **Raspberry Pi 3**, OS **Raspberry Pi OS Lite (64-bit)**, and your SD card.
3. Click **Edit Settings** and set:
   - Hostname: `offlinehub`
   - A username and password (you will use these to log in)
   - Enable SSH, with password login
   - Your timezone and keyboard layout
   - Leave Wi-Fi blank. The Pi will make its own network later.
4. Write the card, put it in the Pi, and plug the **USB drive** into the Pi.
5. Connect the Pi to your router with the Ethernet cable, then plug in the power.

Wait about two minutes for the first boot.

## Part 2: Log in to the Pi

On your laptop (Windows Terminal, Mac Terminal, or Linux shell):

```
ssh YOURUSERNAME@offlinehub.local
```

If `offlinehub.local` is not found, look up the Pi's address in your router's device list and use
`ssh YOURUSERNAME@192.168.x.x` instead.

## Part 3: Get the code onto the Pi

**Option A: from GitHub (the Pi needs internet, which it has through the router)**

```
sudo apt update && sudo apt install -y git tmux
git clone https://github.com/YOURNAME/offline-hub.git
cd offline-hub
```

**Option B: copy the folder from your laptop**

```
scp -r offline-hub YOURUSERNAME@offlinehub.local:~/
```

Then on the Pi run `sudo apt update && sudo apt install -y tmux` and `cd offline-hub`.
If the files came from a zip made on Windows, run the setup with `sudo bash setup.sh` instead of `sudo ./setup.sh`.

## Part 4: Choose your Wi-Fi name

Edit the settings file:

```
nano config.env
```

| Setting | Meaning |
|---|---|
| `SSID` | Wi-Fi network name people will see (default `OfflineHub`) |
| `WIFI_PASSWORD` | Leave empty for an open network. If set, it must be 8+ characters. |
| `WIFI_COUNTRY` | Two-letter country code (default `US`) |
| `MAP_BBOX` | Map area as west,south,east,north (default US, Canada and Mexico) |

Save with Ctrl+O, Enter, then exit with Ctrl+X. Leave `OFFLINE_ROOT` alone; the setup fills it in.

## Part 5: Run the setup

The downloads take hours, so run setup inside `tmux`. If your SSH connection drops, setup keeps going.

```
tmux
sudo ./setup.sh
```

To check on it later, log back in and run `tmux attach`.

The wizard asks four things:

1. **Where to store content: USB drive or SD card.** Choose USB for anything large.
2. **Which USB drive.** It lists each drive it finds with its size and model. Pick yours. If nothing is
   listed, check the connection and choose USB again.
3. **What to download.** Use the arrow keys and Space to tick items, Enter to confirm. Only ticked items
   are downloaded. It shows how much space is available and will not let you pick more than fits.
4. **Confirmation.** A summary of your choices. After you confirm, you must type the drive's device name
   (for example `/dev/sda`) before it is erased. Everything on that drive is lost.

Then it installs software, downloads your content, and sets up the web server. The last question is
whether to turn on the hotspot.

**About the hotspot:** it takes over the Pi's Wi-Fi. Your Ethernet connection keeps working, so you can
still log in with `ssh` over the cable afterwards. Say yes when the downloads are finished.

Setup can be rerun safely. Finished downloads are skipped and interrupted ones resume. The one exception
is the map, which starts over if it was interrupted.

## Part 6: Use the hub

1. On a phone, join the Wi-Fi network `OfflineHub`.
2. If your phone says "no internet" or shows a "sign in to network" notice, tap the notice or choose to
   stay connected. This network is local only.
3. If no page opens, go to `http://192.168.4.1/` in the browser.

The home page links to Wikipedia and reference, the map, documents, apps, and your local info page.

## Day to day

**Add more content.** Add a line to `manifest.psv` (the comments at the top explain the format), then run:

```
sudo ./install.sh
```

A checklist appears. Or install one item directly with `sudo ./install.sh ifixit`.

**Edit the emergency info page.** Contacts, meeting points, shutoffs and medical notes:

```
sudo nano /mnt/offline/hub/www/info.html
```

**Add PDFs.** Put them in `content/docs/`, then run `sudo ./setup.sh --skip-content --skip-hotspot`.

**Setup options**

| Option | What it does |
|---|---|
| `--yes` | Skip the wizard. Download the default items, using the storage path in `config.env`. |
| `--skip-content` | Do not download anything now |
| `--skip-hotspot` | Do not touch Wi-Fi |

## Troubleshooting

| Problem | What to try |
|---|---|
| A download fails (404) | The file was renamed. Find the current name at download.kiwix.org/zim/, fix that line in `manifest.psv`, and rerun `sudo ./install.sh`. |
| USB drive not listed | Run `lsblk` to see whether the Pi sees it. Try another USB port or cable. Some bus-powered SSDs need a powered hub. |
| Wikipedia page is empty or missing | Run `sudo systemctl restart kiwix-serve`, and check `sudo systemctl status kiwix-serve`. |
| Map page says no map installed | Run `sudo ./install.sh map-z14` and wait for it to finish. |
| Map shows no labels or icons | Run `sudo FORCE=1 bash scripts/20-webassets.sh`. |
| Phone cannot see the Wi-Fi network | Check with `sudo nmcli con show hub`, then `sudo nmcli con up hub`. Make sure `WIFI_COUNTRY` is correct. |
| Phone keeps dropping the network | Tell it to stay connected when it warns about no internet. |
| Lost SSH after enabling hotspot | Log in over Ethernet instead. |
| Content missing after reboot | Run `df -h /mnt/offline`. If the drive is not mounted, replug it and run `sudo mount -a`. |

Useful checks:

```
sudo systemctl status nginx kiwix-serve
sudo journalctl -u kiwix-serve -n 50
df -h /mnt/offline
```

## Limits

- Range is tens of meters. It is a local hub, not a wide-area network.
- The Pi 3's Wi-Fi handles roughly 10 to 20 phones at once.
- The browser map has no GPS dot, address search or turn-by-turn directions. Phones need an app such as
  Organic Maps or OsmAnd with downloaded maps for that.
- Only plain `http://` pages are redirected. HTTPS sites cannot be intercepted.
- This project was written without access to a Pi for testing. Expect to fix a download link or two.

## What is in this repo

| Path | Purpose |
|---|---|
| `config.env` | Wi-Fi settings and map area |
| `manifest.psv` | Every downloadable item (this feeds the menu) |
| `setup.sh` | Runs the whole setup |
| `install.sh` | Content downloader and menu |
| `scripts/` | Wizard, USB drive, packages, map viewer, services, hotspot, map extract |
| `nginx/`, `www/` | Web server config and pages |
| `content/docs/` | Your own PDFs |
