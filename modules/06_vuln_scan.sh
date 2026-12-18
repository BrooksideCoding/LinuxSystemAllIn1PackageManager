#!/usr/bin/env bash
# Module [6]: Vulnerability Scanning (Trivy)

BASE_DIR="$(cd "$(dirname "$(realpath "$0")")/.." && pwd)"
source "$BASE_DIR/lib/common.sh"

clear
echo "=========================================="
echo " Package Vulnerability Scanner (Trivy)"
echo "=========================================="
log_action "Initiated vulnerability scan."

if command -v trivy &>/dev/null; then
    echo "Running Trivy scan for HIGH and CRITICAL OS vulnerabilities..."
    trivy rootfs --scanners vuln --severity HIGH,CRITICAL /
    log_action "Completed Trivy vulnerability scan."
else
    echo "Trivy is not installed on this system."
    echo "To enable scanning, install Trivy: https://aquasecurity.github.io/trivy/"
    log_action "Vulnerability scan failed: Trivy not installed."
fi
pause
