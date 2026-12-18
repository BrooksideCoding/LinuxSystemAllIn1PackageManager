#!/usr/bin/env bash
# Module [2, 2a, 2u]: Package List, Individual Settings & RBAC Manager

BASE_DIR="$(cd "$(dirname "$(realpath "$0")")/.." && pwd)"
source "$BASE_DIR/lib/common.sh"

BACKUP_MODULE="$BASE_DIR/modules/04_config_backup.sh"

user_role_manager() {
    while true; do
        clear
        echo "=========================================================================="
        echo " User-to-Role Assignment Manager (RBAC Groups)"
        echo "=========================================================================="
        for grp in pkg_admin pkg_dev pkg_guest; do
            local members
            members=$(getent group "$grp" | cut -d: -f4)
            printf "  %-12s : %s\n" "$grp" "${members:-<none>}"
        done
        echo "--------------------------------------------------------------------------"
        echo "1. Assign User to a Role (Add to Group)"
        echo "2. Revoke User from a Role (Remove from Group)"
        echo "3. List Standard Linux Users (UID >= 1000)"
        echo "4. Back to Package List"
        echo "--------------------------------------------------------------------------"
        read -rp "Select an option [1-4]: " uchoice

        case "$uchoice" in
            1|2)
                read -rp "Enter target Linux username: " target_user
                if [[ -z "$target_user" ]] || ! id "$target_user" &>/dev/null; then
                    echo "Error: User '$target_user' does not exist on this system."
                    pause
                    continue
                fi

                echo "Select Role Group:"
                echo "  1) pkg_admin (Admin)"
                echo "  2) pkg_dev   (Developer)"
                echo "  3) pkg_guest (Guest)"
                read -rp "Role [1-3]: " rsel

                local role_grp=""
                case "$rsel" in
                    1) role_grp="pkg_admin" ;;
                    2) role_grp="pkg_dev" ;;
                    3) role_grp="pkg_guest" ;;
                    *) echo "Invalid role selection." ; pause ; continue ;;
                esac

                if [[ "$uchoice" == "1" ]]; then
                    if usermod -aG "$role_grp" "$target_user"; then
                        echo "Added '$target_user' to '$role_grp'."
                        log_action "Assigned user '$target_user' to role '$role_grp'."
                    else
                        echo "Failed to add user to group."
                    fi
                else
                    if gpasswd -d "$target_user" "$role_grp" 2>/dev/null; then
                        echo "Removed '$target_user' from '$role_grp'."
                        log_action "Revoked user '$target_user' from role '$role_grp'."
                    else
                        echo "User '$target_user' is not a member of '$role_grp'."
                    fi
                fi
                pause
                ;;
            3)
                echo "Standard System Users:"
                awk -F: '$3 >= 1000 && $1 != "nobody" {printf "  %-20s (UID: %s)\n", $1, $3}' /etc/passwd
                pause
                ;;
            4) break ;;
            *) echo "Invalid option." ; sleep 1 ;;
        esac
    done
}

package_individual_settings() {
    read -rp "Enter exact package name to manage: " pkg
    [[ -z "$pkg" ]] && return

    while true; do
        clear
        echo "=========================================="
        echo " Individual Package Settings: $pkg"
        echo "=========================================="
        echo "1. Edit Role Permissions (Admin / Dev / Guest)"
        echo "2. Update This Package (with Auto-Backup)"
        echo "3. Cleanly Delete Package (with Auto-Backup)"
        echo "4. Back to Package List"
        echo "------------------------------------------"
        read -rp "Select an option [1-4]: " subchoice

        case "$subchoice" in
            1)
                if ! command -v setfacl &>/dev/null; then
                    echo "Error: 'acl' package is not installed. Install it to use role permissions."
                    pause
                    continue
                fi

                local bins=()
                if [[ "$PKG_MGR" == "apt" ]]; then
                    mapfile -t bins < <(dpkg -L "$pkg" 2>/dev/null | grep -E '^(/usr)?/s?bin/' || true)
                elif [[ "$PKG_MGR" == "pacman" ]]; then
                    mapfile -t bins < <(pacman -Ql "$pkg" 2>/dev/null | awk '{print $2}' | grep -E '^(/usr)?/s?bin/' || true)
                fi

                if [[ ${#bins[@]} -eq 0 ]]; then
                    echo "No executable binaries found for '$pkg'."
                    pause
                    continue
                fi

                echo "Found binaries: ${bins[*]}"
                echo "Select Role Access Level:"
                echo "  1) Admin Only (pkg_admin: r-x, others: ---)"
                echo "  2) Admin + Developer (pkg_admin & pkg_dev: r-x, pkg_guest: ---)"
                echo "  3) All Roles / Guest Allowed (pkg_admin, pkg_dev, pkg_guest: r-x)"
                read -rp "Choice [1-3]: " role_choice

                for bin in "${bins[@]}"; do
                    chmod 750 "$bin"
                    setfacl -b "$bin"
                    case "$role_choice" in
                        1)
                            setfacl -m g:pkg_admin:rx "$bin"
                            log_action "Set '$pkg' ($bin) permissions to ADMIN ONLY."
                            ;;
                        2)
                            setfacl -m g:pkg_admin:rx,g:pkg_dev:rx "$bin"
                            log_action "Set '$pkg' ($bin) permissions to ADMIN + DEV."
                            ;;
                        3)
                            chmod 755 "$bin"
                            setfacl -m g:pkg_admin:rx,g:pkg_dev:rx,g:pkg_guest:rx "$bin"
                            log_action "Set '$pkg' ($bin) permissions to ALL ROLES (GUEST)."
                            ;;
                        *) echo "Invalid choice." ;;
                    esac
                done
                echo "Permissions updated."
                pause
                ;;
            2)
                "$BACKUP_MODULE" --pkg "$pkg"
                echo "Upgrading '$pkg'..."
                if [[ "$PKG_MGR" == "apt" ]]; then
                    apt-get install --only-upgrade -y "$pkg"
                elif [[ "$PKG_MGR" == "pacman" ]]; then
                    pacman -S --noconfirm "$pkg"
                fi
                log_action "Upgraded individual package: $pkg"
                pause
                ;;
            3)
                read -rp "Are you sure you want to cleanly purge '$pkg'? (y/N): " confirm
                if [[ "$confirm" =~ ^[Yy]$ ]]; then
                    "$BACKUP_MODULE" --pkg "$pkg"
                    if [[ "$PKG_MGR" == "apt" ]]; then
                        apt-get purge -y "$pkg" && apt-get autoremove -y
                    elif [[ "$PKG_MGR" == "pacman" ]]; then
                        pacman -Rns --noconfirm "$pkg"
                    fi
                    log_action "Cleanly removed package: $pkg"
                    pause
                    break
                fi
                ;;
            4) break ;;
            *) echo "Invalid option." ; sleep 1 ;;
        esac
    done
}

