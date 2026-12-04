# Annexe : journal et mesures, stabilité ROG Strix G713QM

Mise à jour : 2026-11-29.
Complète `synthese-stabilite.md`.
Contenu chronologique et mesures brutes ; les points tranchés y sont archivés.

## Horloge

Dual boot Windows/Linux.
Avant le 2026-10-19 : RTC décalée de 1 h ou 2 h au démarrage lors des changements d'OS.

## Batterie

- **2026-10-20** : mesure et `powercfg /energy`.
  - Capacité ~66 % de l'origine (usure 33,9 % confirmée par HWiNFO le 2026-10-21).
  - Aucun conflit de pilote ni réglage d'alimentation anormal.
- **2026-10-27** : rapport `powercfg`.
  - Batterie GA50358 : conception 90 005 mWh, charge complète 58 872 mWh (65,4 %, usure ~35 %).
  - Cycle count non renseigné.
  - Historique : 86,6 k mWh (juin 2022) → ~61 k (avril 2026) → 61,0 à 61,6 k jusqu'en juillet → 59,6 k fin septembre → 58,9 k mi-novembre.
  - Pas de chute vers le 2026-04-10/11.
  - Le rapport mesure la capacité, pas la tenue en tension sous charge.

Utilisation sur batterie (durée « active » par semaine) :
- 2026-07-27 → 2026-08-17 : 4 h 33 à 6 h 47.
- 2026-09-28 → 2026-10-05 : 1 min.
- 2026-10-19 → 2026-10-26 : 1 h 55.
- 2026-11-02 → 2026-11-09 : 12 min.
- Autres semaines couvertes : aucune.
- Aucune donnée du 2026-08-17 au 2026-09-21 (couvre 2026-08-22, 2026-08-26 et 2026-09-10 tels que cités dans le rapport).
- Du 2026-11-20 au 2026-11-27 : 100 % secteur.

Rattachement des événements Windows à la source d'alimentation (granularité hebdomadaire) :
- Semaines sans batterie, donc sur secteur : 2026-09-24, 2026-10-18, 2026-11-13.
- Semaine du 2026-10-19 au 2026-10-26 : 6 événements pour 1 h 55 de batterie, donc au plus 1 ou 2 concernés.
- 2026-11-06 04:13 : 12 min de batterie dans la semaine, improbable.
- 2026-08-13 : semaine avec batterie, état inconnu.

Données corrompues : durée sur secteur de 584 894 h (semaine du 2026-10-05 au 2026-10-12) ; capacités agrégées multipliées par 3 (semaine du 2026-09-28 : 181 108 / 273 565 mWh) et par 5 (semaine du 2026-10-05 : 307 056 / 462 088 mWh).

## Stockage NVMe

Relevé du 2026-10-23 :
- Kingston NV1 : Critical Warning 0x00, 0 erreur d'intégrité, 0 entrée au journal d'erreurs, usure 2 %, Power Cycles 39 337 (~2,8/h), Unsafe Shutdowns 506, 14 253 h.
- Kingston : états PS3/PS4 supportés, `default_ps_max_latency_us` = 100000.
- Samsung : usure 8 %, Power Cycles 51 969 (~6,4/h), Unsafe Shutdowns 340, 8 091 h ; Critical Warning et erreurs d'intégrité non relevés.

Relevé du 2026-11-28 :
- Kingston NV1 : Critical Warning 0x00, 0 erreur d'intégrité, 0 entrée au journal d'erreurs, usure 2 %, Power Cycles 39 385, Unsafe Shutdowns 529, 14 790 h.
- Kingston, delta : +48 cycles, +23 arrêts non propres, +537 h.
- Samsung : Critical Warning 0x00, 0 erreur d'intégrité, 0 entrée au journal d'erreurs, usure 8 %, Power Cycles 52 016, Unsafe Shutdowns 355, 8 384 h.
- Samsung, delta : +47 cycles, +15 arrêts non propres, +293 h.

## RAM

2026-10-20 : MemTest86 sur une nuit complète, 0 erreur.
2026-10-20 : diagnostic mémoire Windows, 0 erreur.
Ces tests ne sollicitent pas les transitions d'idle ou de boost.

## USB (relevé du 2026-11-28, `lsusb -t`)

- Bus 03 (xHCI, 480M) : port 1 = audio + HID (12M) ; port 4 = Bluetooth (btusb, probablement MT7921, inférence) ; aucun périphérique en port 2.
- Bus 01 (xHCI, 480M) : 4 périphériques HID (ports 1, 2, 3).
- Bus 02 et 04 (10000M) : vides.
- `usb 3-2` (erreur -110 du 2026-10-23) : absent actuellement, identité inconnue (numérotation des ports instable).

### Bloc F (abandonné le 2026-11-27, choix de l'utilisateur)

- Commande : `echo on | sudo tee /sys/bus/pci/devices/0000:01:00.0/power/control`.
- Constaté non actif à 22:28 le 2026-11-27 (`power/control` = `auto`, `runtime_status` = `suspended`), alors que le run 2 tenait sans gel.
- L'écho `on` de `tee` ne prouve pas la valeur effective.
- Moment du retour à `auto` inconnu ; F n'a peut-être jamais été effectif.
- Cause non identifiée.
- Non vérifié pour les runs 1 et 2.

## Points tranchés ou corrigés (archive)

- Les réglages Linux (`max_cstate=1`, etc.) ne sont pas la cause racine : Windows gèle aussi (corrigé le 2026-11-28 ; `IDLEDISABLE` est à 1 sur secteur depuis le 2026-10-21, Windows n'était donc pas en configuration par défaut).
- Mai-septembre 2026 : non-usage de Linux, pas rémission (correction de l'utilisateur).
- Thermique : non retenu pour les gels Windows (HWiNFO du 2026-10-21).
- Rôle du bloc F : inconnu, probablement nul ou faible puisque le run 2 tient avec le GPU suspendu (non prouvé).
- Critère « 3 h sans gel » : atteint aux runs 1 et 2, devenu non discriminant.
