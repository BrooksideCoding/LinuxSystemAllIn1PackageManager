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

## How to install BASH script
```bash
unzip syspkg_manager.zip
cd syspkg_manager
chmod +x syspkg.sh modules/*.sh
sudo ./syspkg.sh
```
