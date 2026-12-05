#!/usr/bin/env bash
#
# Historique des sessions de la machine d'après /var/log/wtmp et /var/log/wtmp.1
# (les wtmp plus anciens, .2.gz etc., ne sont pas lus : l'historique peut être tronqué).
#
# Une ligne par session :
#   début | version noyau | fin | durée
#
# Session normale : reboot suivi d'un shutdown ; durée = shutdown - boot.
#
# Anomalies (signalées par "not recorded" / "before log" / "unknown", et par la couleur) :
#   - reboot -> reboot (aucun shutdown entre les deux)        [jaune]
#       fin "not recorded", durée = "<= écart entre les deux reboot".
#   - shutdown -> shutdown (aucun reboot entre les deux)      [magenta]
#       début "not recorded", noyau "unknown", durée = "<= écart entre les deux shutdown".
#   - shutdown en tout début de log (aucun reboot connu avant) [cyan]
#       début "before log" : wtmp tronqué par rotation, ou reboot perdu. Durée "unknown".
#   Les durées préfixées par "<=" sont des bornes supérieures, pas des mesures.
#
# Limites connues :
#   - Si l'horloge n'est pas synchronisée au boot, l'horodatage du reboot peut être faux
#     (durées absurdes ou négatives).
#   - "ongoing" suppose que le dernier reboot est la session courante.
#
# Options :
#   --tz=ZONE            local (défaut), utc, ou un nom de zone (Europe/Paris, CET...)
#   --color[=MODE]       auto (défaut), always, never
#   -h, --help
#
# Dépendances : utmpdump (util-linux), awk avec strftime (gawk). Le fuseau est appliqué
# via la variable TZ ; la conversion ISO 8601 -> epoch est faite en awk (Howard Hinnant).
# Couleurs : voir --color ; en mode auto, uniquement si stdout est un terminal
# et NO_COLOR n'est pas défini (https://no-color.org).

color_mode=auto
tz_arg=local

while [ $# -gt 0 ]; do
  case $1 in
    --color=*) color_mode=${1#--color=} ;;
    --color)   color_mode=always ;;
    --tz=*)    tz_arg=${1#--tz=} ;;
    -h|--help)
      echo "usage: $0 [--tz=local|utc|ZONE] [--color[=auto|always|never]]"
      exit 0 ;;
    *) echo "option inconnue: $1" >&2; exit 2 ;;
  esac
  shift
done

case $color_mode in
  always) use_color=1 ;;
  never)  use_color=0 ;;
  auto)   if [ -t 1 ] && [ -z "${NO_COLOR:-}" ]; then use_color=1; else use_color=0; fi ;;
  *) echo "--color: valeur invalide '$color_mode'" >&2; exit 2 ;;
esac

tz=""
case ${tz_arg,,} in
  local) ;;
  utc|gmt) tz=UTC ;;
  *)
    case $tz_arg in
      *[!A-Za-z0-9_/+-]*) echo "--tz: nom de zone invalide '$tz_arg'" >&2; exit 2 ;;
    esac
    [ -e "/usr/share/zoneinfo/$tz_arg" ] || { echo "--tz: zone inconnue '$tz_arg'" >&2; exit 2; }
    tz=$tz_arg ;;
esac

command -v utmpdump >/dev/null 2>&1 || { echo "utmpdump introuvable (util-linux requis)" >&2; exit 1; }
awk 'BEGIN { exit (strftime("%Y") ~ /^[0-9][0-9][0-9][0-9]$/) ? 0 : 1 }' 2>/dev/null ||
  { echo "awk avec strftime requis (installer gawk)" >&2; exit 1; }
[ -r /var/log/wtmp ] || [ -r /var/log/wtmp.1 ] ||
  { echo "ni /var/log/wtmp ni /var/log/wtmp.1 lisible" >&2; exit 1; }

now_ts=$(date -u +%s)

