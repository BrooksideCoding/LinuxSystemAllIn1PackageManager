#!/usr/bin/env bash
# Module [4]: Configuration Backup, Rollback & Retention Manager

BASE_DIR="$(cd "$(dirname "$(realpath "$0")")/.." && pwd)"
source "$BASE_DIR/lib/common.sh"

backup_package_config() {
    local pkg="${1:-}"
    if [[ -z "$pkg" ]]; then
        read -rp "Enter package name to back up configs for: " pkg
    fi

    [[ -z "$pkg" ]] && return

    local timestamp
    timestamp=$(date '+%Y%m%d_%H%M%S')
    local archive="$BACKUP_DIR/${pkg}_config_${timestamp}.tar.gz"
    local files_to_backup=()

    echo "Searching for configuration files belonging to '$pkg'..."

    if [[ "$PKG_MGR" == "apt" ]] && [[ -f "/var/lib/dpkg/info/${pkg}.conffiles" ]]; then
        mapfile -t files_to_backup < "/var/lib/dpkg/info/${pkg}.conffiles"
    elif [[ "$PKG_MGR" == "pacman" ]]; then
        mapfile -t files_to_backup < <(pacman -Qii "$pkg" 2>/dev/null | awk '/^MODIFIED|^UNMODIFIED/ {print $2}' || true)
    fi

    if [[ ${#files_to_backup[@]} -eq 0 ]]; then
        mapfile -t files_to_backup < <(find /etc -maxdepth 2 -iname "*${pkg}*" 2>/dev/null || true)
    fi

    if [[ ${#files_to_backup[@]} -eq 0 ]]; then
        echo "No configuration files found in /etc for '$pkg'."
        log_action "Backup skipped for $pkg (no config files found)."
    else
        tar -czpf "$archive" "${files_to_backup[@]}" 2>/dev/null
        echo "Backup saved to: $archive"
        log_action "Backed up configuration for '$pkg' to $archive"
    fi
}

restore_package_config() {
    clear
    echo "=========================================================================="
    echo " Configuration Restore (Rollback to /etc)"
    echo "=========================================================================="

    local archives=()
    mapfile -t archives < <(ls -1t "$BACKUP_DIR"/*.tar.gz 2>/dev/null || true)

    if [[ ${#archives[@]} -eq 0 ]]; then
        echo "No backup archives found in $BACKUP_DIR."
        pause
        return
    fi

    echo "Available Backup Archives (Newest First):"
    echo "--------------------------------------------------------------------------"
    local i=1
    for arch in "${archives[@]}"; do
        local fname size mtime
        fname=$(basename "$arch")
        size=$(du -h "$arch" | awk '{print $1}')
        mtime=$(date -r "$arch" '+%Y-%m-%d %H:%M:%S')
        printf "%2d) %-42s [%6s] (%s)\n" "$i" "$fname" "$size" "$mtime"
        ((i++))
    done
    echo " 0) Cancel and Return"
    echo "--------------------------------------------------------------------------"
    read -rp "Select an archive number to inspect & restore: " sel

    if ! [[ "$sel" =~ ^[0-9]+$ ]] || [[ "$sel" -eq 0 ]]; then
        return
    fi

    local idx=$((sel - 1))
    if [[ "$idx" -lt 0 ]] || [[ "$idx" -ge ${#archives[@]} ]]; then
        echo "Invalid archive selection."
        pause
        return
    fi

    local target_archive="${archives[$idx]}"
    echo ""
    echo "Contents of $(basename "$target_archive"):"
    echo "--------------------------------------------------------------------------"
    tar -tzf "$target_archive" | head -n 25 || true
    local total_files
    total_files=$(tar -tzf "$target_archive" | wc -l)
    if [[ "$total_files" -gt 25 ]]; then
        echo "... and $((total_files - 25)) more files."
    fi
    echo "--------------------------------------------------------------------------"
    read -rp "Restore these files to /etc? A safety backup of /etc will be taken first. (y/N): " confirm

    if [[ "$confirm" =~ ^[Yy]$ ]]; then
        local safety_snap="$BACKUP_DIR/pre_restore_snapshot_$(date '+%Y%m%d_%H%M%S').tar.gz"
        echo "Creating pre-restore safety snapshot of /etc..."
        tar -czpf "$safety_snap" /etc 2>/dev/null
        log_action "Created pre-restore safety snapshot: $safety_snap"

        echo "Extracting $(basename "$target_archive") to / ..."
        if tar -xzpf "$target_archive" -C /; then
            echo "Rollback complete! Permissions and ownership preserved."
            log_action "Restored configuration archive $(basename "$target_archive") to /etc."
        else
            echo "Error occurred during extraction."
            log_action "Failed restoring configuration archive $(basename "$target_archive")."
        fi
    else
        echo "Restore cancelled."
    fi
    pause
}

cleanup_backup_retention() {
    while true; do
        clear
        echo "=========================================================================="
        echo " Backup Retention Cleanup ($BACKUP_DIR)"
        echo "=========================================================================="
        local total_count total_size
        total_count=$(find "$BACKUP_DIR" -maxdepth 1 -name "*.tar.gz" 2>/dev/null | wc -l)
        total_size=$(du -sh "$BACKUP_DIR" 2>/dev/null | awk '{print $1}')
        echo "Current Archives: $total_count | Total Storage Used: ${total_size:-0B}"
        echo "Automated Cron:   $( [[ -f "$RETENTION_CRON_FILE" ]] && cat "$RETENTION_CRON_FILE" || echo "Not configured" )"
        echo "--------------------------------------------------------------------------"
        echo "1. Purge Archives Older Than X Days (Age-Based)"
        echo "2. Keep Only the N Most Recent Archives (Count-Based)"
        echo "3. Configure Automated Daily Retention Cron Job"
        echo "4. Remove Automated Retention Cron Job"
        echo "5. Back to Configuration Backup Menu"
        echo "--------------------------------------------------------------------------"
        read -rp "Select an option [1-5]: " rchoice

        case "$rchoice" in
            1)
                read -rp "Delete backup archives older than how many days? (e.g., 30): " days
                if ! [[ "$days" =~ ^[0-9]+$ ]]; then
                    echo "Invalid number of days."
                    pause
                    continue
                fi

                local old_files=()
                mapfile -t old_files < <(find "$BACKUP_DIR" -maxdepth 1 -name "*.tar.gz" -mtime +"$days" 2>/dev/null || true)

                if [[ ${#old_files[@]} -eq 0 ]]; then
                    echo "No archives older than $days days found."
                else
                    echo "Found ${#old_files[@]} archive(s) older than $days days:"
                    for f in "${old_files[@]}"; do echo "  - $(basename "$f")"; done
                    read -rp "Permanently delete these ${#old_files[@]} file(s)? (y/N): " confirm
                    if [[ "$confirm" =~ ^[Yy]$ ]]; then
                        rm -f "${old_files[@]}"
                        echo "Deleted ${#old_files[@]} archive(s)."
                        log_action "Purged ${#old_files[@]} backup archives older than $days days."
                    else
                        echo "Cleanup cancelled."
                    fi
                fi
                pause
                ;;
            2)
                read -rp "How many most recent archives do you want to keep? (e.g., 5): " keep_n
                if ! [[ "$keep_n" =~ ^[0-9]+$ ]]; then
                    echo "Invalid count."
                    pause
                    continue
                fi

                local all_files=()
                mapfile -t all_files < <(ls -1t "$BACKUP_DIR"/*.tar.gz 2>/dev/null || true)
                local count=${#all_files[@]}

                if [[ "$count" -le "$keep_n" ]]; then
                    echo "Only $count archive(s) exist (within retention limit of $keep_n). Nothing to delete."
                else
                    local to_delete=("${all_files[@]:$keep_n}")
                    echo "Found ${#to_delete[@]} older archive(s) exceeding the limit of $keep_n:"
                    for f in "${to_delete[@]}"; do echo "  - $(basename "$f")"; done
                    read -rp "Permanently delete these ${#to_delete[@]} file(s)? (y/N): " confirm
                    if [[ "$confirm" =~ ^[Yy]$ ]]; then
                        rm -f "${to_delete[@]}"
                        echo "Deleted ${#to_delete[@]} archive(s)."
                        log_action "Purged ${#to_delete[@]} backup archives (kept $keep_n most recent)."
                    else
                        echo "Cleanup cancelled."
                    fi
                fi
                pause
                ;;
            3)
                echo "Choose Automated Retention Policy:"
                echo "  1) Age-based: Delete archives older than X days"
                echo "  2) Count-based: Keep only N most recent archives"
                read -rp "Policy [1-2]: " pol

                if [[ "$pol" == "1" ]]; then
                    read -rp "Max age in days (e.g., 30): " max_days
                    if [[ "$max_days" =~ ^[0-9]+$ ]]; then
                        echo "0 3 * * * root find $BACKUP_DIR -maxdepth 1 -name '*.tar.gz' -mtime +$max_days -delete && echo \"[\$(date '+\\%Y-\\%m-\\%d \\%H:\\%M:\\%S')] [USER: cron] Automated retention purged backups >${max_days}d\" >> $LOG_FILE" > "$RETENTION_CRON_FILE"
                        chmod 644 "$RETENTION_CRON_FILE"
                        echo "Daily age-based retention scheduled at 03:00 AM (>${max_days} days)."
                        log_action "Configured daily backup retention cron: >${max_days} days."
                    else
                        echo "Invalid number."
                    fi
                elif [[ "$pol" == "2" ]]; then
                    read -rp "Number of recent archives to keep (e.g., 10): " max_keep
                    if [[ "$max_keep" =~ ^[0-9]+$ ]]; then
                        local tail_start=$((max_keep + 1))
                        echo "0 3 * * * root ls -1t $BACKUP_DIR/*.tar.gz 2>/dev/null | tail -n +$tail_start | xargs -r rm -f && echo \"[\$(date '+\\%Y-\\%m-\\%d \\%H:\\%M:\\%S')] [USER: cron] Automated retention kept $max_keep most recent backups\" >> $LOG_FILE" > "$RETENTION_CRON_FILE"
                        chmod 644 "$RETENTION_CRON_FILE"
                        echo "Daily count-based retention scheduled at 03:00 AM (keep $max_keep)."
                        log_action "Configured daily backup retention cron: keep $max_keep most recent."
                    else
                        echo "Invalid number."
                    fi
                else
                    echo "Invalid selection."
                fi
                pause
                ;;
            4)
                if [[ -f "$RETENTION_CRON_FILE" ]]; then
                    rm -f "$RETENTION_CRON_FILE"
                    echo "Automated retention cron job removed."
                    log_action "Removed automated backup retention cron job."
                else
                    echo "No automated retention cron job is currently active."
                fi
                pause
                ;;
            5) break ;;
            *) echo "Invalid option." ; sleep 1 ;;
        esac
    done
}

# Handle direct CLI calls from other modules (e.g. ./04_config_backup.sh --pkg nginx)
if [[ "${1:-}" == "--pkg" && -n "${2:-}" ]]; then
    backup_package_config "$2"
    exit 0
fi

# Interactive Menu Loop
while true; do
    clear
    echo "=========================================="
    echo " Configuration Backup & Rollback (/etc)"
    echo "=========================================="
    echo "1. Create Package Configuration Backup"
    echo "2. Restore Configuration from Backup (Rollback)"
    echo "3. Backup Retention Cleanup (Purge Old Archives)"
    echo "4. Back to Main Menu"
    echo "------------------------------------------"
    read -rp "Select an option [1-4]: " bchoice

    case "$bchoice" in
        1) backup_package_config "" ; pause ;;
        2) restore_package_config ;;
        3) cleanup_backup_retention ;;
        4) break ;;
        *) echo "Invalid option." ; sleep 1 ;;
    esac
done
