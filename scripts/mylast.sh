# #!/usr/bin/env bash
# #
# # Historique des sessions de la machine d'après /var/log/wtmp(.1).
# # Une ligne par session :
# #   boot (UTC) | version noyau | shutdown (UTC) ou "crash" | durée
# # - Session normale : shutdown suivi d'un reboot ; durée = shutdown - boot.
# # - Crash : deux reboot consécutifs sans shutdown entre eux (ligne en rouge).
# #   L'heure du crash est inconnue ; la durée affichée (suivi de "?") est
# #   l'écart entre les deux reboot, soit une borne supérieure de la session.
# #
# # Nécessite utmpdump (util-linux) avec dates au format ISO 8601.
# #
# # Conversion de date grégorienne <-> secondes Unix via l'algorithme de Howard Hinnant :
# # arithmétique entière pure (sans appel externe ni gawk requis), avec décalage de l'année
# # au 1er mars pour isoler le 29 février et cycles de 400 ans (146 097 jours).
# #
# # Couleurs uniquement si stdout est un terminal et NO_COLOR n'est pas défini
# # (convention https://no-color.org).

# color_mode=auto
# while [ $# -gt 0 ]; do
#   case $1 in
#     --color=*) color_mode=${1#--color=} ;;
#     --color)   color_mode=always ;;
#     -h|--help) echo "usage: $0 [--color[=auto|always|never]]"; exit 0 ;;
#     *) echo "option inconnue: $1" >&2; exit 2 ;;
#   esac
#   shift
# done

# case $color_mode in
#   always) use_color=1 ;;
#   never)  use_color=0 ;;
#   auto)   if [ -t 1 ] && [ -z "${NO_COLOR:-}" ]; then use_color=1; else use_color=0; fi ;;
#   *) echo "--color: valeur invalide '$color_mode'" >&2; exit 2 ;;
# esac

# now_ts=$(date -u +%s)

