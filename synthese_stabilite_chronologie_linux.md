# Chronologie des incidents et test sous Linux

Mise à jour : 2026-12-01.
Complète `synthese-stabilite.md`.
Contenu chronologique des boots linux.

Noyau : série 6.8 depuis septembre 2024.
En 2026, les « crash » courts apparaissent dès les premiers boots sous 6.8.0-107 (après -106, stable en mars-avril), mais aussi sous -111 et -117 (alternés en mai).
Détail des blocs noyau dans `wtmp` ; frontière exacte entre noyaux incertaine (heures peu fiables).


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

### Boot 2026-11-25 22:27:18 CET - unclean
- Noyau : 6.8.0-138-generic
- Parametre noyau : `ro quiet splash tsc=nowatchdog processor.max_cstate=1 vt.handoff=7`
- Dernière entrée journalctl : 23:31:56 CET
- Uptime : ≥ 01:04:38
- Arrêt : forcé

### Boot 2026-11-25 23:35:24 CET - unclean
- Noyau : 6.8.0-138-generic
- Parametre noyau : `ro quiet splash tsc=nowatchdog processor.max_cstate=1 vt.handoff=7`
- Dernière entrée journalctl : 23:35:55 CET
- Uptime : ≥ 00:00:31
- Arrêt : forcé
- le journal s'arrête sur des warnings gnome-shell d'initialisation des raccourcis clavier, sans message d'arrêt

### Boot 2026-11-26 01:26:13 CET - unclean
- Noyau : 6.8.0-138-generic
- Parametre noyau : `ro quiet splash tsc=nowatchdog processor.max_cstate=1 vt.handoff=7`
- Dernière entrée journalctl : 01:47:04 CET
- Uptime : ≥ 00:20:51
- Arrêt : forcé

### Boot 2026-11-26 09:56:55 CET - Essai 0a
- Noyau : 6.8.0-138-generic
- Parametre noyau : `ro quiet splash tsc=nowatchdog processor.max_cstate=1 vt.handoff=7`
- Freeze
- aucun log utile (pas de MCE, AER, erreur `amdgpu`, `nvme` ou `pcie`).
- Dernière entrée journalctl : 10:33:09 CET
- Uptime : ≥ 00:36:14
- Arrêt : forcé

### Boot 2026-11-26 10:34:42 CET - Essai 0b
- Noyau : 6.8.0-138-generic
- Parametre noyau : `ro quiet splash tsc=nowatchdog processor.max_cstate=1 vt.handoff=7`
- NTFS monté
- Freeze avec écran noir et Caps Lock mort ; logs détaillés non relevés.
- Dernière entrée journalctl : 11:08:06 CET.
- Uptime : ≥ 00:33:24
- Arrêt : forcé

### Boot 2026-11-26 11:09:11 CET - Essai Run 1
- Noyau : 6.8.0-138-generic
- Boot 10:09:11 UTC ; bloc F appliqué vers 11:14:18 CET (jamais relu).
- Charge : travail réel (Codium, 3 terminaux, Chrome 3 à 5 onglets), environ 3 h de pauses (estimation, nature non précisée).
- Fin : 2026-11-26 22:55:03 CET (wtmp `[shutdown]`)
- Uptime : 11:45:52
- Arrêt : volontaire.

