# Offline Hub

Turn a Raspberry Pi into a Wi-Fi hub that works with no internet or cell service. Anyone who connects
with a phone gets offline Wikipedia, medical reference, travel and repair guides, and a street-level map
of the US, Canada and Mexico.

## What you need

- Raspberry Pi 3 (or newer) with a 5V 2.5A power supply
- microSD card, 16GB or larger (holds the operating system)
- USB drive, 128GB or larger (holds the content)
- A laptop
- Internet for the install only (home Wi-Fi, a phone hotspot, or Ethernet to a router)

The downloads are about 90GB and take several hours. Everything after that works with no internet.
If you use a phone hotspot, all 90GB counts against its data plan. You can untick items in the setup menu.

## Install

Follow these steps in order. Commands in `code blocks` are typed exactly as shown.

### Step 1: Flash the SD card (on your laptop)

1. Install **Raspberry Pi Imager** from raspberrypi.com/software.
2. Choose device **Raspberry Pi 3**, OS **Raspberry Pi OS Lite (64-bit)**, and your SD card.
3. Click **Edit Settings** and fill in:
   - Hostname: any name you like (this guide uses `OfflineKSU`)
   - Username and password (you will use these to log in)
   - Wi-Fi: the name and password of the network the Pi will download through (your home Wi-Fi or
     phone hotspot). Skip this if you are using Ethernet to a router.
   - Wi-Fi country: United States
   - Enable SSH, with password login
   - Your timezone
4. Write the card, wait for it to finish verifying, then put it in the Pi.
5. Plug the **USB drive** into the Pi, then plug in the power. Wait about 3 minutes.

**Phone hotspot:** on an iPhone, go to Settings, Personal Hotspot and turn on **Maximize Compatibility**
(the Pi 3 only works on 2.4 GHz). Keep the Personal Hotspot screen open during the install or the
phone may switch it off.

### Step 2: Log in to the Pi (from your laptop)

Connect your laptop to the same network as the Pi, then find the Pi's address. On Windows with an iPhone
hotspot, run this in Command Prompt:

```
for /L %i in (2,1,14) do @ping -n 1 -w 300 172.20.10.%i | find "TTL="
```

It prints the addresses that answer. Your laptop is the one with `TTL=128`. The Pi is the one with
`TTL=64`. On a home network, look in your router's device list instead.

Then log in (replace the address and username with yours):

```
ssh offlineuser@172.20.10.8
```

Type `yes` when asked, then your password. The password does not show as you type. When the prompt
changes to `yourname@hostname:~ $`, you are in. (`ssh yourname@hostname.local` often fails on Windows,
so use the address.)

### Step 3: Download the project

```
sudo apt update && sudo apt install -y git tmux
git clone https://github.com/ksuser207206/OfflineKSU.git
cd OfflineKSU
ls
```

`ls` should show:

```
config.env  content  install.sh  manifest.psv  nginx  README.md  scripts  setup.sh  www
```

The folder is named after the repo, `OfflineKSU`. If `cd` says "No such file or directory", run `ls`
and use the name it shows.

### Step 4: Choose the hub's Wi-Fi name

```
nano config.env
```

| Setting | Meaning |
|---|---|
| `SSID` | The Wi-Fi name people will see (default `OfflineHub`) |
| `WIFI_PASSWORD` | Leave empty for an open network. If set, it must be 8+ characters. |
| `WIFI_COUNTRY` | Two-letter country code (default `US`) |

Save with Ctrl+O, then Enter, then exit with Ctrl+X. Do not change `OFFLINE_ROOT`; setup fills it in.

### Step 5: Run the setup

The downloads take hours, so run setup inside `tmux`. If your connection drops, it keeps running.

```
cd ~/OfflineKSU
tmux
cd ~/OfflineKSU
sudo bash setup.sh
```

`tmux` opens a new screen with a green bar at the bottom and a blank prompt. It may start in your home
folder, so `cd ~/OfflineKSU` again inside it. Your prompt should end in `~/OfflineKSU $` before you run
setup. If it says `bash: setup.sh: No such file or directory`, you are in the wrong folder.

To leave tmux running in the background, press Ctrl+B, then D. To come back, run `tmux attach`.

Always use `sudo bash setup.sh`. Do not use `sudo ./setup.sh`, which fails with "command not found"
when the file is not marked executable.

