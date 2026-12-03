#!/usr/bin/env bash

log_dir="$HOME/Documents/incident_collector/logs"
mkdir -p "$log_dir"

timestamp=$(printf '%(%Y-%m-%d_%H-%M-%S)T' -1)

log_file="$log_dir/${timestamp}_temperature.log"
log_deja_ecrit=0

echo "<6>starting CPU temperature logging to $log_file."

print_record() {
    printf '%(%F %T)T %s\n' -1 "$1" >> "$log_file"
}

stop_log() {
  if [[ $log_deja_ecrit -eq 0 ]]; then
    log_deja_ecrit=1
    print_record "--- stop"
    echo "<6>Stopping CPU temperature logging"
  fi
}

trap 'stop_log; exit 0' INT TERM

print_record "--- start"
while true; do
  sensors | awk '/Tctl/ { gsub(/[[:space:]]+/, " "); print strftime("%F %T", systime()), $0 }' >> "$log_file"
  sleep 10
done