### Boot 2026-11-27 09:41:17 CET - Essai 1 Run 2
- Noyau : 6.8.0-138-generic
- Parametre noyau : `ro quiet splash tsc=nowatchdog processor.max_cstate=1 idle=poll amd_pstate=disable pcie_aspm=off pcie_port_pm=off nvme_core.default_ps_max_latency_us=0 amdgpu.dcdebugmask=0x10 amdgpu.sg_display=0 amdgpu.runpm=0 vt.handoff=7`
- `acpi-cpufreq`, `pm_qos_latency_tolerance_us` = 0 sur nvme0 et nvme1 (vérifiés vers 22:28).
- Bloc F oublié après le boot, réappliqué : début de la répétition 11:17:15, fin du critère 14:17:15 (CET).
- Configuration tenue sans gel sur ≥ 12 h : A à E, avec F actif sur une durée indéterminée (peut-être nulle).
- Thermique (22:28) : Tctl 82,8 °C (acpitz 82 °C), amdgpu edge 68 °C, PPT 63 W, ventilateurs 3600/3700 RPM, NVMe 35,9 °C.
- Seuil de throttling Ryzen 5000H ≈ 95 °C (valeur habituelle, non vérifiée sur ce modèle).
- Coût de `idle=poll` : chaleur, bruit, usure thermique.
- L'utilisateur retrouve un usage de Linux qu'il n'avait pas connu depuis mai 2026.
- Fin : 2026-11-27 22:46:54 CET (wtmp `[shutdown]`)
- Uptime : 13:05:37
- Arrêt : volontaire.

### Boot 2026-11-28 01:14:01 CET - Essai 1 Run 3
- Noyau : 6.8.0-149-generic.
- Parametre noyau : `ro quiet splash tsc=nowatchdog processor.max_cstate=1 idle=poll amd_pstate=disable pcie_aspm=off pcie_port_pm=off nvme_core.default_ps_max_latency_us=0 amdgpu.dcdebugmask=0x10 amdgpu.sg_display=0 amdgpu.runpm=0 vt.handoff=7`
- `scaling_driver` = `acpi-cpufreq`.
- noyau change sans intervention de l'utilisateur, raison inconnue (hypothèse non vérifiée : GRUB démarre par défaut le noyau le plus récent).
- Fin : 2026-11-28 04:04:45 CET (wtmp `[shutdown]`)
- Uptime : 2:50:44
- Arrêt : volontaire.

### Boot 2026-11-28 10:36:26 CET - Essai 1 Run 4
- Noyau 6.8.0-149-generic
- Parametre noyau : `ro quiet splash tsc=nowatchdog processor.max_cstate=1 idle=poll amd_pstate=disable pcie_aspm=off pcie_port_pm=off nvme_core.default_ps_max_latency_us=0 amdgpu.dcdebugmask=0x10 amdgpu.sg_display=0 amdgpu.runpm=0 vt.handoff=7`
- 2026-11-28 16:22:14 CET (wtmp `[shutdown]`)
- Uptime 05:45:48
- Arrêt : volontaire.

### Boot 2026-11-28 17:53:02 CET - Essai 1 Run 5
- Noyau : 6.8.0-149-generic
- Parametre noyau : `ro quiet splash tsc=nowatchdog processor.max_cstate=1 idle=poll amd_pstate=disable pcie_aspm=off pcie_port_pm=off nvme_core.default_ps_max_latency_us=0 amdgpu.dcdebugmask=0x10 amdgpu.sg_display=0 amdgpu.runpm=0 vt.handoff=7`
- Fin : 2026-11-29 02:23:32 CET (wtmp `[shutdown]`)
- Uptime : 8:30:30.
- Arrêt : volontaire.

### Boot 2026-11-29 10:39:49 CET - Essai 1 Run 6
- Noyau 6.8.0-149-generic
- Parametre noyau : `ro quiet splash tsc=nowatchdog processor.max_cstate=1 idle=poll amd_pstate=disable pcie_aspm=off pcie_port_pm=off nvme_core.default_ps_max_latency_us=0 amdgpu.dcdebugmask=0x10 amdgpu.sg_display=0 amdgpu.runpm=0 vt.handoff=7`
- Fin : 2026-11-30 01:32:18 CET
- Uptime : 14:52:29
- Arrêt : volontaire

### Boot 2026-11-30 11:05:24 CET - Essai 1 Run 7
- Noyau 6.8.0-149-generic
- Parametre noyau : `ro quiet splash tsc=nowatchdog processor.max_cstate=1 idle=poll amd_pstate=disable pcie_aspm=off pcie_port_pm=off nvme_core.default_ps_max_latency_us=0 amdgpu.dcdebugmask=0x10 amdgpu.sg_display=0 amdgpu.runpm=0 vt.handoff=7`
- Fin :2026-12-01 16:56:49 CET
- Uptime : 29:51:25
- Arrêt : Volontaire


