#!/usr/bin/env bash
# ==============================================================================
# SysPkg Manager - Shared Environment & Core Utilities
# ==============================================================================

set -euo pipefail
umask 027

# --- 1. Strict Root Privilege Check ---
if [[ $EUID -ne 0 ]]; then
    echo "Error: SysPkg Manager must be run as root." >&2
    echo "Please run: sudo $(realpath "$0")" >&2
    exit 1
fi

# Sanitize PATH to prevent binary hijacking
export PATH="/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"

export REAL_USER="${SUDO_USER:-root}"
export LOG_DIR="/var/log/syspkg_manager"
export LOG_FILE="$LOG_DIR/audit.log"
export BACKUP_DIR="/var/backups/syspkg_manager"
export CRON_FILE="/etc/cron.d/syspkg_auto_update"
export RETENTION_CRON_FILE="/etc/cron.d/syspkg_backup_retention"

mkdir -p "$LOG_DIR" "$BACKUP_DIR"
chmod 750 "$LOG_DIR" "$BACKUP_DIR"
touch "$LOG_FILE"
chmod 640 "$LOG_FILE"

# Ensure role groups exist for RBAC
for grp in pkg_admin pkg_dev pkg_guest; do
    getent group "$grp" >/dev/null || groupadd "$grp"
done

# --- 2. Core Utility Functions ---
log_action() {
    local action="$1"
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] [USER: $REAL_USER] $action" >> "$LOG_FILE"
}

detect_pkg_manager() {
    if command -v apt-get &>/dev/null; then
        export PKG_MGR="apt"
    elif command -v pacman &>/dev/null; then
        export PKG_MGR="pacman"
    else
        export PKG_MGR="unknown"
    fi
}

pause() {
    echo ""
    read -rp "Press [Enter] to continue..."
}

# Automatically detect package manager upon sourcing
detect_pkg_manager
