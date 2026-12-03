# Diagnostic freezes Linux – état au 03/12/2026

## Machine
- ASUS ROG Strix G713QM, Ryzen 9 5900HX, RTX 3060 Mobile (ne pilote aucun écran), iGPU AMD Cezanne (écran interne + HDMI)
- BIOS G713QM.331 (dernière version). Alimentation d'origine jamais testée. Hors garantie.
- Dual boot : Windows 11 25H2 sur Samsung MZVLQ512HBLU ; Ubuntu 22.04 (noyaux 6.8.0-138 et 149) sur Kingston NV1 1 To (sans DRAM, HMB 64 Mo, firmware S8B40103), qui héberge aussi l'EFI Linux et la partition NTFS `DocumentsSSD`.

## Symptômes
- Freezes totaux : écran noir, pas de ping, pas de SSH, caps lock inactif (la plupart du temps ; quelques cas possiblement différents, non précisés).
- Historique : instabilité initiale, ~2 ans stables, nouvelle instabilité depuis quelques mois. Avant correctif : plusieurs freezes par jour (7 freezes entre le 24 et le 26 nov avec le noyau 138, ≤ ~15 h cumulées).
- Tests matériels (memtest, etc.) sans anomalie.
- Journal systemd purgé trop vite ; sauts RTC dus au dual boot.
- Le journal du boot freezé (`journalctl -b -2`) s'arrête sur du bruit bénin (geoclue, update-notifier, chrome DEPRECATED_ENDPOINT, gnome-keyring), sans précurseur : inexploitable. Les `(EE) drmmode_do_crtc_dpms` apparaissent au démarrage de session, probablement sans rapport.

## Configuration stable (≈99 h de sessions propres, noyaux 138 et 149, NTFS non monté automatiquement)

`quiet splash tsc=nowatchdog processor.max_cstate=1 idle=poll amd_pstate=disable pcie_aspm=off pcie_port_pm=off nvme_core.default_ps_max_latency_us=0 amdgpu.dcdebugmask=0x10 amdgpu.sg_display=0 amdgpu.runpm=0 vt.handoff=7`


## Premier retrait testé : `idle=poll` seul
- Cmdline testé : identique ci-dessus, sans `idle=poll`.
- Résultat : freeze au bout d'environ 5 min 35 s (écran noir, caps lock inactif), noyau 149.
- Vérifications : pilote cpuidle = `acpi_idle` ; le dossier `/sys/devices/system/cpu/cpu0/cpuidle/` n'existe pas.
  - Interprétation (inférence, non vérifiée dans le code noyau) : cohérent avec `max_cstate=1` effectif, aucun état cpuidle enregistré, inactivité par HLT.

## Conclusions
- Établi : l'hypothèse « version du noyau » est réfutée (138 stable avec les paramètres).
- Établi : le freeze survient sans `idle=poll`, avec C-states limités à C1/HLT.
- Affaibli fortement : la piste « C-states profonds (C2/CC6) ».
- Hypothèse restante : le problème viendrait de l'inactivité des cœurs en HLT (horloge coupée) et de son interaction avec SMU/fabric/iGPU, plutôt que de la profondeur d'état. Non démontré.
- Contre la piste alimentation : `idle=poll` augmente la consommation moyenne sans freeze. Un défaut sur les transitions de charge (idle → actif) reste compatible avec les données.
- Limite statistique : un seul freeze. Avec ~2 h de moyenne avant correctif, P(freeze avant 5,6 min) ≈ 4 %, donc évènement notable mais non concluant seul.
- Pistes non écartées : gfxoff / power gating / PSR de l'iGPU (les paramètres amdgpu actifs ne désactivent pas gfxoff), Kingston NV1 (peu probable seule : un blocage NVMe laisserait ping/clavier fonctionner), veille s2idle (aucun paramètre ne la traite), NTFS (peu probable).

## Prochaine action (une seule à la fois)
Refaire jusqu'à 3 boots avec le cmdline sans `idle=poll`, noter heure du boot et heure du freeze, sans rien changer d'autre.
- Freezes systématiques en quelques minutes : le bisect des autres paramètres devient rapide.
- Une session tient plusieurs heures : le cas des 5 min était isolé.

## Suite envisagée (après la mesure ci-dessus)
1. **Test Windows** (discriminant) : usage de plusieurs heures sans freeze → cause plutôt côté Linux ; sinon plutôt matérielle. Non précisé si déjà fait en usage comparable.
2. Sans `max_cstate` ni `idle=poll`, ajouter `amdgpu.ppfeaturemask=0xffff7fff` (désactive gfxoff) pour isoler l'iGPU.
3. BIOS : désactiver « Global C-State Control » si exposé (souvent masqué sur ROG).
4. Retrait des autres paramètres un par un : `nvme_core.default_ps_max_latency_us=0`, puis amdgpu, puis PCIe ; NTFS en dernier, après désactivation du démarrage rapide Windows.
