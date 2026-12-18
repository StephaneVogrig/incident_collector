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


## Windows (22/10 → 05/12)
- ~545 h de sessions (borne basse), charge comparable + WSL2, jeux très rares.
- 4 arrêts « inattendus » caractérisés (Observateur d'événements) :
  - 13/11 : Kernel-Power 41 + 6008, saturation limite de commit à 19:58-19:59, chrome 0xc000012d, dernier événement 20:01:13, boot 20:02:34. Arrêt probablement manuel. **Écarté.**
  - 05/11 (détecté au boot du 06/11 ; date à vérifier) : 41 + 6008, dernier événement 05:17:02, 12 min après le boot de 05:05, aucun précurseur, pas de saturation mémoire. Gel, coupure ou reset indistinguables. **Seul candidat sérieux, non prouvé.**
  - 25/10 et 29/10 : ni 41, ni 6008, ni 1074/6006 ; silences de 34 et 83 min. Non qualifiables, exclus.
- Décompte défendable : 0 à 1 événement de type freeze sur ~545 h, < ~1/200 h (borne haute ~1/100 h à 95 % si 1 événement).
- Contraste avec Linux sans `idle=poll` (~2/h) : facteur ≥ 200 ; une session Windows de 12 h (04/12) aurait une probabilité ~e⁻²⁴ au taux Linux.
- Windows a tourné sans freeze pendant la fenêtre Linux 24-26/11, exposition limitée (quelques dizaines d'heures).

## MSR (mis de côté)
- Écriture impossible sans désactiver Secure Boot ; risque BitLocker non vérifié.
- Lectures (mesurées sous pn_6 ; interprétation issue de ZenStates-Linux, non vérifiée pour Cezanne) : 0xC0010292 = 0x104002b12 (bit 32 : package C6 autorisé) ; 0xC0010296 = 0x484848 (CC6 autorisé).
- Ne prouve pas que C6 est utilisé avec max_cstate=1.

## ppfeaturemask
- Fichiers `amdgpu_gfxoff*` présents dans `/sys/kernel/debug/dri/0000:06:00.0/` ; `cat amdgpu_gfxoff_status` bloque (Ctrl+C) ; dmesg muet. Interface probablement défaillante sur Cezanne (hypothèse).
- Défaut relevé sur live 7.0 : `0xfff7bfff`. `0xfff73fff` = défaut avec bit 15 effacé (confirmé).
- Application effective du masque sur boots gelés non vérifiée.

## Journal du boot pn_3 de 01:48 (seul exploitable)
- Rien de pertinent (pas de NVMe, hung task, erreur amdgpu niveau warning).
- Timeout `user@128.service` (GDM/pulseaudio) bénin. `flip queue failed` à 02:06:42, à l'arrêt, probablement conséquence de la fermeture de session.

## Bruit bénin vu sur live (sans lien apparent)
- `stdin: Invalid argument`, `fuse: device /dev/fuse not found`, `Failed to create stream fd`, `make-ssl-cert: Could not get FQDN`.
- `nvme1n1p4` monté en lecture seule puis démonté par casper (sondage).

## Lecture de pn_4 / pn_5 (limites statistiques)
- Les calculs de probabilité « 0 freeze en X min » supposent un taux constant, hypothèse mise en défaut par pn_5 (soir propre sans `idle=poll`) : ils surestiment la force de la preuve.
- pn_4 ne distingue pas ppfeaturemask neutre / bénéfique / nocif vs pn_1 ; prolonger pn_4 n'apporte rien.
- Probabilité d'un soir propre à MTBF ~42 min : ≈ 1,3 % (sert surtout à montrer que le taux n'est pas constant).
- IC 95 % du MTBF de pn_3 : ~20 min à > 9 h.
