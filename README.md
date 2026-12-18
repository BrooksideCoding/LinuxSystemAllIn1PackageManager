# All-in-One Linux Package and Resource Manager

## Directory Layout and functions
- `syspkg.sh` — Main entry point & interactive menu router
- `lib/common.sh` — Shared environment variables, root privilege check, RBAC group setup, logging, and package manager detection
- `modules/01_update_db.sh` — Package database updater (`apt`, `pacman`, `flatpak`, `snap`)
- `modules/02_pkg_manager.sh` — Installed package viewer, individual package ACLs/updates/purges, and RBAC group manager
- `modules/03_sys_upgrade.sh` — Full system upgrade with pre-upgrade `/etc` snapshot & daily cron scheduler
- `modules/04_config_backup.sh` — Configuration backup, rollback, and age/count-based retention manager (also callable via `--pkg <name>`)
- `modules/05_process_mgr.sh` — Top CPU process viewer & systemd restart / signal termination
- `modules/06_vuln_scan.sh` — Trivy OS vulnerability scanner
- `modules/07_audit_logs.sh` — Audit log viewer, search, and filtering

## Prerequisites

Before running the script, ensure your environment meets the following requirements:

### 1. Operating System & Shell
- **OS:** Any Debian/Ubuntu-based (`apt`) or Arch-based (`pacman`) Linux distribution
- **Shell:** **Bash 4.0+** (required for `mapfile` and associative/indexed array slicing)
- **Privileges:** Root or `sudo` access (`EUID=0` is enforced on launch)

### 2. Core System Utilities (Pre-installed on most distributions)
- `coreutils`, `findutils`, `grep`, `gawk`, `tar`, `gzip`, `procps` (`ps`), `systemd` (`systemctl`), and `cron`
- `passwd` / `shadow` (`useradd`, `usermod`, `gpasswd`, `getent`) for RBAC group management

### 3. Optional Feature Dependencies
Install these packages if you plan to use role-based binary permissions, vulnerability scanning, or secondary package ecosystems:

| Feature | Required Package | Debian / Ubuntu Install | Arch Linux Install |
| :--- | :--- | :--- | :--- |
| **RBAC Binary Permissions** | `acl` (`setfacl`) | `sudo apt install acl` | `sudo pacman -S acl` |
| **Vulnerability Scanning** | `trivy` | [Trivy Installation Guide](https://trivy.dev/docs/latest/getting-started/installation/) | `sudo pacman -S trivy` |
| **Flatpak Metadata/Updates** | `flatpak` | `sudo apt install flatpak` | `sudo pacman -S flatpak` |
| **Snap Metadata/Updates** | `snapd` | `sudo apt install snapd` | `yay -S snapd` |


## How to run BASH script
```bash
unzip syspkg_manager.zip
cd syspkg_manager
chmod +x syspkg.sh modules/*.sh
sudo ./syspkg.sh
```