cat /var/log/wtmp.1 /var/log/wtmp 2>/dev/null | utmpdump 2>/dev/null |
env ${tz:+"TZ=$tz"} awk -v use_color="$use_color" -v now_ts="$now_ts" '
  function epoch(ts,   y,m,d,H,M,S,off,era,yoe,doy,doe,days) {
    y = substr(ts,1,4)+0; m = substr(ts,6,2)+0; d = substr(ts,9,2)+0
    H = substr(ts,12,2)+0; M = substr(ts,15,2)+0; S = substr(ts,18,2)+0
    off = 0
    if (match(ts, /[+-][0-9][0-9]:[0-9][0-9]$/)) {
      off = substr(ts,RSTART+1,2)*3600 + substr(ts,RSTART+4,2)*60
      if (substr(ts,RSTART,1) == "-") off = -off
    }
    if (m <= 2) y--
    era = int(y/400); yoe = y - era*400
    doy = int((153*(m + (m > 2 ? -3 : 9)) + 2)/5) + d - 1
    doe = yoe*365 + int(yoe/4) - int(yoe/100) + doy
    days = era*146097 + doe - 719468
    return days*86400 + H*3600 + M*60 + S - off
  }
  function fmt_time(sec) {
    return strftime("%Y-%m-%d %H:%M:%S %Z", sec)
  }
  function fmt(sec,   sg, h, m, s) {
    sg = ""
    if (sec < 0) { sg = "-"; sec = -sec }
    h = int(sec/3600); m = int((sec%3600)/60); s = sec%60
    if (h > 0) return sprintf("%s%dh%02dm%02ds", sg, h, m, s)
    if (m > 0) return sprintf("%s%dm%02ds", sg, m, s)
    return sprintf("%s%ds", sg, s)
  }
  function print_line(start, kernel, end, uptime, color,   line) {
    line = sprintf("| %-24s | %-17s | %-24s | %13s |", start, kernel, end, uptime)
    if (use_color == "1" && color != "") print color line "\033[0m"
    else print line
  }
  function normal_line() {
    print_line(fmt_time(boot_ts), boot_kernel, fmt_time(shutdown_ts), fmt(shutdown_ts - boot_ts), "")
  }
  {
    delete a
    str = $0; i = 0
    while (match(str, /\[[^]]*\]/)) {
      i++
      a[i] = substr(str, RSTART+1, RLENGTH-2)
      str = substr(str, RSTART+RLENGTH)
    }
    if (a[4] !~ /^(reboot|shutdown)/) next
    if (a[8] !~ /^[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T/) {
      print "format d horodatage inattendu dans utmpdump: " a[8] > "/dev/stderr"
      bad = 1; exit 3
    }
    event = a[4]; sub(/[[:space:]].*$/, "", event)
    kernel = a[6]; gsub(/ /, "", kernel)
    event_ts = epoch(a[8])

    if (event == "reboot") {
      if (in_session) {
        if (have_shutdown)
          normal_line()
        else
          print_line(fmt_time(boot_ts), boot_kernel, "not recorded", "<= " fmt(event_ts - boot_ts),
                     "\033[33m")
      }
      boot_kernel = kernel; boot_ts = event_ts
      in_session = 1; have_shutdown = 0
    } else {
      if (in_session && !have_shutdown) {
        shutdown_ts = event_ts; have_shutdown = 1
      } else {
        # shutdown sans session ouverte, ou second shutdown consécutif
        if (in_session) { normal_line(); in_session = 0; have_shutdown = 0 }
        if (last_shutdown_ts != "")
          print_line("not recorded", "unknown", fmt_time(event_ts), "<= " fmt(event_ts - last_shutdown_ts),
                     "\033[35m")
        else
          print_line("before log", "unknown", fmt_time(event_ts), "unknown",
                     "\033[36m")
      }
      last_shutdown_ts = event_ts
    }
  }
  END {
    if (bad) exit 3
    if (in_session) {
      if (have_shutdown) normal_line()
      else print_line(fmt_time(boot_ts), boot_kernel, "ongoing", fmt(now_ts - boot_ts), "")
    }
  }'
