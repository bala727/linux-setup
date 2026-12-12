#!/usr/bin/env bash
# Shared helpers for linux-setup. Sourced by setup.sh; not meant to be run directly.
# shellcheck shell=bash

DRY_RUN=${DRY_RUN:-false}
KEYRING_DIR=/etc/apt/keyrings

# ---------- output -----------------------------------------------------------
if [[ -t 1 ]]; then
    C_RESET=$'\e[0m' C_BOLD=$'\e[1m' C_BLUE=$'\e[34m' C_GREEN=$'\e[32m' C_YELLOW=$'\e[33m' C_RED=$'\e[31m'
else
    C_RESET='' C_BOLD='' C_BLUE='' C_GREEN='' C_YELLOW='' C_RED=''
fi

info()  { printf '%s==>%s %s\n' "$C_BLUE"   "$C_RESET" "$*"; }
ok()    { printf '%s ✔ %s %s\n' "$C_GREEN"  "$C_RESET" "$*"; }
warn()  { printf '%s ! %s %s\n' "$C_YELLOW" "$C_RESET" "$*" >&2; }
error() { printf '%s ✘ %s %s\n' "$C_RED"    "$C_RESET" "$*" >&2; }
die()   { error "$*"; exit 1; }
title() { printf '\n%s%s── %s ──%s\n' "$C_BOLD" "$C_BLUE" "$*" "$C_RESET"; }

# ---------- execution --------------------------------------------------------
# Run a command, or only print it in dry-run mode.
run() {
    if [[ $DRY_RUN == true ]]; then
        printf '   %s[dry-run]%s %s\n' "$C_YELLOW" "$C_RESET" "$*"
    else
        "$@"
    fi
}

has() { command -v "$1" >/dev/null 2>&1; }

if [[ $EUID -eq 0 ]]; then SUDO=(); else SUDO=(sudo); fi

# The real (non-root) user, even when the script is run with sudo.
# shellcheck disable=SC2034  # TARGET_HOME is used by setup.sh and the modules
if [[ -n ${SUDO_USER:-} && $SUDO_USER != root ]]; then
    TARGET_USER=$SUDO_USER
    TARGET_HOME=$(getent passwd "$TARGET_USER" | cut -d: -f6)
else
    # Trust $HOME: it can differ from the passwd entry (containers, CI runners).
    TARGET_USER=$(id -un)
    TARGET_HOME=$HOME
fi

# Run a command as the target user (for per-user installs like nvm).
as_user() {
    if [[ $EUID -eq 0 && $TARGET_USER != root ]]; then
        run sudo -u "$TARGET_USER" -H "$@"
    else
        run "$@"
    fi
}

# ---------- apt --------------------------------------------------------------
apt_update()  { run "${SUDO[@]}" apt-get update -qq; }
apt_install() { run "${SUDO[@]}" env DEBIAN_FRONTEND=noninteractive apt-get install -y -qq "$@"; }
pkg_installed() { dpkg-query -W -f='${Status}' "$1" 2>/dev/null | grep -q 'install ok installed'; }

# add_apt_repo <name> <key-url> <key-ext asc|gpg> <deb line with KEYRING placeholder>
# Downloads the signing key to /etc/apt/keyrings/<name>.<ext> and writes
# /etc/apt/sources.list.d/<name>.list, then refreshes the package index.
add_apt_repo() {
    local name=$1 key_url=$2 ext=$3 line=$4
    local keyring="$KEYRING_DIR/$name.$ext"
    line=${line//KEYRING/$keyring}

    run "${SUDO[@]}" install -m 0755 -d "$KEYRING_DIR"
    if [[ $DRY_RUN == true ]]; then
        run curl -fsSL "$key_url" -o "$keyring"
        run "echo '$line' > /etc/apt/sources.list.d/$name.list"
    else
        curl -fsSL "$key_url" | "${SUDO[@]}" tee "$keyring" >/dev/null
        "${SUDO[@]}" chmod a+r "$keyring"
        echo "$line" | "${SUDO[@]}" tee "/etc/apt/sources.list.d/$name.list" >/dev/null
    fi
    apt_update
}

# ---------- system detection -------------------------------------------------
# Sets OS_ID, OS_NAME, OS_FAMILY, OS_CODENAME and ARCH (used by the modules).
# shellcheck disable=SC2034
detect_os() {
    [[ -r /etc/os-release ]] || die "Cannot read /etc/os-release — unsupported system."
    # shellcheck disable=SC1091
    . /etc/os-release
    OS_ID=${ID:-unknown}
    OS_NAME=${PRETTY_NAME:-$OS_ID}
    ARCH=$(dpkg --print-architecture 2>/dev/null || uname -m)

    # Family decides which upstream repos to use (Mint/Pop!_OS/Zorin → ubuntu).
    if [[ $OS_ID == ubuntu || ${ID_LIKE:-} == *ubuntu* ]]; then
        OS_FAMILY=ubuntu
        OS_CODENAME=${UBUNTU_CODENAME:-${VERSION_CODENAME:-}}
    elif [[ $OS_ID == debian || ${ID_LIKE:-} == *debian* ]]; then
        OS_FAMILY=debian
        OS_CODENAME=${VERSION_CODENAME:-}
    else
        die "Unsupported distribution '$OS_NAME'. linux-setup supports Ubuntu, Debian and their derivatives."
    fi
    [[ -n $OS_CODENAME ]] || die "Could not determine the release codename for $OS_NAME."
}

has_systemd() { [[ -d /run/systemd/system ]]; }
