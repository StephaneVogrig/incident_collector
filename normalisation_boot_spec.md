# Spécification : Normalisation et correction des données de boots Linux

Version 1.1

## 1. Objet et périmètre

Produire un jeu de données corrigé, horodaté en UTC, borné en cas d'incertitude et accompagné de diagnostics, à partir d'un journal de boots Linux d'environ 1 000 sessions sur 3 ans.

Le journal provient d'un ordinateur en dual boot Windows / Linux, dont les différences de gestion de la RTC ont provoqué des décalages temporels.

L'objectif est de reconstruire les timestamps et les durées des sessions Linux, en exploitant les contraintes chronologiques du journal, sans supposer que chaque timestamp observé est correct.

**Hors périmètre** : analyse statistique, agrégation par build, calcul de taux/MTBF, comparaison de kernels, interprétation de stabilité.

## 2. Mécanisme identifié

Windows peut laisser la RTC à l'heure locale, tandis que Linux la considère comme UTC. Le timestamp du démarrage Linux peut alors être décalé de +1 h ou +2 h (en France métropolitaine), selon la période.

Ce décalage peut persister sur plusieurs boots Linux, jusqu'à une éventuelle réécriture de la RTC. Le timestamp de début, lu avant resynchronisation réseau, peut être décalé, tandis que la fin, enregistrée après resynchronisation, peut être correcte. Cela explique notamment les durées négatives.

Le décalage applicable dépend du contexte temporel et ne doit pas être supposé constant sur l'ensemble du journal.

## 3. Hypothèses

- L'ordre des sessions dans le journal est fiable, sauf anomalie diagnostiquée.
- Les débuts peuvent être décalés
- les fins des sessions terminées proprement sont considérées fiables, sauf anomalie ou sessions courtes.
- Les décalages possibles sont déterminés selon le contexte.
- Pour une session unclean, le début du boot suivant sert de borne conventionnelle, sans représenter nécessairement une véritable fin.
- Une correction n'est considérée comme certaine que si les contraintes l'imposent.

## 4. Règles d'inférence

### Sessions avec une vraie fin

