#!/usr/bin/env bash

log_file="$HOME/stab/temperature.log"
log_deja_ecrit=0

echo "Temperature logging in : $log_file."
echo "Press ctl + c to stop."

print_record() {
    printf '%(%F %T)T %s\n' -1 "$1" >> "$log_file"
}

stop_log() {
  if [[ $log_deja_ecrit -eq 0 ]]; then
    log_deja_ecrit=1
    print_record "--- stop"
    echo ""
    echo "Arrêt enregistré dans $log_file."
  fi
}

trap 'stop_log; exit 0' INT TERM

print_record "--- start"
while true; do
  sensors | awk '/Tctl/ { gsub(/[[:space:]]+/, " "); print strftime("%F %T", systime()), $0 }' >> "$log_file"
  sleep 10
done
