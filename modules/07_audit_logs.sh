#!/usr/bin/env bash
# Module [7]: Audit Logs & Search

BASE_DIR="$(cd "$(dirname "$(realpath "$0")")/.." && pwd)"
source "$BASE_DIR/lib/common.sh"

while true; do
    clear
    echo "=========================================================================="
    echo " Audit Logs & Search ($LOG_FILE)"
    echo "=========================================================================="
    total_entries=$(wc -l < "$LOG_FILE" 2>/dev/null || echo 0)
    echo "Total Recorded Audit Entries: $total_entries"
    echo "--------------------------------------------------------------------------"
    echo "1. View Recent Audit Log Entries (Last 30)"
    echo "2. Filter Logs by Username"
    echo "3. Filter Logs by Date (YYYY-MM-DD)"
    echo "4. Search Logs by Keyword (e.g., Upgraded, Restored, Purged, cron)"
    echo "5. Open Interactive Shell in Log Folder"
    echo "6. Back to Main Menu"
    echo "--------------------------------------------------------------------------"
    read -rp "Select an option [1-6]: " lchoice

    case "$lchoice" in
        1)
            echo "--- Last 30 Log Entries ---"
            tail -n 30 "$LOG_FILE"
            pause
            ;;
        2)
            read -rp "Enter username to filter by (e.g., root, cron, $REAL_USER): " f_user
            if [[ -n "$f_user" ]]; then
                echo "--- Matching Entries for User: $f_user ---"
                grep -i "\[USER: $f_user\]" "$LOG_FILE" || echo "No entries found for user '$f_user'."
            fi
            pause
            ;;
        3)
            read -rp "Enter date prefix (YYYY-MM-DD, e.g., $(date '+%Y-%m-%d')): " f_date
            if [[ -n "$f_date" ]]; then
                echo "--- Matching Entries for Date: $f_date ---"
                grep "^\[$f_date" "$LOG_FILE" || echo "No entries found for date '$f_date'."
            fi
            pause
            ;;
        4)
            read -rp "Enter search keyword: " f_kw
            if [[ -n "$f_kw" ]]; then
                echo "--- Matching Entries for Keyword: '$f_kw' ---"
                grep -i -- "$f_kw" "$LOG_FILE" || echo "No entries matching '$f_kw'."
            fi
            pause
            ;;
        5)
            echo "Opening subshell in $LOG_DIR (type 'exit' to return to script)..."
            log_action "Opened interactive shell in log directory."
            (cd "$LOG_DIR" && bash)
            ;;
        6) break ;;
        *) echo "Invalid option." ; sleep 1 ;;
    esac
done
