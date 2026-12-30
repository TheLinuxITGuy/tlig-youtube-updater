#!/usr/bin/env bash
# TLIG YouTube Updater: one line installer for Linux and macOS
#
#   curl -fsSL https://raw.githubusercontent.com/TheLinuxITGuy/tlig-youtube-updater/main/install.sh | bash
#
# Downloads the app into ~/tlig-youtube-updater, builds it and installs it for
# your user only. It asks for your password only if build tools are missing.
# Run it again at any time to update.
#
# Optional settings, put before "bash" (for example "| YT_UPDATER_NO_LAUNCH=1 bash"):
#   YT_UPDATER_DIR=/path      where the source lives (default ~/tlig-youtube-updater)
#   YT_UPDATER_BRANCH=name    branch to build (default main)
#   YT_UPDATER_NO_LAUNCH=1    don't open the app when the install is done

# Everything runs from main, called on the last line, so a download that
# breaks off halfway runs nothing.

set -euo pipefail

REPO_URL="https://github.com/TheLinuxITGuy/tlig-youtube-updater.git"
APP="tlig-yt-updater"

if [[ -t 1 ]]; then
    BOLD=$'\e[1m' BLUE=$'\e[34m' RED=$'\e[31m' RESET=$'\e[0m'
else
    BOLD="" BLUE="" RED="" RESET=""
fi

step() { printf '\n%s==>%s %s%s%s\n' "$BLUE" "$RESET" "$BOLD" "$*" "$RESET"; }
die() {
    printf '\n%serror:%s %s\n' "$RED" "$RESET" "$*" >&2
    exit 1
}

# Prints macos, arch, debian, fedora, silverblue or unknown.
detect_system() {
    if [[ $(uname -s) == Darwin ]]; then
        echo macos
        return
    fi
    if [[ -e /run/ostree-booted ]]; then
        echo silverblue
        return
    fi
    local ids="" word
    # shellcheck disable=SC1091
    [[ -r /etc/os-release ]] && ids=$(. /etc/os-release && echo "${ID:-} ${ID_LIKE:-}")
    for word in $ids; do
        case $word in
            arch) echo arch; return ;;
            debian | ubuntu) echo debian; return ;;
            fedora | rhel) echo fedora; return ;;
        esac
    done
    echo unknown
}

# True when all of these packages are there already.
have_packages() {
    local system=$1
    shift
    case $system in
        arch) pacman -T "$@" >/dev/null 2>&1 ;;
        debian)
            local found
            found=$(dpkg-query -W -f '${db:Status-Status}\n' "$@" 2>/dev/null | grep -cx installed) || true
            ((found >= $#))
            ;;
        fedora) rpm -q --whatprovides "$@" >/dev/null 2>&1 ;;
    esac
}