# cat /var/log/wtmp.1 /var/log/wtmp | utmpdump 2>/dev/null |
# awk -v use_color="$use_color" -v now_ts="$now_ts" '
#   function epoch(ts,   y,m,d,H,M,S,off,era,yoe,doy,doe,days) {
#     y = substr(ts,1,4)+0; m = substr(ts,6,2)+0; d = substr(ts,9,2)+0
#     H = substr(ts,12,2)+0; M = substr(ts,15,2)+0; S = substr(ts,18,2)+0
#     off = 0
#     if (match(ts, /[+-][0-9][0-9]:[0-9][0-9]$/)) {
#       off = substr(ts,RSTART+1,2)*3600 + substr(ts,RSTART+4,2)*60
#       if (substr(ts,RSTART,1) == "-") off = -off
#     }
#     if (m <= 2) y--
#     era = int(y/400); yoe = y - era*400
#     doy = int((153*(m + (m > 2 ? -3 : 9)) + 2)/5) + d - 1
#     doe = yoe*365 + int(yoe/4) - int(yoe/100) + doy
#     days = era*146097 + doe - 719468
#     return days*86400 + H*3600 + M*60 + S - off
#   }
#   function utc(sec,   days,rem,z,era,doe,yoe,y,doy,mp,d,m) {
#     days = int(sec/86400); rem = sec - days*86400
#     z = days + 719468
#     era = int(z/146097); doe = z - era*146097
#     yoe = int((doe - int(doe/1460) + int(doe/36524) - int(doe/146096))/365)
#     y = yoe + era*400
#     doy = doe - (365*yoe + int(yoe/4) - int(yoe/100))
#     mp = int((5*doy+2)/153)
#     d = doy - int((153*mp+2)/5) + 1
#     m = (mp < 10) ? mp+3 : mp-9
#     if (m <= 2) y++
#     return sprintf("%04d-%02d-%02d %02d:%02d:%02d UTC", y, m, d,
#                    int(rem/3600), int((rem%3600)/60), rem%60)
#   }
#   function fmt(sec,   sg, h, m, s) {
#     sg = ""
#     if (sec < 0) { sg = "-"; sec = -sec }
#     h = int(sec/3600); m = int((sec%3600)/60); s = sec%60
#     if (h > 0) return sprintf("%s%dh%02dm%02ds", sg, h, m, s)
#     if (m > 0) return sprintf("%s%dm%02ds", sg, m, s)
#     return sprintf("%s%ds", sg, s)
#   }
#   function print_line(start_ts, kernel, end, uptime, dbt, color) {
#     line = sprintf("%s  %-22s  %-23s  %10s%s", utc(start_ts), kernel, end, uptime, dbt)
#     if (use_color == "1" && color != "") {
#       print color line "\033[0m"
#     } else {
#       print line
#     }
#   }
#   {
#     delete a
#     str = $0; i = 0
#     while (match(str, /\[[^]]*\]/)) {
#       i++
#       a[i] = substr(str, RSTART+1, RLENGTH-2)
#       str = substr(str, RSTART+RLENGTH)
#     }
#     if (a[4] !~ /^(reboot|shutdown)/) next
#     event = a[4]; sub(/[[:space:]].*$/, "", event)
#     kernel = a[6]; gsub(/ /, "", kernel)
#     event_ts = epoch(a[8])
#     if (event == "reboot") {
#       if (in_session) {
#         if (prev_event == "reboot") {
#           end = "unclean"; uptime = fmt(event_ts - boot_ts); dbt = " ?"
#           color = "\033[33m"
#         } else {
#           end = utc(shutdown_ts); uptime = fmt(shutdown_ts - boot_ts); dbt = ""
#           color = ""
#         }
#         print_line(boot_ts, boot_kernel, end, uptime, dbt, color)
#       }
#       boot_kernel = kernel; boot_ts = event_ts; in_session = 1
#     } else {
#       shutdown_ts = event_ts
#     }
#     prev_event = event
#   }
#   END {
#     if (in_session && prev_event == "reboot") {
#       print_line(boot_ts, boot_kernel, "running", fmt(now_ts - boot_ts), "", "")
#     }
#   }'
#!/usr/bin/env bash
#
# Historique des sessions de la machine d'après /var/log/wtmp(.1).
# Une ligne par session :
#   boot | version noyau | shutdown ou "unclean" | durée
# - Session normale : shutdown suivi d'un reboot ; durée = shutdown - boot.
# - Arrêt non propre : deux reboot consécutifs sans shutdown entre eux
#   (ligne en rouge). L'heure de fin est inconnue ; la durée affichée
#   (suivie de "?") est l'écart entre les deux reboot, soit une borne
#   supérieure de la session.
#
# Options :
#   --tz=ZONE            local (défaut), utc, ou un nom de zone (Europe/Paris, CET...)
#   --color[=MODE]       auto (défaut), always, never
#   -h, --help
#
# Nécessite utmpdump (util-linux). Le fuseau UTC est calculé en awk pur ;
# les autres fuseaux passent par `date -d @...` (GNU date) pour gérer l'heure d'été.
#
# Conversion de date grégorienne <-> secondes Unix : algorithme de Howard Hinnant.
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
  function print_line(start_ts, kernel, end, uptime, dbt, color) {
    line = sprintf("%-24s  %-22s  %-24s  %10s%s", fmt_time(start_ts), kernel, end, uptime, dbt)
    if (use_color == "1" && color != "") {
      print color line "\033[0m"
    } else {
      print line
    }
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
    event = a[4]; sub(/[[:space:]].*$/, "", event)
    kernel = a[6]; gsub(/ /, "", kernel)
    event_ts = epoch(a[8])
    if (event == "reboot") {
      if (in_session) {
        if (prev_event == "reboot") {
          end = "unclean"; uptime = fmt(event_ts - boot_ts); dbt = " ?"
          color = "\033[33m"
        } else {
          end = fmt_time(shutdown_ts); uptime = fmt(shutdown_ts - boot_ts); dbt = ""
          color = ""
        }
        print_line(boot_ts, boot_kernel, end, uptime, dbt, color)
      }
      boot_kernel = kernel; boot_ts = event_ts; in_session = 1
    } else {
      shutdown_ts = event_ts
    }
    prev_event = event
  }
  END {
    if (in_session && prev_event == "reboot") {
      print_line(boot_ts, boot_kernel, "running", fmt(now_ts - boot_ts), "", "")
    }
  }'
