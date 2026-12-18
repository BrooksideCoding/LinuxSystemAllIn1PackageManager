#!/usr/bin/env bash
# Module [5, 5a]: Process Viewer & Process Control

BASE_DIR="$(cd "$(dirname "$(realpath "$0")")/.." && pwd)"
source "$BASE_DIR/lib/common.sh"

while true; do
    clear
    echo "=========================================================================="
    echo " Linux Process Viewer (Top 20 by CPU Usage)"
    echo "=========================================================================="
    ps -eo pid,user,%cpu,%mem,comm --sort=-%cpu | head -n 21 || true
    echo "--------------------------------------------------------------------------"
    echo "a. Individual Process Settings (Restart / Kill)"
    echo "r. Refresh List"
    echo "b. Back to Main Menu"
    read -rp "Select an option: " choice

    case "$choice" in
        a|A)
            read -rp "Enter target PID: " target_pid
            if ! [[ "$target_pid" =~ ^[0-9]+$ ]] || ! kill -0 "$target_pid" 2>/dev/null; then
                echo "Invalid or non-existent PID."
                pause
                continue
            fi

            proc_name=$(ps -p "$target_pid" -o comm=)
            echo "Managing PID $target_pid ($proc_name):"
            echo "  1) Restart Associated Systemd Service"
            echo "  2) Graceful Terminate (SIGTERM / kill -15)"
            echo "  3) Force Kill (SIGKILL / kill -9)"
            read -rp "Action [1-3]: " p_act

            case "$p_act" in
                1)
                    unit=$(systemctl status "$target_pid" 2>/dev/null | head -n 1 | awk '{print $2}' || true)
                    if [[ -n "$unit" && "$unit" == *.service ]]; then
                        systemctl restart "$unit"
                        echo "Restarted service: $unit"
                        log_action "Restarted service '$unit' (PID $target_pid)."
                    else
                        echo "PID $target_pid is not managed by a standalone systemd service."
                    fi
                    ;;
                2)
                    kill -15 "$target_pid"
                    echo "Sent SIGTERM to PID $target_pid."
                    log_action "Sent SIGTERM to PID $target_pid ($proc_name)."
                    ;;
                3)
                    kill -9 "$target_pid"
                    echo "Sent SIGKILL to PID $target_pid."
                    log_action "Sent SIGKILL to PID $target_pid ($proc_name)."
                    ;;
                *) echo "Cancelled." ;;
            esac
            pause
            ;;
        r|R) continue ;;
        b|B) break ;;
        *) echo "Invalid choice." ; sleep 1 ;;
    esac
done
