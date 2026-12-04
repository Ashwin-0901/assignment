#!/bin/bash
# monitor.sh - EC2 instance monitoring script
# Reports: running services, CPU usage, memory usage, disk usage.
# Usage: ./monitor.sh
#        ./monitor.sh >> monitor_logs.txt

set -u

LINE="=============================================================="

section() {
    echo
    echo "$LINE"
    echo "  $1"
    echo "$LINE"
}

echo "$LINE"
echo "  EC2 MONITORING REPORT"
echo "$LINE"
printf "  %-12s : %s\n" "Timestamp" "$(date '+%Y-%m-%d %H:%M:%S %Z')"
printf "  %-12s : %s\n" "Hostname"  "$(hostname)"
printf "  %-12s : %s\n" "Uptime"    "$(uptime -p)"

# ---------------- Services ----------------
section "RUNNING SERVICES"
if command -v systemctl >/dev/null 2>&1; then
    running_count=$(systemctl list-units --type=service --state=running --no-legend --no-pager | wc -l)
    echo "  Total running services: $running_count"
    echo
    echo "  Top 10 (by name):"
    systemctl list-units --type=service --state=running --no-legend --no-pager \
        | awk '{printf "    - %s\n", $1}' | head -n 10
else
    echo "  systemctl not available on this system."
fi

# ---------------- CPU ----------------
section "CPU USAGE"
cpu_idle=$(top -bn1 | awk '/Cpu\(s\)/ {for (i = 1; i <= NF; i++) if ($i ~ /^id,?$/) print $(i-1)}')
if [ -n "${cpu_idle:-}" ]; then
    cpu_used=$(awk -v idle="$cpu_idle" 'BEGIN {printf "%.1f", 100 - idle}')
    printf "  %-12s : %s%%\n" "Used" "$cpu_used"
    printf "  %-12s : %s%%\n" "Idle" "$cpu_idle"
else
    echo "  Could not determine CPU usage."
fi
printf "  %-12s : %s\n" "Load average" "$(cut -d' ' -f1-3 /proc/loadavg)"
printf "  %-12s : %s\n" "CPU cores" "$(nproc)"

# ---------------- Memory ----------------
section "MEMORY USAGE"
free -m | awk '/^Mem:/ {
    printf "  %-12s : %d MB\n", "Total", $2
    printf "  %-12s : %d MB (%.1f%%)\n", "Used", $3, $3 * 100 / $2
    printf "  %-12s : %d MB\n", "Available", $7
}'

# ---------------- Disk ----------------
section "DISK USAGE (/)"
df -h / | awk 'NR == 2 {
    printf "  %-12s : %s\n", "Size", $2
    printf "  %-12s : %s\n", "Used", $3
    printf "  %-12s : %s\n", "Available", $4
    printf "  %-12s : %s\n", "Use%", $5
}'

echo
echo "$LINE"
echo "  END OF REPORT"
echo "$LINE"
echo

exit 0
