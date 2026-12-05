# Offline Hub

Turn a Raspberry Pi into a Wi-Fi hub that works with no internet or cell service. Built as a hub to share life-saving services and resources with mobile devices within the vicinity. Built for power outages or longer-term end-of-world scenarios.

## What you need

- Raspberry Pi 3 (or newer) with a 5V 2.5A power supply - or power bank
- microSD card, 16GB or larger (holds the operating system)
- USB drive, 128GB or larger (holds the content - depending on featues chosen)
- A laptop
- Internet for the install only (home Wi-Fi, a phone hotspot)

The downloads are about 90GB for all features and take several hours. Everything after that works with no internet.

## Two ways to install

| | Option A: the Pi downloads everything | Option B: fill a USB drive on your laptop first |
|---|---|---|
| Wikipedia and the other ZIM files | The Pi downloads them | You download them in your browser and save them on the USB drive |
| The map | The Pi builds it | The Pi builds it, straight onto the same USB drive |
| Pi's internet use | About 90GB with everything ticked | Software (a few hundred MB), plus about 35GB if the Pi builds the map |
| Where the content ends up | The USB drive or the SD card, your choice | The USB drive you filled |
| Is the drive erased? | Yes, if you choose a USB drive | No |
| Good when | The Pi has a fast, unlimited connection | Your laptop has the faster connection, or the Pi only has a phone hotspot with limited data |

**Option A is the Install steps below.** Option B has its own section, "Option B: fill the USB drive on
your laptop first", after Step 6. Both start the same way, and the first menu in setup asks which you want.

## Install

Follow these steps in order. Commands in `code blocks` are typed exactly as shown.

### Step 1: Flash the SD card (on your laptop)

