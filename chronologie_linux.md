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

### 2026-12-03 Log temperature cpu automatique
Le script de log des temperature cpu est charge automatiquement au boot, par le biai de ~/.config/systemd/user/cpu-temp-logger.service

### 2026-12-03 17:44:00
- Suppression du parametre idle=poll

## 2026-12-03 23:49:00 CET
- ajout de amdgpu.ppfeaturemask=0xffff7fff dans /etc/default/grub


| Debut                   | Version Noyau     | Fin                        | Uptime       | Parametres Grub | Type d'Arrêt | Symptomes                           | Utilisation     |
| ----------------------- | ----------------- | -------------------------- | ------------ | --------------- | ------------ | ----------------------------------- | --------------- |
| 2026-11-25 23:35:24 CET | 6.8.0-138-generic | not recorded               | <= 1h50m49s  |                 |              |                                     |                 |
| 2026-11-26 01:26:13 CET | 6.8.0-138-generic | not recorded               | <= 8h30m42s  |                 |              |                                     |                 |
| 2026-11-26 09:56:55 CET | 6.8.0-138-generic | not recorded               | <= 37m47s    |                 |              |                                     |                 |
| 2026-11-26 10:34:42 CET | 6.8.0-138-generic | not recorded               | <= 34m29s    |                 |              |                                     |                 |

pn_1 = `ro quiet splash tsc=nowatchdog processor.max_cstate=1 idle=poll amd_pstate=disable pcie_aspm=off pcie_port_pm=off nvme_core.default_ps_max_latency_us=0 amdgpu.dcdebugmask=0x10 amdgpu.sg_display=0 amdgpu.runpm=0 vt.handoff=7`
pn_2 = pn_1 sans `idle=poll` = `ro quiet splash tsc=nowatchdog processor.max_cstate=1 amd_pstate=disable pcie_aspm=off pcie_port_pm=off nvme_core.default_ps_max_latency_us=0 amdgpu.dcdebugmask=0x10 amdgpu.sg_display=0 amdgpu.runpm=0 vt.handoff=7`
pn_3 = pn_2 + `amdgpu.ppfeaturemask=0xffff7fff` = `ro quiet splash tsc=nowatchdog processor.max_cstate=1 amd_pstate=disable pcie_aspm=off pcie_port_pm=off nvme_core.default_ps_max_latency_us=0 amdgpu.dcdebugmask=0x10 amdgpu.sg_display=0 amdgpu.runpm=0 amdgpu.ppfeaturemask=0xffff7fff vt.handoff=7`
pn_4 = pn_3 + `idle=poll` = `ro quiet splash tsc=nowatchdog idle=poll processor.max_cstate=1 amd_pstate=disable pcie_aspm=off pcie_port_pm=off nvme_core.default_ps_max_latency_us=0 amdgpu.dcdebugmask=0x10 amdgpu.sg_display=0 amdgpu.runpm=0 amdgpu.ppfeaturemask=0xffff7fff vt.handoff=7`
pn_5 = pn_3 + `cpufreq.default_governor=performance` = `ro quiet splash tsc=nowatchdog processor.max_cstate=1 amd_pstate=disable pcie_aspm=off pcie_port_pm=off nvme_core.default_ps_max_latency_us=0 amdgpu.dcdebugmask=0x10 amdgpu.sg_display=0 amdgpu.runpm=0 amdgpu.ppfeaturemask=0xffff7fff cpufreq.default_governor=performance vt.handoff=7`
pn_6 = pn_5 + `idle=poll` = `ro quiet splash tsc=nowatchdog idle=poll processor.max_cstate=1 amd_pstate=disable pcie_aspm=off pcie_port_pm=off nvme_core.default_ps_max_latency_us=0 amdgpu.dcdebugmask=0x10 amdgpu.sg_display=0 amdgpu.runpm=0 amdgpu.ppfeaturemask=0xffff7fff cpufreq.default_governor=performance vt.handoff=7`
=                            ro quiet splash tsc=nowatchdog processor.max_cstate=1 amd_pstate=disable pcie_aspm=off pcie_port_pm=off nvme_core.default_ps_max_latency_us=0 amdgpu.dcdebugmask=0x10 amdgpu.sg_display=0 amdgpu.runpm=0 amdgpu.ppfeaturemask=0xffff7fff cpufreq.default_governor=performance vt.handoff=7