1. Durée négative : décalage certain sur le début. Durée réelle ≈ durée affichée + décalage. C'est la seule preuve qui ne dépend pas du modèle.
2. Durée positive : inconnu. Une durée plausible ne prouve pas l'absence de décalage.
3. Début de la session suivante antérieur à la fin de la précédente : décalage certain quelque part. Cela contredit aussi l'idée que l'écart persiste, donc c'est un événement anormal (réglage manuel du BIOS, ordre bizarre dans wtmp) à examiner à part.
4. Écart positif mais inférieur au décalage (moins d'1h ou 2h) entre la fin d'une session et le début de la suivante : les deux sont dans le même état, décalées toutes les deux ou aucune. C'est une égalité, pas une valeur.
5. Écart supérieur au décalage : inconnu. Il peut s'agir d'un arrêt long, d'une session Windows entre les deux, ou d'un décalage.

### Sessions « unclean »

Pour elles, la « fin » est le début du démarrage suivant. La durée est donc l'intervalle entre deux démarrages, sessions Windows éventuelles comprises.

6. Intervalle négatif : le premier démarrage est décalé, le second ne l'est pas. Certain.
7. Intervalle positif mais inférieur au décalage : le second démarrage ne peut pas être décalé si le premier est correct. Donc si le premier est connu correct, le second l'est aussi. Réciproquement, si le second est décalé, le premier l'est aussi.
8. Intervalle supérieur au décalage : inconnu.

## Sessions non adjacentes

9. Les règles 1, 3 et 6 s'appliquent aussi entre deux sessions éloignées dans le log : si un démarrage plus tardif dans wtmp a une heure antérieure à celle d'un démarrage précédent, le précédent est décalé et le tardif ne l'est pas. Même logique si le début tardif tombe avant la fin d'une session antérieure.

## Propagation des contraintes

10. Une session dont le début est prouvé correct a aussi une fin correcte, donc une durée exacte.

11. Vers l'arrière : si une session est prouvée décalée (durée négative) et que l'écart avec la précédente est inférieur au décalage, la précédente est décalée aussi.


### consequense dans les logs Linux
Au demarrage de Linux utilise la RTC avant qu'elle ne soit synchronise.
Si la RTC est decale, les log enregistre alors un horodatage de debut decale.
On peut se retrouver avec des debut de session posterieur a leur fin.
Les logs sont renseigne dans l'ordre des evenements reels independamment des horodatage de debut.
On peut se retrouver avec un debut de session anterieur a demarrage ou a la fin d'un session precedente.

Cela amene deux situations particulieres :
    - sur des session plus courte que le decalage, la fin est anterieure au debut et la duree de session calculee est negative.

    - si une session est decale, que la suivante ne l'est pas (cas de deux demarrage successif sous Linux), l'ordre chronologique chronologique n'est plus respecte si l'ecart entre les deux session est inferieur au decalage.
```log
2026-10-23 22:02:24 CEST  6.8.0-138-generic       unclean                    -1h12m34s ?
2026-10-23 20:49:50 CEST  6.8.0-138-generic       unclean                     2h48m13s ?
```

### Session avec un horodatage de fin

* Duree negative

```log
2026-01-07 13:22:11 CET   6.8.0-90-generic        2026-01-07 12:25:14 CET      -56m57s
2026-10-03 14:01:43 CEST  6.8.0-138-generic       2026-10-03 12:09:15 CEST   -1h52m28s
```
La RTC a ete mise a jour durant la session
```python
    si fin < debut
        debut = decale_prouve
        fin   = ok_prouve
    fin de si
```

* propagation de debut = ok_prouve
Si le debut n'est pas decale, la fin ne peut pas l'etre meme en l'absence de synchronisation.
```python
    si debut = ok_prouve
        fin = ok_prouve
    fin de si
```

* Ecart avec une session precedente dont la fin est ok_prouve
Si l'ecart entre le debut de la seance et la fin de la precedente est inferieur au decalage possible, si la fin de la session est ok_prouve on est sur qu'il n'y a pas de decalage. Et par propagation la fin n'est pas decale.
```python
    si  (precedent.fin = ok_prouve)
    and (courant.debut - precedent.fin) < decalage
        courant.debut = ok_prouve
        courant.fin   = ok_prouve
    fin de si
```



### Session unclean

* Debut de session anterieur au debut de la session precedente.
```log
2026-10-23 22:02:24 CEST  6.8.0-138-generic       unclean                    -1h12m34s ?
2026-10-23 20:49:50 CEST  6.8.0-138-generic       unclean                     2h48m13s ?
```
    - courante.debut = ok_prouve
    - precedente.debut = decale_prouve


* Ecart
##  Cas corrige

### Le debut de session est posteieur a sa fin
L'horodatage enregistre au debut a subit un decalage RTC et la RTC a ete synchronise au cours de la session.
Le debut de session est posterieur a sa fin.
```log
2026-10-03 14:01:43 CEST  6.8.0-138-generic       2026-10-03 12:09:15 CEST   -1h52m28s
```
Corrections :
* horodatage de debut diminue du decalage.
* duree de session augmentee du decalage.

### Le debut de session est posterieur au debut de la session suivante.
```log
2026-10-23 22:02:24 CEST  6.8.0-138-generic       unclean                    -1h12m34s ?
2026-10-23 20:49:50 CEST  6.8.0-138-generic       unclean                     2h48m13s ?
```
```log
2026-10-23 21:10:49 CEST  6.8.0-138-generic       unclean                       27m46s ?
2026-10-23 21:38:35 CEST  6.8.0-138-generic       unclean                       23m49s ?
2026-10-23 22:02:24 CEST  6.8.0-138-generic       unclean                    -1h12m34s ?
2026-10-23 20:49:50 CEST  6.8.0-138-generic       unclean                     2h48m13s ?
2026-10-23 23:38:03 CEST  6.8.0-138-generic       unclean                       30m31s ?
2026-10-24 00:08:34 CEST  6.8.0-138-generic       unclean                       43m23s ?
2026-10-24 00:51:57 CEST  6.8.0-138-generic       2026-10-24 00:56:55 CEST       4m58s
```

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

```log
2026-05-18 16:05:49 CEST  6.8.0-111-generic       2026-05-18 16:12:29 CEST       6m40s
```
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
