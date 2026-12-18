# Diagnostic freezes Linux

Etat au 07/12/2026 après test `nomodeset` live

## 1. Consignes de collaboration

- Une étape, une action à la fois ; attendre le retour de l'utilisateur avant d'enchaîner.
- Ne pas proposer plusieurs pistes en même temps.
- Réponses concises, objectives
- distinguer faits / consensus / hypothèses
- signaler incohérences et angles morts.

## 2. Machine
- ASUS ROG Strix G713QM, Ryzen 9 5900HX, RTX 3060 Mobile (ne pilote aucun écran), iGPU AMD Cezanne (écran interne + HDMI, PCI 06:00.0).
- BIOS G713QM.331 (dernière version). Alimentation d'origine jamais testée. Hors garantie.
- Dual boot : Windows 11 25H2 sur Samsung MZVLQ512HBLU ; Ubuntu 22.04 (noyaux 6.8.0-138 et 149) sur Kingston NV1 1 To (sans DRAM, HMB 64 Mo, firmware S8B40103), qui héberge aussi l'EFI Linux et la partition NTFS `DocumentsSSD`.
- cpufreq : acpi-cpufreq, governor schedutil (cohérent avec amd_pstate=disable).
- Secure Boot actif ; lockdown [integrity] (écriture MSR bloquée).
- Usage habituel : Codium, Chrome, terminaux, pas de jeux.