# Package managers get </dev/null so they can never read this script's
# own text from the pipe when it is run as "curl ... | bash".
install_build_tools() {
    local system=$1 pkgs=()
    case $system in
        macos)
            [[ $(uname -m) == arm64 ]] ||
                die "Blood, which this app is written in, has no compiler for Macs with an Intel processor."
            # The git and cc commands exist on every Mac but only work with these.
            xcode-select -p >/dev/null 2>&1 && return
            xcode-select --install >/dev/null 2>&1 || true
            die "Apple's command line tools are needed. Finish the install window that just opened, then run this again."
            ;;
        silverblue)
            die "Fedora Silverblue and other image-based systems aren't supported, because the app is built from source against development files. You can install it inside a Toolbx container."
            ;;
        arch)
            pkgs=(git base-devel clang lld wayland libxkbcommon libxcb freetype2 harfbuzz fontconfig
                vulkan-icd-loader curl unzip)
            # Without any Vulkan driver the window can't be drawn; this one works on every computer.
            compgen -G '/usr/share/vulkan/icd.d/*.json' >/dev/null || pkgs+=(vulkan-swrast)
            ;;
        debian)
            pkgs=(git build-essential libwayland-dev libxkbcommon-dev libxcb1-dev libxcb-randr0-dev
                libfreetype-dev libharfbuzz-dev libfontconfig-dev libvulkan1 mesa-vulkan-drivers curl unzip)
            ;;
        fedora)
            pkgs=(git gcc make clang lld wayland-devel libxkbcommon-devel libxcb-devel freetype-devel
                harfbuzz-devel fontconfig-devel vulkan-loader mesa-vulkan-drivers curl unzip)
            ;;
        *) die "this distro isn't one the installer knows. The README lists the packages to install by hand." ;;
    esac
    if [[ $system == debian ]]; then
        local version found=""
        for version in 19 20 21 22; do
            if have_packages debian "clang-$version" "lld-$version"; then found=$version; break; fi
        done
        if [[ -n $found ]] && have_packages debian "${pkgs[@]}"; then
            echo "Already there."
            return
        fi
    elif have_packages "$system" "${pkgs[@]}"; then
        echo "Already there."
        return
    fi

    command -v sudo >/dev/null || die "sudo is needed to install the build tools."
    echo "Your password stays hidden while you type it."
    case $system in
        arch) sudo pacman -S --needed --noconfirm "${pkgs[@]}" </dev/null ;;
        debian)
            sudo apt-get update </dev/null
            if [[ -z $found ]]; then
                for version in 19 20 21 22; do
                    if apt-cache show "clang-$version" >/dev/null 2>&1; then found=$version; break; fi
                done
            fi
            [[ -n $found ]] ||
                die "Clang 19 or newer is needed, which this release doesn't have. Debian 12, Ubuntu 24.04, Mint 22 or newer will work."
            sudo apt-get install -y "clang-$found" "lld-$found" "${pkgs[@]}" </dev/null
            ;;
        fedora) sudo dnf install -y "${pkgs[@]}" </dev/null ;;
    esac
}

# Clones the source, or updates the copy that is already there.
get_source() {
    local dir=$1 branch=$2
    if [[ -d $dir/.git ]]; then
        git -C "$dir" fetch origin "$branch" ||
            die "couldn't download updates into $dir."
        if ! git -C "$dir" checkout -q "$branch" ||
            ! git -C "$dir" merge --ff-only -q "origin/$branch"; then
            die "$dir has local changes that block the update. Move them aside (git -C $dir stash) and run this again."
        fi
    elif [[ -e $dir ]]; then
        die "$dir exists but isn't a download of this app. Move it, or set YT_UPDATER_DIR to another folder."
    else
        git clone -b "$branch" "$REPO_URL" "$dir"
    fi
}

launch() {
    # A copy that is already open keeps running the old version.
    if pgrep -x "$APP" >/dev/null 2>&1; then
        echo "Close and reopen the app to use the new version."
    elif [[ $1 == macos ]]; then
        open "$HOME/Applications/TLIG YouTube Updater.app" || true
    elif [[ -n ${DISPLAY:-}${WAYLAND_DISPLAY:-} ]]; then
        setsid -f "$HOME/.local/bin/$APP" </dev/null >/dev/null 2>&1 || true
    fi
}

main() {
    local dir=${YT_UPDATER_DIR:-$HOME/tlig-youtube-updater}
    local branch=${YT_UPDATER_BRANCH:-main}
    local system

    [[ $EUID -ne 0 ]] ||
        die "run this as your normal user, not as root or with sudo."
    system=$(detect_system)
    printf '%sTLIG YouTube Updater installer%s (%s)\n' "$BOLD" "$RESET" "$system"

    step "Checking for build tools"
    install_build_tools "$system"

    step "Downloading into $dir"
    get_source "$dir" "$branch"

    step "Building (the first build also downloads the Blood compiler, about 80 MB)"
    make -C "$dir" </dev/null

    step "Installing"
    make -C "$dir" install </dev/null

    if [[ $system == macos ]]; then
        printf '\n%sDone.%s Open %sTLIG YouTube Updater%s from Applications in your home folder, or with Spotlight.\n' "$BOLD" "$RESET" "$BOLD" "$RESET"
    else
        printf '\n%sDone.%s Open %sTLIG YouTube Updater%s from your app menu.\n' "$BOLD" "$RESET" "$BOLD" "$RESET"
    fi
    echo "To update later, run the same install command again."
    [[ -n ${YT_UPDATER_NO_LAUNCH:-} ]] || launch "$system"
}

main "$@"
