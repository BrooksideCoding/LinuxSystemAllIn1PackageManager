#!/usr/bin/env bash
# Module [1]: Update Package Database

BASE_DIR="$(cd "$(dirname "$(realpath "$0")")/.." && pwd)"
source "$BASE_DIR/lib/common.sh"

echo "--- Updating Package Databases ---"
log_action "Started package database update."

if [[ "$PKG_MGR" == "apt" ]]; then
    apt-get update
elif [[ "$PKG_MGR" == "pacman" ]]; then
    pacman -Sy
else
    echo "No supported primary package manager (apt/pacman) found."
fi

if command -v flatpak &>/dev/null; then
    echo "Refreshing Flatpak remotes..."
    flatpak update --appstream -y 2>/dev/null || true
fi

if command -v snap &>/dev/null; then
    echo "Refreshing Snap store metadata..."
    snap refresh --list 2>/dev/null || true
fi

log_action "Completed package database update."
pause
