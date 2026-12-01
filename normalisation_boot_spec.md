# Spécification : Normalisation et correction des données de boots Linux

Version 1.0

## 1. Objet et périmètre

Produire un jeu de données corrigé, horodaté en UTC, borné en cas d’incertitude et accompagné de diagnostics à partir d’un journal de boots Linux (~1 000 sessions sur 3 ans).
Le journal de boot vient d'un ordinateur en dual boot Windows / Linux ayant provoqué des sauts de RTC lors des passages d'un système à l'autre. Linux met à jour la RTC avec une heure UTC, Windows l'interprétant comme une heure locale (CET ou CEST). Un démarrage sous Windows après une session Linux avait une heure décalée négativement. Un démarrage sous Linux après une session Windows qui a synchronisé l'horloge avait un horodatage décalé positivement jusqu'au réglage de l'heure par le système.

**Hors périmètre** : analyse statistique, agrégation par build, calcul de taux/MTBF, comparaison de kernels, interprétation de stabilité.

## 2. Invariants absolus

- Ne jamais modifier le fichier source ni écraser une valeur source.
- Conserver strictement l’ordre des lignes (`rang_boot` commence à 1).
- Ne jamais trier par timestamp.
- Ne jamais supprimer une session, même anormale.
- Ne jamais inventer de valeur ni appliquer de correction silencieuse.
- Toute incertitude est bornée explicitement.
- Distinguer strictement `null`( vide/non applicable) de `0` ou `false`.
- Tout résultat doit être reproductible et rattachable à sa ligne source + `rang_boot`.

## 3. Entrée et paramètres

### Format d’entrée

Une ligne par boot (ordre `wtmp`) :

```text
<début "YYYY-MM-DD HH:MM:SS TZ"> <build> <fin "YYYY-MM-DD HH:MM:SS TZ" | "unclean" | "running"> <durée_humaine> [?]
```

Types déduits du 3ᵉ champ :

| Valeur du 3ᵉ champ | Type de session |
| ------------------ | --------------- |
| timestamp de fin   | `clean`         |
| `unclean`          | `unclean`       |
| `running`          | `running`       |

- <durée_humaine> : durée composée (ex. 34m29s, 11h45m52s, éventuellement signée -), convertie en secondes entières (duree_src).
- Un éventuel `?` final sur les lignes `unclean` est ignoré.
- Une seule session `running` est attendue en fin de journal. Tout écart déclenche un avertissement.

### Paramètres configurables

| Paramètre | Défaut          | Rôle                            |
| --------- | --------------- | ------------------------------- |
| `COURTE`  | `300` s (5 min) | Seuil de session `clean` courte |

## 4. Pipeline en 3 phases

### Phase 1 — Validation et normalisation des types

Renseigner les champs :
- `rang_boot`
- `ligne_src`

Valider la structure de chaque ligne et extraire les champs sources :
- `debut_src`
- `build`
- `fin_src`
- `duree_src`

Convertir `debut_src` en :
- `debut_utc` en seconde depuis epoch
- `tz_debut` en secondes

`build` = <build>

* Si `fin_src` = <"YYYY-MM-DD HH:MM:SS TZ"> :
    Convertir `fin_src` en:
        `fin_utc` en seconde depuis epoch
        `tz_fin` en secondes
        `type_session` = `clean`
        `a_verifier_dst` = true si `tz_debut` ≠ `tz_fin`

* Si `fin_src` = <"unclean"> :
    Convertir le champ <fin> en :
        `fin_utc` = null
        `tz_fin` = null
        `type_session` = `unclean`

* Si `fin_src` = <"running"> :
    `fin_utc` = null
    `tz_fin` = null
    `type_session` = `running`

Convertir `duree_src` en :
- `duree_src_s`

### Phase 2 — Détection, correction et propagation en cascade

La soustraction de tz_debut correspond à l'amplitude du décalage RTC induit lors du passage Windows → Linux, exprimée en secondes, et non à une correction de fuseau horaire.

Evaluer dans cet ordre sur chaque session :