The setup asks you four things:

1. **Where to store content:** choose **USB drive**.
2. **Which USB drive:** pick yours from the list. If the list is empty, check the drive is plugged in.
3. **What to download:** use the arrow keys and Space to tick items, then Enter. Only ticked items are
   downloaded.
4. **Confirm:** it shows a summary. After you say yes, you must type the drive name (for example
   `/dev/sda`) before it is erased. Everything on that drive is lost.

Then it installs and downloads by itself. To check on it after your connection drops, log back in and run
`tmux attach`.

When it finishes it asks **Enable the hotspot now?** Answer `y`. This turns off the Pi's connection to the
outside network and starts the hub. Your SSH session ends at this point, which is normal.

**How long it takes** (rough estimates, not measured on every setup):

| Stage | Time |
|---|---|
| Preparing the menu (screen may be blank) | up to 1 minute |
| Formatting the USB drive | 1 to 5 minutes; up to about 10 on a slow drive |
| Installing system packages | 3 to 10 minutes |
| Building the map viewer | 5 to 15 minutes (lots of text scrolls by) |
| Downloading content | hours; see below |
| Starting the hotspot | under 1 minute |

While formatting, the last line (`Writing superblocks and filesystem accounting information`) can sit for
a few minutes on a flash drive, because the Pi 3's USB 2.0 ports are slow. This is normal. Do not unplug
the drive or the power. If the drive's light is blinking, it is working.

Download time depends on your internet speed. As a rule, hours = gigabytes ÷ megabits per second × 2.2.
The default selection is about 90GB:

| Connection speed | About |
|---|---|
| 10 Mbps | 20 hours |
| 20 Mbps | 10 hours |
| 40 Mbps | 5 hours |

The Pi 3's Wi-Fi rarely goes above about 40 Mbps, and a phone hotspot is often slower. The map can take
longer than its size suggests. Unticking Wikipedia (50GB) saves the most time.

Setup is safe to rerun. Finished downloads are skipped and interrupted ones resume, except the map,
which starts over.

### Step 6: Use the hub

1. **Turn off any phone hotspot the Pi was using.** A phone cannot run a hotspot and join another
   Wi-Fi network at the same time, and the Pi no longer needs it.
2. **Join the hub's Wi-Fi** on a phone or laptop. The name is `SSID` in `config.env` (default `OfflineHub`).
   It is an open network unless you set `WIFI_PASSWORD`. Give the Pi a minute or two after setup for the
   network to appear.
3. **If the phone says "no internet" or shows a "sign in to network" notice**, tap the notice or choose to
   stay connected. This network is local only.
4. **Open a page.** Type the address into the browser, including the `http://` part. Some phones try
   `https://` or run a web search if you leave it out.

| Page | Address | What you will see |
|---|---|---|
| Home | `http://192.168.4.1/` | Menu with a card for each page below |
| Wikipedia and reference | `http://192.168.4.1/kiwix/` | Library of everything you downloaded (WikiMed, Wikipedia, Wikivoyage, iFixit). Tap a book to open it. |
| Map | `http://192.168.4.1/map.html` | Street-level map. Shows "No map installed" until you download the map. |
| Documents | `http://192.168.4.1/docs/` | List of PDFs from `content/docs/`. Empty until you add some. |
| Apps | `http://192.168.4.1/apps/` | List of app files (APKs) to install. Empty until you add some. |
| Local info | `http://192.168.4.1/info.html` | Your emergency contacts and notes. See "Day to day" to edit it. |

`192.168.4.1` is the hub's address (`HUB_IP` in `config.env`). Typing any other web address while on the
hub's Wi-Fi sends you to the home page. Only items you downloaded appear in the Kiwix library.

To log in to the Pi afterwards, join the hub's Wi-Fi on your laptop and run
`ssh offlineuser@192.168.4.1`.

**Test the Kiwix library before turning on the hotspot.** From your laptop, run this and leave it open:

```
ssh -L 8080:127.0.0.1:8080 offlineuser@172.20.10.8
```

Then open `http://localhost:8080/kiwix/` in the laptop's browser. Use your Pi's real address in place of
`172.20.10.8`.

## Day to day

**Add more content.** Add a line to `manifest.psv` (the comments at the top explain the format), then run
`sudo bash install.sh`. A checklist appears. Or install one item with `sudo bash install.sh ifixit`.

