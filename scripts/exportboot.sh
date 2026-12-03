#!/usr/bin/env bash
# ==============================================================================
# Description : Exporte le journal complet (journalctl) d'un démarrage (boot)
#               Linux à partir de son index passé en paramètre (ex. 0, -1, -2).
#               Génère un fichier nommé "boot_AAAA-MM-JJ_HH-MM-SS.log" basé sur
#               la date et l'heure de début du boot ciblé.
#
# Usage       : ./exportboot.sh <index_du_boot> [dossier_destination]
# ==============================================================================
set -euo pipefail

if [[ $# -lt 1 ]]; then
  echo "Usage : $0 <index_du_boot> [dossier_destination]" >&2
  echo "Exemple : $0 -1 ./logs" >&2
  exit 1
fi

BOOT_INDEX="$1"
DEST_DIR="${2:-.}"

# Vérifie que l'index de boot existe et récupère la ligne correspondante
# Format typique de 'journalctl --list-boots' :
# <index> <boot_id> <date_debut> <date_fin>
BOOT_LINE="$(journalctl --list-boots --no-pager | awk -v idx="$BOOT_INDEX" '$1 == idx { print; exit }')"

if [[ -z "$BOOT_LINE" ]]; then
  echo "Erreur : aucun boot trouvé avec l'index '$BOOT_INDEX'." >&2
  echo "Boots disponibles :" >&2
  journalctl --list-boots --no-pager >&2
  exit 1
fi

# Extrait la date et l'heure de début du boot (champs 4 et 5 : AAAA-MM-JJ HH:MM:SS)
BOOT_DATE_STR="$(awk '{ print $4 " " $5 }' <<< "$BOOT_LINE")"

if [[ -z "$BOOT_DATE_STR" ]]; then
  echo "Erreur : impossible d'extraire la date du boot pour l'index '$BOOT_INDEX'." >&2
  exit 1
fi

# Formate la date/heure en AAAA-MM-JJ_HH-MM-SS pour un nom de fichier propre
FORMATTED_TS="$(date -d "$BOOT_DATE_STR" +"%Y-%m-%d_%H-%M-%S")"

mkdir -p "$DEST_DIR"
OUTPUT_FILE="${DEST_DIR%/}/${FORMATTED_TS}_boot.log"

# Exporte l'intégralité du journal du boot ciblé dans le fichier de sortie
journalctl -b "$BOOT_INDEX" --no-pager > "$OUTPUT_FILE"

echo "Journal exporté vers : $OUTPUT_FILE"
