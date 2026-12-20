#!/bin/sh
# One sample per refresh, no daemon or shared cache. Fields are optional.
export LC_ALL=C
case $(uname -s) in
  Darwin)
    cpu=$(iostat -c 2 disk0 2>/dev/null | awk 'END {if (NF >= 9 && $6 ~ /^[0-9]+$/) print 100-$6}')
    battery=$(pmset -g batt | awk 'match($0, /[0-9]+%/) {print substr($0,RSTART,RLENGTH-1);exit}')
    ;;
  Linux)
    cpu=$({ head -1 /proc/stat; sleep 1; head -1 /proc/stat; } | awk '
      { t=$2+$3+$4+$5+$6+$7+$8+$9; idle=$5+$6 }
      NR==1 { start=t; rest=idle }
      END { if (t>start) printf "%.0f", 100*(1-(idle-rest)/(t-start)) }')
    for file in /sys/class/power_supply/BAT*/capacity; do
      if [ -r "$file" ]; then read -r battery < "$file"; break; fi
    done
    ;;
esac
printf '%s|%s\n' "$cpu" "$battery"