```python

debut_corr = debut_utc
debut_state = suspect
flag_corr_debut = false
flag_corr_fin = false
violation_rtc = false
incoherence_ordre = false
anomalie = false

si type_session = 'clean'
    fin_corr = fin_utc
    Si debut_utc < fin_utc
        fin_state = suspect
    sinon
        # l'horloge a été corrigée en cours de session. Le début est décalé, la fin est juste.
        debut_corr = debut_utc - tz_debut
        flag_corr_debut = true
        debut_state = ok
        fin_state = ok
        violation_rtc = true
    fin de si
fin de si

si precedent.type_session= 'clean'
    si debut_corr < precedent.fin_corr
        # la fin de la session precedente est décalé
        # on considere qu'elle n'a pas ete recale durant la session
        # elle est donc décalé aussi au debut
        precedent.violation_rtc= true
        si tz_debut = precedent.tz_debut
            # la precedente est décalé donc la session courante ne l'est pas
            debut_state = 'ok'
            fin_state   = 'ok'
            si precedent.fin_state= 'ok'
                precedent.anomalie= true
            sinon
                precedent.debut_corr     = precedent.debut_utc - precedent.tz_debut
                precedent.flag_corr_debut= true
                precedent.debut_state    = 'ok'
                precedent.fin_corr       = precedent.fin_utc - precedent.tz_debut
                precedent.flag_corr_fin  = true
                precedent.fin_state      = 'ok'
            fin de si
        fin de si
    sinon si precedent.fin_state= ok
        and (debut_corr - precedent.fin_corr) < tz_debut
            # la session courante n'est pas décalé
            # la fin est considere aussi non décalé
            debut_state     = 'ok'
            fin_state       = 'ok'
    fin de si
fin de si

# si le test suivant provoque une modification de precedent.debut_corr)
# il faut propager ce test en cascade vers l'amont, sur les sessions precedentes
# la propagation s'arrete quand on a atteint la premiere session (rang_boot =1)
# ou quand precedent.debut_corr n'est pas modifié
si debut_corr < precedent.debut_corr
    # l'horloge de la session precedente est décalé au demarrage
    incoherence_ordre = true
    precedent.violation_rtc = true
    si precedent.debut_state = 'ok'
        precedent.anomalie = true
    sinon
        precedent.debut_corr      = precedent.debut_utc - precedent.tz_debut
        precedent.flag_corr_debut = true
        precedent.debut_state     = 'ok'
    fin de si
    si tz_debut = precedent.tz_debut
        # la session courante n'est pas décalé
        # la fin est considere aussi non décalé
        debut_state     = 'ok'
        fin_state       = 'ok'
    fin de si
fin de si
# ------------ fin du code a propager --------------------

si type_session = 'running'
    fin_corr = debut_corr + duree_src_s
    si debut_state = 'ok'
        fin_state = 'ok'
    fin de si
fin de si
```

### Phase 3 — Calcul des durées finales

A n'executer qu'une seule fois apres la phase 2.

```python

debut_max_corr = debut_corr
si debut_state == ok
    debut_min_corr = debut_corr
fin de si
si debut_state == suspect
    debut_min_corr = debut_corr - tz_debut
fin de si

si type_session = 'clean'
    si debut_state == 'ok'
        fin_state = 'ok'
    fin de si
    fin_max_corr = fin_corr
    si fin_state == 'ok'
        fin_min_corr = fin_corr
    sinon
        fin_min_corr = fin_corr - tz_debut
    fin de si
sinon
    fin_min_corr = null
    fin_max_corr = null
fin de si

# ---------- durées ----------
si type_session == 'clean'
    duree     = fin_corr - debut_corr
    duree_max = fin_max_corr - debut_min_corr
    duree_min = fin_max_corr - debut_max_corr      # couplage : s-e >= 0
    # fin_min_corr ne contraint pas la durée : e <= s impose
    # fin_max - debut_max comme plancher, plus fort que fin_min - debut_max

sinon si type_session == 'unclean'
    si derniere session
        duree = null
        duree_min = null
    sinon:
        # borne supérieure de fonctionnement, pas une durée fiable
        # our les faible duree peut indiquer des reboot frequent
        duree     = suivant.debut_corr - debut_corr
        duree_min = suivant.debut_min_corr - debut_max_corr
        duree_max = suivant.debut_max_corr - debut_min_corr
    fin de si
sinon si type_session == 'running'
    # duree_src = extraction - debut_décalé = vraie_durée - s
    duree     = duree_src_s
    duree_min = duree_src_s
    duree_max = duree_src_s + (tz_debut si debut_state == 'suspect' sinon 0)
fin de si

# ---------- Anomalie et drapeaux ----------
si duree_max != null and duree_max < 0:
    anomalie = true # contradiction certaine ; ne jamais remettre à false
fin de si
si duree_min != null
    duree_min = max(0, duree_min)   # plancher physique, après le test d'anomalie
    duree_max = max(0, duree_max)
fin de si

si type_session == 'clean'
    courte            = (duree_max < COURTE)
    courte_incertaine = (duree_min < COURTE and duree_max >= COURTE)
sinon
    courte = null ; courte_incertaine = null
fin de si
si type_session == 'unclean' et duree_max != null et non anomalie
    si duree_max < COURTE:
        courte_unclean = true       # certainement courte (reboot rapide)
    sinon:
        courte_unclean = null       # indéterminé : fonctionnement <= intervalle
    # jamais false : l'absence de preuve n'est pas une preuve d'absence
sinon si type_session == 'unclean'
    courte_unclean = null           # dernière session ou anomalie : non évaluable
sinon
    courte_unclean = null           # non applicable (clean / running)
fin de si
```
## 5. Sorties

