# Annexe : journal et mesures, stabilité ROG Strix G713QM

Mise à jour : 2026-11-29.
Complète `synthese-stabilite.md`.
Contenu chronologique et mesures brutes ; les points tranchés y sont archivés.

## Horloge

Dual boot Windows/Linux.
Avant le 2026-10-19 : RTC décalée de 1 h ou 2 h au démarrage lors des changements d'OS.

## Incidents Linux

Noyau : série 6.8 depuis septembre 2024.
En 2026, les « crash » courts apparaissent dès les premiers boots sous 6.8.0-107 (après -106, stable en mars-avril), mais aussi sous -111 et -117 (alternés en mai).
Détail des blocs noyau dans `wtmp` ; frontière exacte entre noyaux incertaine (heures peu fiables).

### Chronologie

- **Décembre 2023 → mars 2026 (`wtmp.1`)** : 26 « crash », tous de 13 h à 7 jours (le plus court : 29 min le 2024-03-17).
  - Incompatibles avec des gels subis.
  - Le plus ancien date de janvier 2024.
  - Pas de gel vécu à l'époque (déclaratif).
  - Régime sans rapport démontré avec l'état actuel.
- **Mars 2026 → 2026-04-10** : stable.
- **2026-04-11, 04-16, 04-17, 04-19** : premiers « crash » courts (premiers gels vécus, déclaratif).
- **À partir du 2026-05-16** : aggravation, « crash » nombreux, souvent très courts.
- **Vers le 2026-05-18/19** : changement de type de session, premiers essais de résolution (déclaratif, probablement Wayland vers Xorg, non vérifié).
- **Vers la même période** : bascule en grande partie sous Windows (déclaratif).
- **2026-05-22 → 2026-09-30** : seulement 2 « crash » dans `wtmp`, longs (2026-05-27, 10 h ; 2026-09-06, 17 h), sessions de 4 à 17 h.
  - Correction de l'utilisateur (déclaratif) : non-usage de Linux, pas une rémission ; les sessions finissaient la plupart du temps en gel.
  - Cohérent avec `wtmp` : un gel suivi d'un démarrage sous Windows ne laisse aucun « crash » côté Linux.
  - Les deux « crash » longs peuvent être des gels.
  - Rémission non établie (biais de sélection), non vérifiable dans les logs Linux.
- **À partir du 2026-09-30** : retour des gels, rafales les 2026-09-30, 2026-10-10/11, 2026-10-22/23 et 2026-11-24/26.
  - Cause du retour inconnue.

### 2026-10-11 → 2026-10-12 : 4 gels malgré `max_cstate=1`

