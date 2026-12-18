#!/usr/bin/env bash
# Module [3, 3a]: Install All Updates & Scheduled Maintenance

BASE_DIR="$(cd "$(dirname "$(realpath "$0")")/.." && pwd)"
source "$BASE_DIR/lib/common.sh"

while true; do
    clear
    echo "=========================================="
    echo " System Updates & Scheduled Maintenance"
    echo "=========================================="
    echo "1. Run Full System Upgrade Now"
    echo "a. Configure Scheduled Daily Maintenance"
    echo "b. Back to Main Menu"
    echo "------------------------------------------"
    read -rp "Select an option: " choice

    case "$choice" in
        1)
            echo "Backing up /etc snapshot before full upgrade..."
            tar -czpf "$BACKUP_DIR/full_etc_backup_$(date '+%Y%m%d_%H%M%S').tar.gz" /etc 2>/dev/null
            log_action "Created full /etc backup before system upgrade."

            if [[ "$PKG_MGR" == "apt" ]]; then
                DEBIAN_FRONTEND=noninteractive apt-get update && DEBIAN_FRONTEND=noninteractive apt-get upgrade -y
            elif [[ "$PKG_MGR" == "pacman" ]]; then
                pacman -Syu --noconfirm
            fi

            command -v flatpak &>/dev/null && flatpak update -y
            command -v snap &>/dev/null && snap refresh

            log_action "Completed full system upgrade."
            pause
            ;;
        a|A)
            echo "Current Schedule:"
            [[ -f "$CRON_FILE" ]] && cat "$CRON_FILE" || echo "None configured."
            echo ""
            read -rp "Enter Hour (0-23) for daily automatic updates: " hr
            read -rp "Enter Minute (0-59): " min

            if [[ "$hr" =~ ^[0-9]+$ ]] && [ "$hr" -ge 0 ] && [ "$hr" -le 23 ] && \
               [[ "$min" =~ ^[0-9]+$ ]] && [ "$min" -ge 0 ] && [ "$min" -le 59 ]; then
                if [[ "$PKG_MGR" == "apt" ]]; then
                    echo "$min $hr * * * root DEBIAN_FRONTEND=noninteractive apt-get update && apt-get upgrade -y >> $LOG_FILE 2>&1" > "$CRON_FILE"
                elif [[ "$PKG_MGR" == "pacman" ]]; then
                    echo "$min $hr * * * root pacman -Syu --noconfirm >> $LOG_FILE 2>&1" > "$CRON_FILE"
                fi
                chmod 644 "$CRON_FILE"
                echo "Scheduled daily updates for $(printf '%02d:%02d' "$hr" "$min")."
                log_action "Scheduled daily updates at $(printf '%02d:%02d' "$hr" "$min")."
            else
                echo "Invalid time format."
            fi
            pause
            ;;
        b|B) break ;;
        *) echo "Invalid option." ; sleep 1 ;;
    esac
done
