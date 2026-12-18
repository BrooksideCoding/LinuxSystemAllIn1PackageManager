#!/usr/bin/env bash
# ==============================================================================
# SysPkg Manager - Main Entry Point
# Version: 1.1 (Modular)
# ==============================================================================

BASE_DIR="$(cd "$(dirname "$(realpath "$0")")" && pwd)"
source "$BASE_DIR/lib/common.sh"

MODULES_DIR="$BASE_DIR/modules"

log_action "Launched SysPkg Manager (Detected primary manager: $PKG_MGR)."

while true; do
    clear
    echo "=========================================="
    echo "   SysPkg - Linux Admin Package Manager   "
    echo "   Primary Manager: ${PKG_MGR^^} | User: $REAL_USER"
    echo "=========================================="
    echo "1. Update Linux Package Database"
    echo "2. Package List (View, Roles, Update, Delete)"
    echo "3. Install All Updates (and Scheduled Maintenance)"
    echo "4. Configuration Backup, Rollback & Retention"
    echo "5. Process Viewer (Linux Task Manager)"
    echo "6. Vulnerability Scanning (Trivy)"
    echo "7. Show Logs (Audit Trail & Search)"
    echo "8. Exit"
    echo "=========================================="
    read -rp "Enter your choice [1-8]: " main_choice

    case "$main_choice" in
        1) "$MODULES_DIR/01_update_db.sh" ;;
        2) "$MODULES_DIR/02_pkg_manager.sh" ;;
        3) "$MODULES_DIR/03_sys_upgrade.sh" ;;
        4) "$MODULES_DIR/04_config_backup.sh" ;;
        5) "$MODULES_DIR/05_process_mgr.sh" ;;
        6) "$MODULES_DIR/06_vuln_scan.sh" ;;
        7) "$MODULES_DIR/07_audit_logs.sh" ;;
        8)
            log_action "Exited SysPkg Manager."
            echo "Exiting SysPkg Manager. Goodbye!"
            exit 0
            ;;
        *)
            echo "Invalid option. Please choose 1-8."
            sleep 1
            ;;
    esac
done