# Main Package List Loop
while true; do
    clear
    echo "=========================================================================="
    echo " Installed Packages Overview (Showing top 25 - use search or manage below)"
    echo "=========================================================================="
    printf "%-25s %-18s %-15s %-12s\n" "PACKAGE" "VERSION" "INSTALL DATE" "UPDATE?"
    echo "--------------------------------------------------------------------------"

    if [[ "$PKG_MGR" == "apt" ]]; then
        upgradable=$(apt list --upgradable 2>/dev/null | cut -d'/' -f1 || true)
        pkg_lines=()
        mapfile -t pkg_lines < <(dpkg-query -W -f='${Package}\t${Version}\n')

        for line in "${pkg_lines[@]:0:25}"; do
            IFS=$'\t' read -r pkg ver <<< "$line"
            idate="System/Old"
            if [[ -f /var/log/dpkg.log ]]; then
                found_date=$(grep " install ${pkg}:" /var/log/dpkg.log 2>/dev/null | tail -n 1 | awk '{print $1}' || true)
                [[ -n "$found_date" ]] && idate="$found_date"
            fi

            status="No"
            if echo "$upgradable" | grep -qx "$pkg"; then
                status="AVAILABLE"
            fi
            printf "%-25s %-18s %-15s %-12s\n" "${pkg:0:24}" "${ver:0:17}" "$idate" "$status"
        done
    elif [[ "$PKG_MGR" == "pacman" ]]; then
        upgradable=$(pacman -Qu 2>/dev/null | awk '{print $1}' || true)
        pkg_lines=()
        mapfile -t pkg_lines < <(pacman -Q)

        for line in "${pkg_lines[@]:0:25}"; do
            read -r pkg ver <<< "$line"
            idate=$(pacman -Qi "$pkg" 2>/dev/null | awk -F': ' '/Install Date/ {print $2}' | cut -d' ' -f1-3 || true)
            [[ -z "$idate" ]] && idate="Unknown"
            status="No"
            if echo "$upgradable" | grep -qx "$pkg"; then
                status="AVAILABLE"
            fi
            printf "%-25s %-18s %-15s %-12s\n" "${pkg:0:24}" "${ver:0:17}" "${idate:0:14}" "$status"
        done
    fi

    echo "--------------------------------------------------------------------------"
    echo "a. Individual Package Settings (Permissions, Update, Delete)"
    echo "u. User-to-Role Assignment Manager (pkg_admin / pkg_dev / pkg_guest)"
    echo "s. Search for a specific package"
    echo "b. Back to Main Menu"
    read -rp "Select an option: " choice

    case "$choice" in
        a|A) package_individual_settings ;;
        u|U) user_role_manager ;;
        s|S)
            read -rp "Enter package search keyword: " kw
            if [[ -n "$kw" ]]; then
                if [[ "$PKG_MGR" == "apt" ]]; then
                    dpkg-query -W -f='${Package}\t${Version}\n' | grep -i -- "$kw" || echo "No matching packages found."
                elif [[ "$PKG_MGR" == "pacman" ]]; then
                    pacman -Q | grep -i -- "$kw" || echo "No matching packages found."
                fi
            fi
            pause
            ;;
        b|B) break ;;
        *) echo "Invalid choice." ; sleep 1 ;;
    esac
done