### 5.1 Jeu de données normalisé (CSV / JSONL)

Une ligne par boot, ordre du journal.

**Champs source**

- `rang_boot`
- `ligne_src`
- `debut_src`
- `build`
- `fin_src`
- `duree_src`
- `type_session`

**Champs temporels / bornes**

- `debut_utc`
- `fin_utc`
- `tz_debut`
- `tz_fin`
- `debut_corr`
- `fin_corr`
- `debut_min_corr`
- `debut_max_corr`
- `fin_min_corr`
- `fin_max_corr`
- `flag_corr_debut`
- `flag_corr_fin`

**Durées (secondes)**

- `duree`
- `duree_min`
- `duree_max`

**Indicateurs**

- `violation_rtc`
- `incoherence_ordre`
- `courte`
- `courte_incertaine`
- `anomalie`
- `a_verifier_dst`

### 5.2 Rapport de correction

- Métadonnées : date, version, paramètres, fichier source, avertissements
- Comptages : total, par type, par `courte`, `courte_incertaine`, `anomalie`, `incoherence_ordre`, `a_verifier_dst`, `violation_rtc`, `negatifs_apres_correctif`
- `derniere_negative` : date de début de la dernière session `clean` ou `unclean` à durée brute négative

### 5.3 Rapport d’anomalies

Liste détaillée des cas `anomalie`, `violation_rtc`, `incoherence_ordre` et `a_verifier_dst` avec :

- `ligne_src`
- `rang_boot`
- `type_session`
- `build`
- timestamps bruts
- valeurs calculées
- nature du problème

## 6. Cas de référence

### Session avec saut d'horloge au debut, recalée en cours de session
```log
2026-01-07 13:22:11 CET   6.8.0-90-generic        2026-01-07 12:25:14 CET      -56m57s
2026-10-03 14:01:43 CEST  6.8.0-138-generic       2026-10-03 12:09:15 CEST   -1h52m28s
```

### Rupture chronologique
```log
2026-10-23 22:02:24 CEST  6.8.0-138-generic       unclean                    -1h12m34s ?
2026-10-23 20:49:50 CEST  6.8.0-138-generic       unclean                     2h48m13s ?
2026-10-23 23:38:03 CEST  6.8.0-138-generic       unclean                       30m31s ?
```

### Session courte
```log
2026-05-18 16:05:49 CEST  6.8.0-111-generic       2026-05-18 16:12:29 CEST       6m40s
2026-05-18 16:12:45 CEST  6.8.0-111-generic       unclean                        1m52s ?
2026-05-18 16:14:37 CEST  6.8.0-111-generic       unclean                        3m36s ?
2026-05-18 16:18:13 CEST  6.8.0-111-generic       2026-05-18 16:22:31 CEST       4m18s
2026-05-18 16:22:58 CEST  6.8.0-111-generic       unclean                        1m21s ?
2026-05-18 16:24:19 CEST  6.8.0-111-generic       2026-05-18 16:28:19 CEST       4m00s
2026-05-18 16:28:38 CEST  6.8.0-111-generic       2026-05-18 16:30:50 CEST       2m12s
```
