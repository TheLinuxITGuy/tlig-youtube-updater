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

# Package managers get </dev/null so they can never read this script's
# own text from the pipe when it is run as "curl ... | bash".
install_build_tools() {
    local system=$1 missing=() tool
    if [[ $system == macos ]]; then
        # The git and cc commands exist on every Mac but only work with these.
        xcode-select -p >/dev/null 2>&1 && return
        xcode-select --install >/dev/null 2>&1 || true
        die "Apple's command line tools are needed. Finish the install window that just opened, then run this again."
    fi
    for tool in git gcc make curl; do
        command -v "$tool" >/dev/null || missing+=("$tool")
    done
    if ((${#missing[@]} == 0)); then
        echo "Already there."
        return
    fi
    echo "Missing: ${missing[*]}"
    [[ $system != unknown ]] ||
        die "this distro isn't one the installer knows. Install ${missing[*]}, then run this again."
    command -v sudo >/dev/null || die "sudo is needed to install ${missing[*]}."
    echo "Your password stays hidden while you type it."
    case $system in
        arch)
            sudo pacman -S --needed --noconfirm git base-devel curl </dev/null
            ;;
        debian)
            sudo apt-get update </dev/null
            sudo apt-get install -y git build-essential curl </dev/null
            ;;
        fedora)
            sudo dnf install -y git gcc make curl </dev/null
            ;;
        silverblue)
            sudo rpm-ostree install -y --idempotent --apply-live "${missing[@]}" </dev/null ||
                die "couldn't add ${missing[*]}. Reboot, then run this installer again."
            ;;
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

# True when cargo is at least version $1 (for example 1.92).
cargo_at_least() {
    command -v cargo >/dev/null || return 1
    cargo --version 2>/dev/null | awk -v want="$1" '
        { split($2, have, "."); split(want, need, ".")
          ok = have[1] > need[1] + 0 || (have[1] == need[1] && have[2] + 0 >= need[2] + 0) }
        END { exit !ok }'
}

# Makes sure a new enough Rust is on PATH, using rustup when it is missing or
# too old.
ensure_rust() {
    local want=$1
    # shellcheck disable=SC1091
    [[ -r $HOME/.cargo/env ]] && . "$HOME/.cargo/env"
    cargo_at_least "$want" && return

    if command -v rustup >/dev/null; then
        rustup toolchain install stable --profile minimal </dev/null
        # Leaves your own default toolchain as it is.
        export RUSTUP_TOOLCHAIN=stable
    else
        curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs |
            sh -s -- -y --profile minimal
        # shellcheck disable=SC1091
        . "$HOME/.cargo/env"
    fi
    cargo_at_least "$want" || die "Rust $want or newer is needed, but cargo is still older."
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
    local system want_rust

    [[ $EUID -ne 0 ]] ||
        die "run this as your normal user, not as root or with sudo."
    system=$(detect_system)
    printf '%sTLIG YouTube Updater installer%s (%s)\n' "$BOLD" "$RESET" "$system"

    step "Checking for build tools"
    install_build_tools "$system"

    step "Downloading into $dir"
    get_source "$dir" "$branch"

    want_rust=$(sed -n 's/^rust-version *= *"\([0-9.]*\)".*/\1/p' "$dir/Cargo.toml")
    step "Checking for Rust ${want_rust:-}"
    ensure_rust "${want_rust:-1.0}"

    step "Building (the first build takes a few minutes)"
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
