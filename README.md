# TLIG YouTube Updater


![GitHub License](https://img.shields.io/github/license/TheLinuxITGuy/tlig-youtube-updater?style=for-the-badge&labelColor=%230B0E13&color=%234285F4)
![GitHub last commit](https://img.shields.io/github/last-commit/TheLinuxITGuy/tlig-youtube-updater?style=for-the-badge&labelColor=%230B0E13&color=%234285F4)

Bulk edit your YouTube video descriptions and your own comments from one desktop
app. You see every change before it is written, and you can undo it afterwards.
Built in [Blood](https://github.com/anomalyco/blood).

![The Videos page, with videos ticked for editing](screenshots/videos.png)

The screenshots use sample data.

## Features

### Pick your videos
* Loads every upload on your channel.
* Search by title and filter by date range.
* Tick exactly the videos you want to change. Nothing starts ticked.
* **Protect** a video so that neither it nor its comments are changed.

### Four ways to edit
* **Find and replace** with as many rules as you like.
* **Replace all** to swap the whole description, comment, or both.
* **Add to top** or **Add to bottom**, without repeating text that is already there.

![The Edit page](screenshots/edit.png)

### Save time
* **Templates** store your usual description and comment.
* **Placeholders** `{title}`, `{url}`, `{date}` and `{chapters}` are filled in for each video
  (not in find and replace).
* **Keep chapters** carries each video's timestamps over during Replace all.
* **Post missing comments** adds your comment where you don't have one yet.

### Stay safe
* **Review** shows the old and new lines before anything is written.
* Text edited since the preview is left alone, and an empty result never blanks a description.
* The old text is backed up, and **History** undoes a whole run.
* Videos with several of your comments start unticked in Replace all and Add modes.

![The Review page](screenshots/review.png)

### Upkeep
* **Link check** finds dead links in your descriptions and starts a rule to replace them.
* **Queue** keeps unfinished changes when the daily quota runs out or your connection drops,
  so you can resume later.
* **Color themes**, including following your Omarchy theme.

![The Link check page](screenshots/links.png)

![The History page](screenshots/history.png)

## Install

Works on Linux (Arch, Omarchy, Debian 12, Ubuntu 24.04, Mint 22, Fedora, or newer) and on
Macs with Apple silicon. Open a terminal, paste this and press Enter:

```bash
curl -fsSL https://raw.githubusercontent.com/TheLinuxITGuy/tlig-youtube-updater/main/install.sh | bash
```

It downloads the app into `~/tlig-youtube-updater`, builds it and installs it for
your user. It asks for your password only if build tools are missing. The first
build also downloads the Blood compiler, about 80 MB, into that folder. After that, open **TLIG YouTube Updater** from your app menu.

Then set up Google below, open **Settings**, choose **Choose file…** and pick the
secret JSON. The first time you load your videos, your browser opens to sign in.

## Google setup (once)

1. In [Google Cloud Console](https://console.cloud.google.com/), enable **YouTube Data API v3**.
2. On the OAuth consent screen, add your own account as a test user.
3. [Create an OAuth client ID](https://console.cloud.google.com/auth/clients/create) of type
   **Desktop app** and download the JSON from the window that appears right after. Google
   shows the secret only once, so a file you download later doesn't have it.

   ![The Clients page in Google Cloud, listing OAuth client IDs of type Desktop](screenshots/google-oauth.png)

4. Add the JSON in the app's **Settings**, then load your videos. Your browser opens:
   choose the account that owns your channel. If Google warns that the app isn't
   verified, choose **Advanced** and continue. That is expected, because it is your own project.

   ![Google's sign in page, asking you to choose an account](screenshots/google-sign-in.png)

## Update or uninstall

To update, run the install command again. To uninstall:

```bash
make -C ~/tlig-youtube-updater uninstall
```

Uninstalling keeps your settings and backups.

<details>
<summary>Build it yourself</summary>

On a Mac you only need Apple's command line tools (`xcode-select --install`). On Linux,
install these first.

**Arch** (also Omarchy). Add `vulkan-swrast` if your computer has no Vulkan driver.

```bash
sudo pacman -S --needed git base-devel clang lld wayland libxkbcommon libxcb freetype2 harfbuzz fontconfig vulkan-icd-loader curl unzip
```

**Debian 12, Ubuntu 24.04, Mint 22 or newer**

```bash
sudo apt update && sudo apt install -y git build-essential clang-19 lld-19 libwayland-dev libxkbcommon-dev libxcb1-dev libxcb-randr0-dev libfreetype-dev libharfbuzz-dev libfontconfig-dev libvulkan1 mesa-vulkan-drivers curl unzip
```

**Fedora**

```bash
sudo dnf install -y git gcc make clang lld wayland-devel libxkbcommon-devel libxcb-devel freetype-devel harfbuzz-devel fontconfig-devel vulkan-loader mesa-vulkan-drivers curl unzip
```

Then download, build and install it:

```bash
git clone https://github.com/TheLinuxITGuy/tlig-youtube-updater ~/tlig-youtube-updater
```

```bash
make -C ~/tlig-youtube-updater install
```

`make test` runs the tests. Coming from version 0.1, you can delete the folder `target` in
`~/tlig-youtube-updater`: only the old version used it.

</details>

## Good to know

* The YouTube API can't pin comments. Pin new ones in YouTube, and check that an
  edited pinned comment is still pinned.
* Each write costs 50 quota units, so about 200 writes a day on the usual limit.
* Undoing a posted comment deletes it.
* While the consent screen is in testing, Google ends the login after 7 days
  and the app asks you to sign in again.
* Everything is kept in `~/.config/tlig-yt-updater/`. Never commit your secret.
* The fonts are Barlow and IBM Plex Mono, under the SIL Open Font License. The icons are
  Phosphor, under the MIT license.

## License

[MIT](LICENSE)

## Star History

<a href="https://www.star-history.com/#TheLinuxITGuy/tlig-youtube-updater&Date">
 <picture>
   <source media="(prefers-color-scheme: dark)" srcset="https://api.star-history.com/svg?repos=TheLinuxITGuy/tlig-youtube-updater&type=Date&theme=dark" />
   <source media="(prefers-color-scheme: light)" srcset="https://api.star-history.com/svg?repos=TheLinuxITGuy/tlig-youtube-updater&type=Date" />
   <img alt="Star History Chart" src="https://api.star-history.com/svg?repos=TheLinuxITGuy/tlig-youtube-updater&type=Date" />
 </picture>
</a>