- 2026-10-11 15:19:42 : gel en session, redémarrage forcé (boot 15:18:30, durée 00:01:12).
- 2026-10-11 15:30:08 : portable noir, écran externe vert (boot 15:29:52, durée 00:00:16).
  - Seule trace : `snd_hda_intel 06:00.1: Refused to change power state from D0 to D3hot` (une occurrence ; `06:00.1` = audio de l'iGPU AMD).
- 2026-10-11 22:59 : gel après ~6 h stables ; clavier, Verr. Maj et SysRq inopérants.
- 2026-10-12 00:01 : blocage à l'ouverture de session (deux écrans noirs) après démarrage normal (boot 00:00:08).
- Aucune trace `amdgpu`, `nvidia`, `NVRM`, `Xid` ou `drm`.

### Analyse des logs (date non consignée, après l'incident ci-dessus)

- L'extension Chrome *Adblock Unlimited 1.1.13* bouclait sur `DidStartWorkerFail` : `syslog` à 17 Go, `journald` saturé (96 184 messages supprimés).
- Les logs des gels sont donc potentiellement effacés : l'absence de trace est à relativiser.
- Extension supprimée, `syslog` vidé, 32 Go libres.
- `max_cstate=1` confirmé appliqué (seuls `POLL` et `C1` existent).
- Gestion d'énergie dynamique NVIDIA à `0x02` dans deux fichiers (état actuel non consigné).

### 2026-10-23 : deux gels précoces

- **≈ 19:11 (heure réelle ; journal 21:11, RTC +2 h)** : gel sous `6.8.0-138`, avec `tsc=nowatchdog processor.max_cstate=1`, sur secteur, démarrage depuis Windows.
  - Boot 19:10:49, session GNOME (X11) ouverte à 19:11:01, dernier message 19:11:07 (uptime 22 s, borne basse).
  - Gel dans une fenêtre de l'explorateur de fichiers, Verr. Maj inopérant.
  - `collecte_incident_linux.sh` v2.3 : aucun message `amdgpu`, `nvidia`, `Xid`, `MCE`, `AER`, `hung task`, erreur NVMe/NTFS ; `pstore` et `/var/crash` vides.
  - Anomalies : `usb 3-2: device descriptor read/64, error -110` (1 occurrence, 19:11:02, périphérique non identifié), `atkbd serio0: Failed to deactivate/enable keyboard` au démarrage (à comparer à un boot sain), deux `(EE)` Xorg probablement bénins.
  - Pilote NVIDIA non chargé (`prime-select` = `intel`).
- **≈ 19:38–19:43** : gel du boot recovery, dernier message 19:41:43 (journal 21:41:43), uptime 3 min 15 s.
  - À confirmer : correspondance avec le boot de 19:38.

### Boots récents du journal (début → dernière entrée, CET)

- -7 : 21:07 → 21:11 (4,5 min)
- -6 : 22:27 → 23:31 (64 min)
- -5 (2026-11-25) : 23:35:24 → 23:35:55 (31 s)
- -4 : 01:26 → 01:47 (21 min)
- -3 : 09:56 → 10:33 (36 min)
- -2 : 10:34 → 11:08 (33 min)
- -1 : 11:09 → 22:55 (11 h 45)

Maximum récent hors run 1 : ~65-71 min.
Boot -5 : le journal s'arrête sur des warnings gnome-shell d'initialisation des raccourcis clavier, sans message d'arrêt ; `last` le classe « crash ».
Cohérent avec un gel ou un reset forcé pendant l'initialisation de la session graphique ; ne prouve rien sur le composant en cause.
Dates des autres boots non consignées.

## Incidents Windows

- 2026-04-09 : minidump `040926-10609-01.dmp` (supprimé depuis).
- 2026-06-07 : minidump `060726-11093-01.dmp`.
- 2026-06-20 : BSOD `0x3B` (`SYSTEM_SERVICE_EXCEPTION`), minidump `062026-12812-01.dmp`.
- 2026-07-12 : BSOD `0x9F` (`DRIVER_POWER_STATE_FAILURE`), pas de minidump.
- 2026-08-01 : BSOD `0xBE` (`ATTEMPTED_WRITE_TO_READONLY_MEMORY`), minidump `080126-13812-01.dmp`.
- 2026-08-21, 2026-08-25, 2026-09-10, 2026-09-24 : coupures brutes (`Kernel-Power 41`, `BugcheckCode = 0`).
- 2026-10-18 : plantage sur secteur, plus de 7 h après un réveil de veille.
- 2026-10-19 12:00:25 : BSOD `0x20001` (`HYPERVISOR_ERROR`), minidump `101926-29828-01.dmp`.
- 2026-10-19 15:05 : coupure brute sur batterie à ~7 % (événement 41, `CsEntryScenarioInstanceId = 3`).
- 2026-10-19 (heures non consignées) : deux autres coupures brutes sur batterie, quelques minutes après sortie de veille moderne.
- 2026-10-21 11:52 : redémarrage inopiné sur batterie (56 %), machine au repos (événement 41, `CsEntryScenarioInstanceId = 4`).
  - HWiNFO : 41–46 °C, aucun throttling, 0 erreur PCIe ou disque.
- 2026-10-21 ≈ 13:52 : freeze complet puis écran noir, arrêt forcé.
  - Sur secteur, ~2 h après le boot de 11:53, sans veille, navigation web, CPU 3–9 %.
  - Événement 41 à 13:53:41 (`BugcheckCode = 0`, `CsEntryScenarioInstanceId = 0`).
  - HWiNFO (`hwinfo_3.csv`) et Observateur d'événements (13:30–14:15) : aucun signe avant-coureur, thermique et alimentation normaux, 0 erreur PCIe, `Recovery Count` du dGPU stable à 10, aucun `WHEA-Logger`, aucun TDR / `Display`.
  - Seul élément notable : cœurs presque tous en C6 juste avant le gel.
  - L'horodatage de l'événement `EventLog 6008` (13:39:49) n'est pas l'heure du gel.
  - HWiNFO relancé dans un nouveau fichier.
- 2026-10-21 16:02:19 : freeze complet sur secteur, 2 h 09 après le démarrage de 13:53, sans veille ni changement de source.
  - BSOD `0x20001` (`HYPERVISOR_ERROR`, 0x32, 0x1, 0, 0), redémarrage automatique à 16:04:52, minidump `102126-20765-01.dmp`.
  - Journal Système (30 min), WHEA-Logger et Display : rien.
  - HWiNFO (`hwinfo_4.csv`) : CPU 2–4 %, 53–58 °C, 0 erreur PCIe, `Recovery Count` du dGPU à 16.
  - Dernier échantillon : pic de boost (cœurs 6/7 à 4,44 GHz, ~1,3 V) après repos profond en C6.
  - Antérieur au test `IDLEDISABLE` de 19:15.
- 2026-11-06 04:13 et 2026-11-13 20:02 : événements postérieurs au test `IDLEDISABLE`, probablement sur secteur d'après le rapport batterie (granularité hebdomadaire).

Lecture d'ensemble : 12 événements sur 14 sont des coupures sans bugcheck, mais des BSOD de codes variés existent avant et pendant la période (0x3B, 0x9F, 0xBE, 0x20001).
Le lien avec la veille concerne une partie des événements seulement.
Gels Windows en août-septembre 2026, période de non-usage de Linux : la machine n'était pas saine à ce moment.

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

## Détail des runs de l'essai 1

### Bloc F (abandonné le 2026-11-27, choix de l'utilisateur)

- Commande : `echo on | sudo tee /sys/bus/pci/devices/0000:01:00.0/power/control`.
- Constaté non actif à 22:28 le 2026-11-27 (`power/control` = `auto`, `runtime_status` = `suspended`), alors que le run 2 tenait sans gel.
- L'écho `on` de `tee` ne prouve pas la valeur effective.
- Moment du retour à `auto` inconnu ; F n'a peut-être jamais été effectif.
- Cause non identifiée.
- Non vérifié pour les runs 1 et 2.

### Run 1 (2026-11-26)

- Boot 10:09:11 UTC ; bloc F appliqué vers 11:14:18 CET (jamais relu).
- Charge : travail réel (Codium, 3 terminaux, Chrome 3 à 5 onglets), environ 3 h de pauses (estimation, nature non précisée).
- Fin 21:55:03 UTC (wtmp `[shutdown]`), arrêt volontaire, durée 11:45:52.

### Run 2 (2026-11-27)

- Boot 08:41:17 UTC ; `uptime -s` inchangé à 22:29 CET.
- Cmdline complète, `acpi-cpufreq`, `pm_qos_latency_tolerance_us` = 0 sur nvme0 et nvme1 (vérifiés vers 22:28).
- Bloc F oublié après le boot, réappliqué : début de la répétition 11:17:15, fin du critère 14:17:15 (CET).
- Configuration tenue sans gel sur ≥ 12 h : A à E, avec F actif sur une durée indéterminée (peut-être nulle).
- Thermique (22:28) : Tctl 82,8 °C (acpitz 82 °C), amdgpu edge 68 °C, PPT 63 W, ventilateurs 3600/3700 RPM, NVMe 35,9 °C.
- Seuil de throttling Ryzen 5000H ≈ 95 °C (valeur habituelle, non vérifiée sur ce modèle).
- Coût de `idle=poll` : chaleur, bruit, usure thermique.
- L'utilisateur retrouve un usage de Linux qu'il n'avait pas connu depuis mai 2026.
- Fin 21:46:54 UTC (wtmp `[shutdown]`), arrêt volontaire, durée 13:05:37.

### Run 3 (2026-11-28)

- Boot 00:14:01 UTC ; cmdline conforme, `scaling_driver` = `acpi-cpufreq`.
- Noyau changé (138 → 149), raison inconnue (hypothèse non vérifiée : GRUB démarre par défaut le noyau le plus récent).
- Cmdline complète observée aux runs 3, 4 et 5 : `BOOT_IMAGE=/boot/vmlinuz-6.8.0-149-generic root=UUID=… ro quiet splash tsc=nowatchdog processor.max_cstate=1 idle=poll amd_pstate=disable pcie_aspm=off pcie_port_pm=off nvme_core.default_ps_max_latency_us=0 amdgpu.dcdebugmask=0x10 amdgpu.sg_display=0 amdgpu.runpm=0 vt.handoff=7` (`vt.handoff=7` ajouté par le système).
- Fin 03:04:45 UTC (wtmp `[shutdown]`), arrêt volontaire, durée 2:50:44.

### Run 4 (2026-11-28)

- Boot 09:36:26 UTC ; cmdline relevée par `journalctl -b -1 -k | grep BOOT_IMAGE`, noyau 6.8.0-149.
- Fin 15:22:14 UTC (wtmp `[shutdown]`), arrêt volontaire, durée 05:45:48.

### Run 5 (2026-11-28 → 2026-11-29)

- Boot 16:53:02 UTC ; cmdline relevée dans `/proc/cmdline`, noyau 6.8.0-149.
- Fin 2026-11-29 01:23:32 UTC (wtmp `[shutdown]`), durée 8:30:30.

### Runs 0a et 0b (2026-11-26)

- 0a : boot 08:56:55 UTC, gel n°1, fin du journal 10:33:09 CET (09:33:09 UTC), tenue ≥ 35 min, cmdline conforme, aucun log utile (pas de MCE, AER, erreur `amdgpu`, `nvme` ou `pcie`).
- 0b : boot 09:34:42 UTC, NTFS monté, dernière entrée 11:08:06 CET (10:08:06 UTC), durée estimée 00:33:24.
- 0b : gel avec écran noir et Caps Lock mort ; logs détaillés non relevés.
- Interprétation (hypothèse) : noyau figé sans trace, ce qui oriente vers un blocage bas niveau (CPU, firmware, alimentation, bus).
- journald peut perdre les dernières secondes : l'absence de trace n'est pas une preuve.

## Points tranchés ou corrigés (archive)

- Les réglages Linux (`max_cstate=1`, etc.) ne sont pas la cause racine : Windows gèle aussi (corrigé le 2026-11-28 ; `IDLEDISABLE` est à 1 sur secteur depuis le 2026-10-21, Windows n'était donc pas en configuration par défaut).
- Mai-septembre 2026 : non-usage de Linux, pas rémission (correction de l'utilisateur).
- Thermique : non retenu pour les gels Windows (HWiNFO du 2026-10-21).
- Rôle du bloc F : inconnu, probablement nul ou faible puisque le run 2 tient avec le GPU suspendu (non prouvé).
- Critère « 3 h sans gel » : atteint aux runs 1 et 2, devenu non discriminant.