## 3. Symptôme
- Freeze total : écran noir, pas de ping, pas de SSH, caps lock inactif (4 freezes récents ; pn_5 : caps lock bloqué, son coupé au 1er).
- Tests matériels (memtest, etc.) sans anomalie.
- Journal des boots freezés inexploitable (s'arrête sur du bruit bénin). Journal systemd purgé trop vite.
- Sauts RTC dus au dual boot.
- Une seule trace noyau précédant un freeze dans tout le dossier : live 7.0, série 2, boot 3 : `amdgpu 0000:06:00.0: SMU: No response msg_reg: 15 resp_reg: 0` (+ `in params:00000000`) à 39,9 s puis toutes les ~5 s jusqu'à ~88 s ; `ldconfig` bloqué >54 s. Absente des autres freezes live.
- Le noyau journalisait encore jusqu'à ~88 s : le système n'est pas mort instantanément. Message SMU n°15 non identifié (table v12 non vérifiée).

## 4. Résultat central (live USB Ubuntu 26.04.1, noyau 7.0.0-30, Verbatim 64 Go, aucune installation)

### Bilan cumulé (non randomisé, paramètres variables selon séries)
- **Sans `idle=poll` : 14 freezes / 15 boots** (dont 4/4 avec `nomodeset` seul).
- **Avec `idle=poll` seul : 1 / 6** (le « freeze » est un écran noir + caps lock inerte, boot 5 ; compté comme freeze par prudence).
- Fisher exact unilatéral : p ≈ 0,002 (1 freeze compté) ; encore plus faible si le boot 5 n'est pas un gel.
- Lecture : `idle=poll` réduit fortement le taux ; « supprime » non démontré (1/6).
- `idle=poll` agit sur le CPU, pas sur le SMU : mécanisme inexpliqué (effet de timing ou blocage de transitions d'état : non testé).
- Test supplémentaire `idle=poll` seul jugé peu utile (contraste déjà net ; il manque un mécanisme, pas de la précision).

### Détail des séries (sans `quiet splash`)
- **Série 1** (aucun paramètre ajouté) : sans `idle=poll` 4/4 freezes à ~8 s, stade casper-bottom (SSL certificate / APT cache cdrom / console keyboard) ; `idle=poll` : 1/1 boot propre.
- **Série 2** `processor.max_cstate=1` seul (paramètres exacts à confirmer) : 2 freezes / 3 (boot 1 stade systemd après `snapd.hold.service`, sans trace SMU visible ; boot 3 avec erreurs SMU ci-dessus) ; boot 2 propre, ~8 min d'usage. Un boot propre sans `idle=poll` existe : le gel n'est pas systématique.
- **Série 3** : `ppfeaturemask=0xfff73fff` seul (bit 15 GFXOFF effacé) 4/4 freezes, caps lock inopérant ; `idle=poll` seul 2/2 propres (`ppfeaturemask` défaut lu = `0xfff7bfff` ; SMU initialisé sans erreur ; amdgpu init à ~26 s).
- **Série 4 `nomodeset` seul : 4/4 freezes**, caps lock inopérant. Derniers messages : écran noir (boot 1) ; `Begin: Creating debconf-communicate fifo mechanism ... [7.47] evm: overlay not supported` ; `Begin: Setting up console keyboard...` ; `Get:5 file:/cdrom resolute/restricted amd64 Packages [14.5 kB]`.
- **Série 5 `idle=poll` seul** : boot 5 écran noir, caps lock inopérant ; boots 6 et 7 propres (`dmesg | grep -i smu` : seulement « detected ip block number 4 <smu_v12_0_0> » et « SMU is initialized successfully! », amdgpu init à 51,1 s puis 25,7 s : durée variable).

### Conclusions établies par le live
- Cause indépendante de la base 6.8, d'Ubuntu 22.04, de l'installation et de la configuration utilisateur (même matériel/BIOS toutefois).
- **amdgpu n'est pas condition nécessaire** (`nomodeset` : 4/4 freezes). Réserve : non-initialisation d'amdgpu non vérifiée (pas de dmesg sur boots gelés). `nomodeset` modifie aussi le timing.
- L'erreur SMU (vue 1 fois) est très probablement un symptôme, pas une cause.
- Points de blocage variables (casper, debconf, apt, systemd) : pas de composant déterministe ; gel aléatoire à taux élevé pendant une phase d'activité I/O et de transitions idle/actif (boot).
- Suspects restants : CPU / idle / fabric, chipset, NVMe (casper sonde `nvme1n1p4`, Kingston NV1), USB (clé live), alimentation.
- Biais possible : le live USB (I/O squashfs lourd) est commun à tous ces boots et peut amplifier le taux ; ne suffit pas à tout expliquer car l'installation gèle aussi en usage actif sans cette charge.
- Caveat caps lock : au tout début du boot, un caps lock inerte ne prouve pas un gel total (LED pilotée par le noyau/input). Vaut pour tous les « écrans noirs » (nomodeset 1, série 3 boot 1, série 5 boot 5). Gel total confirmé seulement sur boots avancés.

## 5. Installation Ubuntu 22.04

### Chronologie
- Premier freeze 11/04/2026 (noyau 107, après 6 h 52 propres le 10/04).
- Épisode 1 avril-mai : « not recorded » sous 107, 110, 111, 117 ; pic 18-19/05 (dizaines de sessions de 1-5 min, essais de pilotes).
- Phase calme 27/05 → 05/09 (~180 h, noyaux 111/117/124), **sans `idle=poll`**, aucun freeze.
- Épisode 2 septembre-décembre : 06/09 (boot 136), 30/09, 10-11/10, 23-24/10, 24-26/11 (7 freezes, noyau 138, exposition ≤ ~15 h), tests pn_2/pn_3 les 03-05/12, pn_5 le 06/12 (2 freezes).
- Freezes groupés en phases actives/calmes ; déclencheur inconnu. Taux non stationnaire, même au sein d'une journée (pn_5 : 2 freezes le matin, puis 3 h 01 propres le soir).

### Paramètres noyau
- pn_0 : `quiet splash tsc=nowatchdog processor.max_cstate=1`
- **pn_1 (stable)** : `ro quiet splash tsc=nowatchdog processor.max_cstate=1 idle=poll amd_pstate=disable pcie_aspm=off pcie_port_pm=off nvme_core.default_ps_max_latency_us=0 amdgpu.dcdebugmask=0x10 amdgpu.sg_display=0 amdgpu.runpm=0 vt.handoff=7`
- pn_2 = pn_1 sans `idle=poll`
- pn_3 = pn_2 + `amdgpu.ppfeaturemask=0xffff7fff`
- pn_4 = pn_3 + `idle=poll`
- pn_5 = pn_3 + `cpufreq.default_governor=performance`, sans `idle=poll`
- pn_6 = pn_5 + `idle=poll` (≠ pn_1)

### Données par configuration
- pn_1 : ~116 h propres (noyaux 138 et 149, NTFS non monté auto), 0 freeze.
- pn_2 : 4 freezes en ~118 min (MTBF ≈ 30 min).
- pn_3 : 2 freezes en ~145 min (MTBF ≈ 70 min). pn_2 vs pn_3 non significatif (p ≈ 0,28).
- pn_4 : 05/12, 2 sessions (3 h 03 + 4 h 01), 0 freeze.
- pn_5 : 2 freezes en ~257 min actives (matin ≥1 h 03 puis ≥12 min 46 s, caps lock bloqué ; soir 3 h 00 propres) ; nuit de 6 h 44 propre à activité inconnue.
- pn_6 : 6 h 42 (06/12) + 4 min 59 s (07/12) propres, session du 07/12 12:20 en cours (≥37 min) au dernier relevé, **résultat final non fourni**.
- Total sans `idle=poll` (pn_2/3/5) : 8 freezes en ~520 min actives (MTBF ≈ 65 min ; ~115 min en incluant la nuit).
- Total avec `idle=poll` (pn_1/4/6) : 0 freeze en ~130 h, mais valeur discriminante réduite (phases calmes possibles sans `idle=poll`, taux non stationnaire). Les 116 h de pn_1 restent compatibles avec un taux ~1/200 h.
- Durées de sessions freezées = bornes basses.

### Éliminé / affaibli
- NVIDIA 595 (essai 18-19/05) : freezes antérieurs ; cause d'origine exclue.
- `curseforge` (15/05), `linux-firmware` 3.42 (installé 11/04 après le 1er freeze) : écartés.
- Régression noyau : exclue (107→149 et 7.0 live).
- `/etc` : aucune modification coïncidant avec la phase calme.
- C-states profonds : fortement affaiblie (freeze avec `max_cstate=1`, cpuidle acpi_idle ; interprétation non vérifiée dans le code).
- governor=performance seul : ne supprime pas les freezes (pn_5). « P-states bas » affaiblie (fréquences/tensions réelles non mesurées).
- GFXOFF seul : affaiblie (live `0xfff73fff` 4/4 ; application effective non vérifiée, `amdgpu_gfxoff_status` se bloque). `0xffff7fff` (pn_3/5) ≠ « gfxoff seul ».
- Panne matérielle franche (alim, RAM, CM) : peu probable (Windows stable ~545 h, voir annexe A).
- amdgpu nécessaire : écarté par `nomodeset` 4/4.
- Non écartés : Kingston NV1 (peu probable seul), s2idle, NTFS (peu probable), fragilité matérielle conditionnelle, USB.

## 6. Hypothèse de travail
- Interaction matériel/firmware avec l'idle (HLT) sous Linux sur Ryzen 5000/Cezanne, indépendante d'amdgpu. Hypothèse par exclusion, mécanisme non identifié.
- `idle=poll` reste la seule intervention coïncidant avec l'absence de gel.

## 7. Prochaines étapes
1. **Live USB : `nvme_core.default_ps_max_latency_us=0` seul**, sans `idle=poll`, sans `quiet splash` : 3 boots. Noter dernier message, caps lock à 2 min, `dmesg | grep -i smu` si boot propre. Raison : casper sonde `nvme1n1p4` (NV1) dans la fenêtre de gel. Hypothèse faible, test rapide. 3/3 freezes l'écarte.
2. Pour chaque échec avec `idle=poll` : attendre 2 min, tester caps lock / Ctrl+Alt+F3, noter si l'écran noir précède l'init visible du noyau.
3. pn_6 : usage quotidien, contrôle non bloquant. Si freeze sur l'installation : heure, activité, `journalctl -b -1 -k | grep -i smu`.
4. Idées non lancées, à ordonner selon résultats : `pcie_aspm=off pcie_port_pm=off` seuls sur live ; `idle=halt` (faible valeur : max_cstate=1 ≈ HLT) ; test alimentation/chargeur différent ; USB (autre clé/port) pour écarter le biais live ; vérifier amd64-microcode.
5. Non retenu : MSR (Secure Boot, BitLocker), noyau mainline sur Ubuntu (couvert par live 7.0), nohz=off/clocksource, live Nobara (priorité basse), `idle=nomwait` (sans objet).

## 8. À fournir au démarrage de la nouvelle conversation
- Résultat des 3 boots `nvme_core.default_ps_max_latency_us=0` seul.
- Résultat final pn_6 (freeze ou arrêt volontaire, durée) et tableau de sessions mis à jour.
- Paramètres exacts de la série 2 live.

## 9. Données manquantes
- `/etc/gdm3/custom.conf` (modifié 18/05) : Wayland ou Xorg ; session actuelle.
- Pilote NVIDIA actif (535/595 ; nvidia/nouveau) et date de mise « hors jeu ».
- Paramètres et configuration pendant la phase calme (27/05 → 09/2026).
- Changements fin mai / début septembre (BIOS, chargeur, lieu, température, usage).
- Activité au moment des freezes ; part réelle d'exposition des sessions très longues (veille ?) ; activité de la nuit pn_5.
- Fréquences réelles sous governor=performance.
- amd64-microcode installé et à jour ?
- État BitLocker / chiffrement d'appareil sous Windows.
- Identification du message SMU n°15 (Cezanne).
- Erreurs SMU sur les freezes de l'installation et sur les boots gelés live avec ppfeaturemask (journal inexistant).

## 10. Note pratique
- `idle=poll` maintient les cœurs à 100 % : consommation, température, usure du ventirad. Contournement temporaire.
- Usage courant : pn_1 (la plus éprouvée) ou pn_6 si contrôle propre.