**Edit the emergency info page** (contacts, meeting points, shutoffs, medical notes):

```
sudo nano /mnt/offline/hub/www/info.html
```

**Add PDFs.** Put them in `content/docs/`, then run `sudo bash setup.sh --skip-content --skip-hotspot`.

**Go back online for updates.** With a keyboard and monitor on the Pi (or Ethernet), run
`sudo bash scripts/join-wifi.sh`, and `sudo bash scripts/network-mode.sh offline` when done.

**Setup options**

| Option | What it does |
|---|---|
| `--yes` | Skip the wizard. Download the default items, using the storage path in `config.env`. |
| `--skip-content` | Do not download anything now |
| `--skip-hotspot` | Do not touch Wi-Fi |

## Troubleshooting

| Problem | What to try |
|---|---|
| Stuck on `Writing superblocks...` while formatting | Wait up to 10 minutes. If the drive light is off and nothing changes, press Ctrl+C and run `sudo bash setup.sh` again. |
| `sudo: ./setup.sh: command not found` | Use `sudo bash setup.sh` instead. |
| Errors mentioning `\r` | Windows line endings got in. Run `sed -i 's/\r$//' *.sh scripts/*.sh` and try again. |
| `git clone` asks for a username | The repo is private or the URL is wrong. Make the repo public on GitHub. |
| Cannot find the Pi from the laptop | Check both are on the same network. Run the scan in Step 2. On an iPhone, turn on Maximize Compatibility and reboot the Pi. |
| Green light blinks in a repeating pattern | The SD card did not flash correctly. Reflash with Imager and let it finish verifying. |
| A download fails (404) | The file was renamed. Find the current name at download.kiwix.org/zim/, fix that line in `manifest.psv`, and rerun `sudo bash install.sh`. |
| USB drive not listed | Run `lsblk` to see whether the Pi sees it. Try another USB port. Some bus-powered SSDs need a powered hub. |
| Wikipedia page is empty or missing | Run `sudo systemctl restart kiwix-serve`, then check `sudo systemctl status kiwix-serve`. |
| Map page says no map installed | Run `sudo bash install.sh map-z14` and wait for it to finish. |
| Map shows no labels or icons | Run `sudo FORCE=1 bash scripts/20-webassets.sh`. |
| Phone cannot see the Wi-Fi network | Run `sudo nmcli con show hub`, then `sudo nmcli con up hub`. Check `WIFI_COUNTRY`. |
| Phone keeps dropping the network | Tell it to stay connected when it warns about no internet. |
| Content missing after reboot | Run `df -h /mnt/offline`. If the drive is not mounted, replug it and run `sudo mount -a`. |

Useful checks:

```
sudo systemctl status nginx kiwix-serve
sudo journalctl -u kiwix-serve -n 50
df -h /mnt/offline
```

## Campus Wi-Fi that needs a username (for example K-State's `KSU Housing`)

Raspberry Pi Imager cannot enter a username for this kind of network, and campus networks usually stop a
laptop from reaching the Pi. Do Steps 3 to 5 at the Pi itself with an HDMI monitor and a USB keyboard.
Ask your IT office how to register a device that has no web browser.

At the Pi, after logging in:

```
sudo raspi-config nonint do_wifi_country US
sudo rfkill unblock wifi
sudo nmcli con add type wifi ifname wlan0 con-name uni ssid "KSU Housing" \
  wifi-sec.key-mgmt wpa-eap 802-1x.eap peap 802-1x.phase2-auth mschapv2 \
  802-1x.identity "YOUR_EID" 802-1x.anonymous-identity anonymous 802-1x.password "YOUR_PASSWORD"
sudo nmcli con up uni
curl -I https://deb.debian.org
```

If `curl` prints a reply, you are online, so continue with Step 3. When setup is finished, delete the
saved password with `sudo nmcli con delete uni`. Never put your eID or password in any file in the repo.

## Limits

- Range is tens of meters. It is a local hub, not a wide-area network.
- The Pi 3's Wi-Fi handles roughly 10 to 20 phones at once.
- The browser map has no GPS dot, address search or turn-by-turn directions. Phones need an app such as
  Organic Maps or OsmAnd with downloaded maps for that.
- Only plain `http://` pages are redirected. HTTPS sites cannot be intercepted.
- This project was written without a Pi to test on. Expect to fix a download link or two.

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
