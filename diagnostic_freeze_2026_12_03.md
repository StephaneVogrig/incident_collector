# Diagnostic freezes Linux – état au 03/12/2026 (fin de session)

## Machine
- ASUS ROG Strix G713QM, Ryzen 9 5900HX, RTX 3060 Mobile (ne pilote aucun écran), iGPU AMD Cezanne (écran interne + HDMI)
- BIOS G713QM.331 (dernière version). Alimentation d'origine jamais testée. Hors garantie.
- Dual boot : Windows 11 25H2 sur Samsung MZVLQ512HBLU ; Ubuntu 22.04 (noyaux 6.8.0-138 et 149) sur Kingston NV1 1 To (sans DRAM, HMB 64 Mo, firmware S8B40103), qui héberge aussi l'EFI Linux et la partition NTFS `DocumentsSSD`.

## Symptômes
- Freezes totaux : écran noir, pas de ping, pas de SSH, caps lock inactif (confirmé pour les 4 freezes récents).
- Historique : instabilité initiale, ~2 ans stables, nouvelle instabilité depuis quelques mois. Avant correctif : 7 freezes entre le 24 et le 26 nov (noyau 138), exposition ≤ ~15 h (borne haute, donc taux d'avant = minimum ≥ ~0,5/h, non comparable au taux actuel).
- Tests matériels (memtest, etc.) sans anomalie.
- Journal du boot freezé inexploitable (s'arrête sur du bruit bénin, aucun précurseur). Journal systemd purgé trop vite
- Sauts RTC dus au dual boot.

## Configuration stable (≈99 h de sessions propres, noyaux 138 et 149, NTFS non monté automatiquement)
`quiet splash tsc=nowatchdog processor.max_cstate=1 idle=poll amd_pstate=disable pcie_aspm=off pcie_port_pm=off nvme_core.default_ps_max_latency_us=0 amdgpu.dcdebugmask=0x10 amdgpu.sg_display=0 amdgpu.runpm=0 vt.handoff=7`

## Test sans `idle=poll` (même cmdline sans ce seul paramètre, noyau 149)
Sessions, durées exactes à ≤ 10 s près (sous-estimation) :
- 05:35 → freeze
- 34:02 → freeze
- 17:17 → freeze
- 19:29 → freeze
- 36:35 → arrêt volontaire (donnée censurée)
Total : ~113 min d'exposition, 4 freezes, soit ~2,1 freezes/h, MTBF ≈ 28 min (IC 95 % ≈ 11–100 min). Compatible avec un taux constant sans délai minimal.

## Conclusions
- Établi : « version du noyau » réfutée (138 stable avec les paramètres).
- Établi : `idle=poll` est ce qui empêche les freezes (0 en ~99 h vs ~2/h sans). Les autres paramètres actifs ne protègent pas à eux seuls.
- Établi : le freeze survient avec C-states limités à C1/HLT (cpuidle = acpi_idle, pas de dossier cpuidle/ ; interprétation non vérifiée dans le code noyau). Piste « C-states profonds » fortement affaiblie.
- Hypothèse non démontrée : problème lié à l'inactivité en HLT (horloge coupée) et son interaction avec SMU/fabric/iGPU. Un défaut sur les transitions de charge reste compatible. Piste alimentation affaiblie (idle=poll augmente la conso sans freeze).
- Non écartées : gfxoff / power gating / PSR de l'iGPU (aucun paramètre actif ne désactive gfxoff), Kingston NV1 (peu probable seule), s2idle, NTFS (peu probable).
- Erreur de méthode corrigée : retirer des paramètres un par un n'est informatif que depuis la config stable (avec idle=poll). Sans idle=poll, la seule démarche informative est d'ajouter des correctifs.

## Prochaine action (une seule)
Cmdline sans `idle=poll`, avec ajout de `amdgpu.ppfeaturemask=0xffff7fff` (désactive gfxoff), rien d'autre changé. Noter heure du boot, heure du freeze, et ce que fait la machine à ce moment (inactive, vidéo, charge).
- Freeze : gfxoff seul ne suffit pas, passer à la suite.
- Session propre : < 60 min non concluant ; 60–90 min ambigu ; ≥ 2 h (P(hasard) ≈ 1,4 % au MTBF de 28 min, ≈ 13 % si le vrai MTBF était 1 h) = amélioration probable.

## Suite si échec
1. BIOS : désactiver « Global C-State Control » si exposé (souvent masqué sur ROG).
2. Test Windows de plusieurs heures, sous charge comparable (discriminant matériel/logiciel). Non précisé si déjà fait.
3. Identification du jeu minimal : retrait paramètre par paramètre depuis la config stable uniquement (avec idle=poll) : `nvme_core.default_ps_max_latency_us=0`, puis amdgpu, puis PCIe ; NTFS en dernier, après désactivation du démarrage rapide Windows.

## Données manquantes
- Activité de la machine au moment des freezes.
- Point commun éventuel avec les freezes « possiblement différents » mentionnés dans l'historique.
- Test Windows déjà fait ou non.

## Note pratique
`idle=poll` maintient les cœurs à 100 % : consommation, température et usure du ventirad. À considérer comme contournement temporaire.