### 2026-12-03 Log temperature cpu automatique
Le script de log des temperature cpu est charge automatiquement au boot, par le biai de ~/.config/systemd/user/cpu-temp-logger.service


### 2026-12-03 17:44:00 Suppression du parametre idle=poll

### Boot 2026-12-03 17:46:10 CET - Sans `idle=poll` => Freeze
- Noyau 6.8.0-149-generic
- Parametre noyau : `ro quiet splash tsc=nowatchdog processor.max_cstate=1 amd_pstate=disable pcie_aspm=off pcie_port_pm=off nvme_core.default_ps_max_latency_us=0 amdgpu.dcdebugmask=0x10 amdgpu.sg_display=0 amdgpu.runpm=0 vt.handoff=7`
- Fin : >= 2026-12-03 17:52:15 CET = dernier enregistrement temperature.log
- Uptime : >= 00:05:35
- Arrêt : Freeze - force

### Boot 2026-12-03 17:54:49 CET
- Noyau 6.8.0-149-generic

- Fin : 2026-12-03 17:58:24 CET
### Boot 2026-12-03 19:13:07 CET - Sans `idle=poll` => Freeze
- Noyau 6.8.0-149-generic
- Parametre noyau : `ro quiet splash tsc=nowatchdog processor.max_cstate=1 amd_pstate=disable pcie_aspm=off pcie_port_pm=off nvme_core.default_ps_max_latency_us=0 amdgpu.dcdebugmask=0x10 amdgpu.sg_display=0 amdgpu.runpm=0 vt.handoff=7`
- Fin : >= 2026-12-03 19:47:09 CET = dernier enregistrement temperature.log
- Uptime : >= 00:34:02
- Arrêt : Freeze - force

### Boot 2026-12-03 19:48:46 CET - Sans `idle=poll`
- Noyau 6.8.0-149-generic
- Parametre noyau : `ro quiet splash tsc=nowatchdog processor.max_cstate=1 amd_pstate=disable pcie_aspm=off pcie_port_pm=off nvme_core.default_ps_max_latency_us=0 amdgpu.dcdebugmask=0x10 amdgpu.sg_display=0 amdgpu.runpm=0 vt.handoff=7`
- Fin : 2026-12-03 20:25:21 CET
- Uptime : 00:36:35
- Arrêt : volontaire

### Boot 2026-12-03 22:42:46 CET - Sans `idle=poll` => Freeze
- Noyau 6.8.0-149-generic
- Parametre noyau : `ro quiet splash tsc=nowatchdog processor.max_cstate=1 amd_pstate=disable pcie_aspm=off pcie_port_pm=off nvme_core.default_ps_max_latency_us=0 amdgpu.dcdebugmask=0x10 amdgpu.sg_display=0 amdgpu.runpm=0 vt.handoff=7`
- Fin : >= 2026-12-03 23:00:03 CET
- Uptime : 00:17:17
- Arrêt : Freeze - force

### Boot 2026-12-03 23:01:18 CET - Sans `idle=poll` => Freeze, ecran noir
- Noyau 6.8.0-149-generic
- Parametre noyau : `ro quiet splash tsc=nowatchdog processor.max_cstate=1 amd_pstate=disable pcie_aspm=off pcie_port_pm=off nvme_core.default_ps_max_latency_us=0 amdgpu.dcdebugmask=0x10 amdgpu.sg_display=0 amdgpu.runpm=0 vt.handoff=7`
- Fin : >= 2026-12-03 23:21:47 CET
- Uptime : >= 00:19:29
- Arrêt : Freeze, ecran noir - force

## 2026-12-03 23:49:00 CET
- ajout de amdgpu.ppfeaturemask=0xffff7fff dans /etc/default/grub