1. Install **Raspberry Pi Imager** from [raspberrypi.com/software](https://www.raspberrypi.com/software/).
2. Choose device **Raspberry Pi 3**, OS **Raspberry Pi OS Lite (64-bit)**, and your SD card.
3. Click **Edit Settings** and fill in:
   - Hostname: any name you like (this guide uses `OfflineKSU`)
   - Username and password (you will use these to log in) `offlineuser` for username and password is recommended for simplicity.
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
ssh offlineuser@172.x.x.x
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
```

Then:

```
sudo bash setup.sh
```

`tmux` opens a new screen with a green bar at the bottom and a blank prompt. It may start in your home
folder, so `cd ~/OfflineKSU` again inside it. Your prompt should end in `~/OfflineKSU $` before you run
setup. If it says `bash: setup.sh: No such file or directory`, you are in the wrong folder.

To leave tmux running in the background, press Ctrl+B, then D. To come back, run `tmux attach`.

The first menu asks **how the content gets onto the hub**: *Download it on the Pi* (Option A, described
here) or *Use a USB drive I already filled on my laptop* (Option B, see below). For Option A it then asks:

1. **Where to store content:** choose **USB drive** or **SD Card** if enough space is available.
2. (Only if selected USB) **Which USB drive:** pick yours from the list. If the list is empty, check that the drive is plugged in.
3. **What to download:** use the arrow keys and Space to tick items, then Enter. Only ticked items are
   downloaded.
4. (Only if selected USB) **Confirm:** it shows a summary. After you say yes, you must type the drive name (for example
   `/dev/sda`) before it is erased. Everything on that drive is lost.

When it finishes, it asks **Enable the hotspot now?** Answer `y`. This turns off the Pi's connection to the
outside network and starts the hub. Your SSH session ends at this point, which is normal. If you answer
anything else, the hotspot is skipped; start it later with `sudo bash scripts/40-hotspot.sh`.

Setup only stops to ask two things: the drive-erase confirmation and the hotspot question. A failed
download or a map viewer problem is reported at the end, and setup still carries on to the hotspot question.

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

The Pi 3's Wi-Fi rarely goes above about 40 Mbps. The map can take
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
| Home | `http://192.168.4.1/` | Menu with four cards: Wikis, Maps, Local info and Dino game |
| Wikis | `http://192.168.4.1/kiwix/` | Library of everything you downloaded (WikiMed, Wikipedia, Wikivoyage, iFixit). Tap a book to open it. |
| Map | `http://192.168.4.1/map.html` | Street-level map. Shows "No map installed" until you download the map. |
| Local info | `http://192.168.4.1/info.html` | Your emergency contacts and notes. See "Day to day" to edit it. |
| Dino game | `http://192.168.4.1/dino.html` | Offline runner game. Tap the screen or press Space to jump. |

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

## Option B: fill the USB drive on your laptop first

Use this when your laptop has a better connection than the Pi, or the Pi only has a phone hotspot. You
download the Wikipedia and other ZIM files in your web browser and save them on the USB drive. The Pi does everything else: it
installs the software, builds the map straight onto the same drive, and sets up the website and hotspot.

**Part 1: fill the drive (on your laptop, in your web browser)**

No commands needed. You download the files like any other download and save them on the drive.

1. Plug the USB drive into your laptop. It must be formatted **exFAT** or **NTFS**, because FAT32 cannot hold
   files over 4GB. On Windows, open File Explorer, right-click the drive, choose **Properties**, and read
   **File system**. Large flash drives are usually exFAT already.
2. Open the drive and make two folders: right-click, **New**, **Folder**. Name the first `hub`. Open it and
   make a folder inside it named `zim`. The names must be exactly these, in lowercase.
3. Download the Wikipedia and other files. For each one you want in the table below, right-click its
   link, choose **Save link as...**, open the `zim` folder on the drive, and save it there. Do not rename the file.
   You do not need every file; skip the ones you do not want. The big ones take hours, so keep the laptop
   awake. If a download stops, find it in your browser's downloads list and choose **Resume**.

   | Content | Size | Download (save into `hub\zim` on the drive) |
   |---|---|---|
   | WikiMed (medicine) | ~2 GB | [wikipedia_en_medicine_maxi_2026-10.zim](https://download.kiwix.org/zim/wikipedia/wikipedia_en_medicine_maxi_2026-10.zim) |
   | Wikipedia: full text, no images | ~49 GB | [wikipedia_en_all_nopic_2026-06.zim](https://download.kiwix.org/zim/wikipedia/wikipedia_en_all_nopic_2026-06.zim) |
   | Wikivoyage (travel guides) | ~1 GB | [wikivoyage_en_all_maxi_2026-09.zim](https://download.kiwix.org/zim/wikivoyage/wikivoyage_en_all_maxi_2026-09.zim) |
   | iFixit (repair guides) | ~3 GB | [ifixit_en_all_2025-12.zim](https://download.kiwix.org/zim/ifixit/ifixit_en_all_2025-12.zim) |

   If a link gives a 404, the file was renamed. Find the current name in the
   [Kiwix download index](https://download.kiwix.org/zim/) and download that instead.

4. **The map:** download nothing. The Pi builds a US, Canada and Mexico map onto the drive in Part 2. Leave
   about 35GB free on the drive for it.

5. Check that the drive looks like this:

   ```
   hub
   |-- zim
       |-- wikipedia_en_medicine_maxi_2026-10.zim
       |-- (the other files you downloaded)
   ```

6. Eject the drive (in File Explorer, right-click it, then **Eject**) and plug it into the Pi.

**Part 2: set up the Pi**

1. Do Steps 1 to 4 above: flash the SD card, log in, download the project, and set the Wi-Fi name. Plug
   the filled USB drive into the Pi.
2. Run `sudo bash setup.sh`. At the first menu choose **Use a USB drive I already put the ZIM files on**, and
   pick the drive. It is not erased.
3. A second menu, **Build on the Pi**, lists the map. Leave it ticked to have the Pi build the map onto the drive.
   This downloads about 35GB through the Pi's internet connection and takes hours. Untick it if you only want
   the ZIM files.
4. Setup installs the software, mounts the drive, and checks the ZIM files. You will see `[found]` for each file
   it located and `[missing]` for any that are not on the drive (missing files are skipped, not an error). It
   then builds the map if you ticked it.
5. Then it asks about the hotspot, and Step 6 works as before.

## Links and downloads

Everything you may need to download, in one place. Links change over time; if a Kiwix link gives a 404, find the
current file name in the [Kiwix download index](https://download.kiwix.org/zim/) and fix it in `manifest.psv`.

**Tools and project**

| What | Where |
|---|---|
| Project (this repo) | [https://github.com/ksuser207206/OfflineKSU](https://github.com/ksuser207206/OfflineKSU) |
| Raspberry Pi Imager (flashes the SD card) | [https://www.raspberrypi.com/software/](https://www.raspberrypi.com/software/) |
| Git for Windows (optional, only if you want to `git clone` on your laptop) | [git-scm.com/downloads](https://git-scm.com/downloads) |
| Kiwix content index (all ZIM files) | [download.kiwix.org/zim](https://download.kiwix.org/zim/) |
| Kiwix library (browse and search content) | [library.kiwix.org](https://library.kiwix.org/) |
| Protomaps map builds (the Pi picks the newest one itself) | [maps.protomaps.com/builds](https://maps.protomaps.com/builds/) |
| `pmtiles` tool (the Pi installs it itself) | [github.com/protomaps/go-pmtiles/releases](https://github.com/protomaps/go-pmtiles/releases) |

**ZIM files for the USB drive (Option B)**

The download links and the folder to save each file in are in Option B, Part 1, above.

## Day to day

**Add more content.** Add a line to `manifest.psv` (the comments at the top explain the format), then run
`sudo bash install.sh`. A checklist appears. Or install one item with `sudo bash install.sh ifixit`.

**Add content to an Option B drive later.** Download ZIM files in your browser and save them in `hub/zim` on the drive (as in Option B, Part 1),
plug it back in, and run `sudo bash install.sh --local`. It lists what it found and what is missing, and it
downloads nothing. To have the Pi build the map, run `sudo bash install.sh map-z14`.

**Edit the emergency info page** (contacts, meeting points, shutoffs, medical notes):

```
sudo nano /mnt/offline/hub/www/info.html
```

**Add PDFs (optional).** Put them in `content/docs/`, then run `sudo bash setup.sh --skip-content --skip-hotspot`. They are not linked from the home page; open `http://192.168.4.1/docs/` to see them.

**Go back online for updates or to retry a failed download.** Join the hub's Wi-Fi on your laptop, log in with
`ssh offlineuser@192.168.4.1`, and run `sudo bash scripts/network-mode.sh online`. The hub goes down and the
Pi rejoins the outside network it was set up with (your session ends). Find the Pi's address again as in
Step 2, log in, do your updates, and run `sudo bash scripts/network-mode.sh offline` to start the hub again.
For a network the Pi does not know yet, run `sudo bash scripts/join-wifi.sh` first.

**Setup options**

| Option | What it does |
|---|---|
| `--yes` | Skip the wizard. Download the default items, using the storage path in `config.env`. |
| `--skip-content` | Do not download anything now |
| `--skip-hotspot` | Do not touch Wi-Fi |

## Troubleshooting

| Problem | What to try |
|---|---|
| Setup ended with `NOTE: some downloads failed` | The hotspot still started. Fix the link in `manifest.psv` (find the current name at download.kiwix.org/zim/), run `sudo bash scripts/network-mode.sh online`, log back in, and run `sudo bash install.sh`. |
| Setup ended with `NOTE: the map viewer could not be built` | Go online as above and run `sudo bash scripts/20-webassets.sh`. |
| `The drive has no 'hub' folder` (Option B) | The files must be inside a folder named `hub` at the top of the drive, with `zim` inside it. Check on the laptop that the folders are named exactly `hub` and `zim`. |
| `[missing]` next to an item (Option B) | That file is not on the drive. Save it in `hub\zim` on the drive with its exact file name, then run `sudo bash install.sh --local`. |
| `Cannot use a drive formatted as ...` (Option B) | The drive must be exFAT, NTFS or ext4. Reformat it on the laptop (this erases it) and fill it again. |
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
| `nginx/`, `www/` | Web server config and pages (home, map, local info, dino game) |
| `content/docs/` | Optional PDFs, served at `/docs/` (not linked on the home page) |
