#!/bin/bash
# central_inventory_macos.sh
# Collect OS & usage signals into a single TXT line (tab-separated)

OUT="/var/tmp/signull_inventory.txt"
HEADER="ComputerName\tOSName\tOSVersion\tOSBuild\tOSInstallDate\tLastBoot\tCurrentUser\tLastInteractiveLogon"

mkdir -p /var/tmp

to_iso() {
  # expects a date string parsable by 'date'
  if [ -z "$1" ]; then echo ""; return; fi
  TS=$(date -j -f "%a %b %e %T %Z %Y" "$1" "+%Y-%m-%dT%H:%M:%S%z" 2>/dev/null)
  if [ -z "$TS" ]; then
    # try generic
    TS=$(date -j -f "%Y-%m-%d %H:%M:%S %z" "$1" "+%Y-%m-%dT%H:%M:%S%z" 2>/dev/null)
  fi
  echo "$TS"
}

CNAME=$(scutil --get ComputerName 2>/dev/null || hostname)
OSNAME="macOS"
OSVER=$(sw_vers -productVersion)
OSBUILD=$(sw_vers -buildVersion)

# macOS doesn't expose install date reliably; leave blank
OSINSTALL=""

# Last boot
LASTBOOT_RAW=$(who -b | awk '{print $3" "$4" "$5" "$6" "$7}')
LASTBOOT=$(to_iso "$LASTBOOT_RAW")

# Current console user
CURR=$(stat -f '%Su' /dev/console 2>/dev/null)

# Best-effort last interactive logon (parse 'last' excluding reboots)
LASTLOG=""
if command -v last >/dev/null 2>&1; then
  LASTLOG_RAW=$(last | egrep -v 'reboot|shutdown|wtmp' | head -n 1 | awk '{print $4" "$5" "$6" "$7" "$8}')
  # 'last' format varies; leave as raw if conversion fails
  LASTLOG="$LASTLOG_RAW"
fi

LINE="${CNAME}\t${OSNAME}\t${OSVER}\t${OSBUILD}\t${OSINSTALL}\t${LASTBOOT}\t${CURR}\t${LASTLOG}"

if [ ! -f "$OUT" ]; then
  printf "%b\n" "$HEADER" > "$OUT"
fi
printf "%b\n" "$LINE" >> "$OUT"

echo "Wrote: $OUT"