| Debut                   | Version Noyau     | Fin                        | Uptime      | Param | Type d'Arrêt | Symptomes                                 | Utilisation                                             | Alimentation |
| ----------------------- | ----------------- | -------------------------- | ----------- | ----- | ------------ | ----------------------------------------- | ------------------------------------------------------- | ------------ |
| 2026-11-26 11:09:11 CET | 6.8.0-138-generic | 2026-11-26 22:55:03 CET    | 11h45m52s   | pn_1  | volontaire   |                                           | legere a modere                                         | Secteur      |
| 2026-11-27 09:41:17 CET | 6.8.0-138-generic | 2026-11-27 22:46:54 CET    | 13h05m37s   | pn_1  | volontaire   |                                           | legere a modere                                         | Secteur      |
| 2026-11-28 01:14:01 CET | 6.8.0-149-generic | 2026-11-28 04:04:45 CET    | 2h50m44s    | pn_1  | volontaire   |                                           | legere a modere                                         | Secteur      |
| 2026-11-28 10:36:26 CET | 6.8.0-149-generic | 2026-11-28 16:22:14 CET    | 5h45m48s    | pn_1  | volontaire   |                                           | legere a modere                                         | Secteur      |
| 2026-11-28 17:53:02 CET | 6.8.0-149-generic | 2026-11-29 02:23:32 CET    | 8h30m30s    | pn_1  | volontaire   |                                           | legere a modere                                         | Secteur      |
| 2026-11-29 10:39:49 CET | 6.8.0-149-generic | 2026-11-30 01:32:18 CET    | 14h52m29s   | pn_1  | volontaire   |                                           | legere a modere                                         | Secteur      |
| 2026-11-30 11:05:24 CET | 6.8.0-149-generic | 2026-12-01 16:56:49 CET    | 29h51m25s   | pn_1  | volontaire   |                                           | legere a modere                                         | Secteur      |
| 2026-12-01 18:23:34 CET | 6.8.0-149-generic | 2026-12-02 00:35:35 CET    | 6h12m01s    | pn_1  | volontaire   |                                           | legere a modere                                         | Secteur      |
| 2026-12-02 10:08:16 CET | 6.8.0-149-generic | 2026-12-02 16:22:45 CET    | 6h14m29s    | pn_1  | volontaire   |                                           | legere a modere                                         | Secteur      |
| 2026-12-02 16:49:44 CET | 6.8.0-149-generic | 2026-12-03 02:16:25 CET    | 9h26m41s    | pn_1  | volontaire   |                                           | legere a modere                                         | Secteur      |
| 2026-12-03 03:49:29 CET | 6.8.0-149-generic | 2026-12-03 07:42:07 CET    | 3h52m38s    | pn_1  | volontaire   |                                           | legere a modere                                         | Secteur      |
| 2026-12-03 12:25:34 CET | 6.8.0-149-generic | 2026-12-03 15:40:20 CET    | 3h14m46s    | pn_1  | volontaire   |                                           | legere a modere                                         | Secteur      |
| 2026-12-03 17:04:55 CET | 6.8.0-149-generic | 2026-12-03 17:45:50 CET    | 40m55s      | pn_1  | volontaire   |                                           | legere a modere                                         | Secteur      |
| 2026-12-03 17:46:10 CET | 6.8.0-149-generic | >= 2026-12-03 17:52:15 CET | >= 6m05s    | pn_2  | force        | Freeze                                    | legere a modere                                         | Secteur      |
| 2026-12-03 17:54:49 CET | 6.8.0-149-generic | 2026-12-03 17:58:24 CET    | 3m35s       | pn_2  | volontaire   |                                           | legere a modere                                         | Secteur      |
| 2026-12-03 19:13:07 CET | 6.8.0-149-generic | >= 2026-12-03 19:47:09 CET | >= 34m02s   | pn_2  | force        | freeze                                    | legere a modere                                         | Secteur      |
| 2026-12-03 19:48:46 CET | 6.8.0-149-generic | 2026-12-03 20:25:21 CET    | 36m35s      | pn_2  | volontaire   |                                           | legere a modere                                         | Secteur      |
| 2026-12-03 22:42:46 CET | 6.8.0-149-generic | >= 2026-12-03 23:00:03 CET | >= 17m17s   | pn_2  | force        | Freeze                                    | legere a modere                                         | Secteur      |
| 2026-12-03 23:01:18 CET | 6.8.0-149-generic | >= 2026-12-03 23:21:47 CET | >= 20m29s   | pn_2  | force        | Freeze, ecran noir                        | legere a modere                                         | Secteur      |
| 2026-12-04 11:43:13 CET | 6.8.0-149-generic | >= 2026-12-04 13:14:34 CET | >= 1h31m21s | pn_3  | force        | freeze                                    | legere a modere                                         | Secteur      |
| 2026-12-04 13:15:59 CET | 6.8.0-149-generic | >= 2026-12-04 13:43:51 CET | >= 27m52s   | pn_3  | Force        | freeze                                    | legere a modere                                         | Secteur      |
| 2026-12-05 01:48:28 CET | 6.8.0-149-generic | 2026-12-05 02:06:48 CET    | 18m20s      | pn_3  | volontaire   | Fenetre terminal refuse de s'ouvrir       | legere                                                  | Secteur      |
| 2026-12-05 10:20:58 CET | 6.8.0-149-generic | 2026-12-05 13:24:04 CET    | 3h03m06s    | pn_4  | volontaire   |                                           | legere a modere                                         | Secteur      |
| 2026-12-05 15:37:51 CET | 6.8.0-149-generic | 2026-12-05 19:39:16 CET    | 4h01m25s    | pn_4  | volontaire   |                                           | legere a modere                                         | Secteur      |
| 2026-12-05 19:39:37 CET | 6.8.0-149-generic | 2026-12-05 19:47:31 CET    | 7m54s       | pn_3  | volontaire   |                                           | legere                                                  | secteur      |
| 2026-12-05 19:47:54 CET | 6.8.0-149-generic | 2026-12-06 02:32:21 CET    | 6h44m27s    | pn_5  | volontaire   |                                           | legere a modere                                         | secteur      |
| 2026-12-06 11:14:55 CET | 6.8.0-149-generic | >= 2026-12-06 12:18:36 CET | >= 1h03m41s | pn_5  | force        | freeze, caps lock bloque, son video coupe | codium, terminal, chrome, youtube                       | secteur      |
| 2026-12-06 12:20:34 CET | 6.8.0-149-generic | >= 2026-12-06 12:33:20 CET | >= 12m46s   | pn_5  | force        | freze, capslock bloque                    | codium, terminal, chrome                                | secteur      |
| 2026-12-06 12:35:53 CET | 6.8.0-149-generic | 2026-12-06 19:18:28 CET    | 6h42m35s    | pn_6  | volontaire   |                                           | codium, terminal, chrome, youtube, programmation opengl | secteur      |
| 2026-12-06 21:23:32 CET | 6.8.0-149-generic | 2026-12-07 00:24:27 CET    | 3h00m55s    | pn_5  | volontaire   |                                           | codium, terminal, chrome, youtube, rpogrammation opengl | secteur      |
| 2026-12-07 11:36:11 CET | 6.8.0-149-generic | 2026-12-07 11:41:10 CET    | 4m59s       | pn_6  | volontaire   |                                           | terminal, chrome                                        | secteur      |
| 2026-12-07 12:20:14 CET | 6.8.0-149-generic | 2026-12-07 13:04:43 CET    | 44m29s      | pn_6  | volontaire   |                                           | terminal, codium, chrome                                | secteur      |
| 2026-12-07 13:22:47 CET | 6.8.0-149-generic | ongoing                    | 4m53s       |       |              |                                           |                                                         | secteur             |
