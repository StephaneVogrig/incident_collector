#!/usr/bin/env python3
"""Détecte les sauts RTC prouvés / anomalies dans un log de boot issu de wtmp.

Usage : analyse_rtc.py entree.log [-o sortie.txt]

Sortie : numéro de ligne | ligne de référence | statut
Statuts : "decalage prouve" | "anomalie" | "rien"
Si une ligne cumule décalage prouvé et anomalie, le statut est "anomalie"
et les deux raisons sont listées.

Le décalage prouvé concerne le début de la session de la ligne.
Hypothèse du modèle : le décalage ne peut qu'avancer l'horloge (RTC locale lue
comme UTC), jamais la reculer.
"""
import argparse
import re
import sys
from datetime import datetime, timedelta, timezone

TZ_OFFSETS = {"CET": 1, "CEST": 2, "UTC": 0, "GMT": 0}
TS = r"(\d{4}-\d\d-\d\d \d\d:\d\d:\d\d) ([A-Z]+)"
LINE_RE = re.compile(
    rf"^{TS}\s+(\S+)\s+(?:(unclean)|{TS})\s+(-?(?:\d+h)?(?:\d+m)?(?:\d+s)?)(?:\s|$)"
)
DUR_RE = re.compile(r"^(-?)(?:(\d+)h)?(?:(\d+)m)?(?:(\d+)s)?$")
TOLERANCE = 1  # secondes, arrondis de l'affichage


def to_epoch(text, tz):
    off = TZ_OFFSETS[tz]  # KeyError si fuseau inconnu
    dt = datetime.strptime(text, "%Y-%m-%d %H:%M:%S")
    return int(dt.replace(tzinfo=timezone(timedelta(hours=off))).timestamp())


def parse_duration(text):
    m = DUR_RE.match(text)
    if not m or not any(m.group(i) for i in (2, 3, 4)):
        raise ValueError(text)
    sign = -1 if m.group(1) else 1
    h, mi, s = (int(m.group(i) or 0) for i in (2, 3, 4))
    return sign * (h * 3600 + mi * 60 + s)


def parse_line(n, raw):
    """Retourne un dict session, ou None + message d'erreur."""
    m = LINE_RE.match(raw)
    if not m:
        return None, "ligne non reconnue"
    try:
        start = to_epoch(m.group(1), m.group(2))
        end = None if m.group(4) else to_epoch(m.group(5), m.group(6))
        dur = parse_duration(m.group(7))
    except KeyError as e:
        return None, f"fuseau inconnu {e}"
    except ValueError:
        return None, "date ou durée illisible"
    return {"n": n, "raw": raw, "S": start, "E": end, "dur": dur}, None


def fmt(sec):
    sign = "-" if sec < 0 else ""
    sec = abs(sec)
    h, r = divmod(sec, 3600)
    m, s = divmod(r, 60)
    return f"{sign}{h}h{m:02d}m{s:02d}s"


def analyse(sessions):
    results = {}
    count = len(sessions)
    for i, s in enumerate(sessions):
        proven, anomalies = [], []
        nxt = sessions[i + 1] if i + 1 < count else None

        if s["E"] is not None:
            d = s["E"] - s["S"]
            if abs(d - s["dur"]) > TOLERANCE:
                anomalies.append(
                    f"durée affichée ({fmt(s['dur'])}) incohérente avec début/fin ({fmt(d)})"
                )
            if d < 0:
                proven.append(f"durée négative {fmt(d)}")
            # fin après le début de la session suivante : contredit la persistance
            if nxt and nxt["S"] < s["E"]:
                anomalies.append(
                    f"début ligne {nxt['n']} antérieur à la fin ({fmt(nxt['S'] - s['E'])})"
                )
            ref = max(s["S"], s["E"])
        else:
            if nxt:
                d = nxt["S"] - s["S"]
                if abs(d - s["dur"]) > TOLERANCE:
                    anomalies.append(
                        f"unclean: durée affichée ({fmt(s['dur'])}) != écart au boot suivant ({fmt(d)})"
                    )
                if d < 0:
                    proven.append(f"unclean, boot suivant antérieur ({fmt(d)})")
            ref = s["S"]

        # paires non adjacentes : un démarrage plus tardif dans wtmp est antérieur
        if not proven:
            for k in range(i + 2, count):
                if sessions[k]["S"] < ref:
                    proven.append(
                        f"début ligne {sessions[k]['n']} antérieur ({fmt(sessions[k]['S'] - ref)})"
                    )
                    break

        if anomalies:
            status = "anomalie"
        elif proven:
            status = "decalage prouve"
        else:
            status = "rien"
        results[s["n"]] = (status, proven + anomalies)
    return results


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("entree")
    ap.add_argument("-o", "--sortie", help="défaut : <entree>.analyse")
    args = ap.parse_args()

    with open(args.entree, encoding="utf-8") as f:
        lines = [l.rstrip("\n") for l in f]

    sessions = []
    parse_errors = {}
    for n, raw in enumerate(lines, 1):
        if not raw.strip():
            continue
        sess, err = parse_line(n, raw.strip())
        if sess:
            sessions.append(sess)
        else:
            parse_errors[n] = err

    results = analyse(sessions)

    counts = {"decalage prouve": 0, "anomalie": 0, "rien": 0}
    out_path = args.sortie or args.entree + ".analyse"
    with open(out_path, "w", encoding="utf-8") as out:
        for n, raw in enumerate(lines, 1):
            if not raw.strip():
                continue
            if n in parse_errors:
                status, reasons = "anomalie", [parse_errors[n]]
            else:
                status, reasons = results[n]
            counts[status] += 1
            if status == "rien":
                status =f""

            detail = f"  ({' ; '.join(reasons)})" if reasons else ""
            out.write(f"{n:>5}  {raw.strip()}    {status}{detail}\n")

    print(f"{out_path} : " + ", ".join(f"{k}={v}" for k, v in counts.items()), file=sys.stderr)


if __name__ == "__main__":
    main()
