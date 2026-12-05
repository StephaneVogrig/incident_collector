# Diagnostic freezes Linux

Etat au 05/12/2026 vers vers 18 h 25

## Consignes de collaboration

- Une étape, une action à la fois ; attendre le retour de l'utilisateur avant d'enchaîner.
- Ne pas proposer plusieurs pistes en même temps.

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

## Linux

### Configuration stable (≈99 h de sessions propres, noyaux 138 et 149, NTFS non monté automatiquement)
`quiet splash tsc=nowatchdog processor.max_cstate=1 idle=poll amd_pstate=disable pcie_aspm=off pcie_port_pm=off nvme_core.default_ps_max_latency_us=0 amdgpu.dcdebugmask=0x10 amdgpu.sg_display=0 amdgpu.runpm=0 vt.handoff=7`

### Paramètres noyau

- **pn_0** : `quiet splash tsc=nowatchdog processor.max_cstate=1`.

- **pn_1** (stable) : `ro quiet splash tsc=nowatchdog processor.max_cstate=1 idle=poll amd_pstate=disable pcie_aspm=off pcie_port_pm=off nvme_core.default_ps_max_latency_us=0 amdgpu.dcdebugmask=0x10 amdgpu.sg_display=0 amdgpu.runpm=0 vt.handoff=7`
- **pn_2** = pn_1 sans `idle=poll`
- **pn_3** = pn_2 + `amdgpu.ppfeaturemask=0xffff7fff`
- **pn_4** = pn_3 + `idle=poll` (contrôle, en cours)
- **pn_5** (prévu) = pn_3 + `cpufreq.default_governor=performance`, sans `idle=poll`

### Données

- **pn_1** : ~99 h de sessions propres (noyaux 138 et 149), 0 freeze. Le NTFS n'est pas monté automatiquement.
- **pn_2** : 4 freezes en ~118 min d'exposition, MTBF ≈ 30 min.
- **pn_3** : 2 freezes en ~137 min (91 + 28 + 18 min), MTBF ≈ 70 min. La 3e session (18 min) s'est terminée volontairement avec un terminal qui refusait de s'ouvrir.
- **pn_4** : démarré le 05/12 à 10:20, en cours, aucun symptôme au moment du résumé.
- Les durées de session avec freeze sont des bornes basses, car le dernier log connu précède le freeze.
- pn_2 vs pn_3 : différence non significative (p ≈ 0,28, test conditionnel). IC 95 % du MTBF de pn_3 : ~20 min à > 9 h.
- Utilisation constante : Codium, Chrome, terminaux, pas de jeux. La colonne « utilisation » du tableau a été remplie après coup : ce n'est pas une mesure.


### Journal du boot pn_3 de 01:48 (seul exploitable)

Rien de pertinent : pas de NVMe, de hung task ni d'erreur noyau amdgpu au niveau warning. Le timeout `user@128.service` (GDM/pulseaudio) est bénin, et avait été jugé anormal à tort. Reste `flip queue failed` à 02:06:42, à l'arrêt, probablement une conséquence de la fermeture de session. Le symptôme terminal reste inexpliqué, unique, et non interprétable statistiquement.

### Vérifications faites sur ppfeaturemask

- `/sys/module/amdgpu/parameters/ppfeaturemask` affiche `0xffff7fff` : le module a reçu la valeur, ce qui ne prouve pas l'état réel de gfxoff.
- Les fichiers `amdgpu_gfxoff*` existent dans `/sys/kernel/debug/dri/0000:06:00.0/`.
- `cat amdgpu_gfxoff_status` s'est bloqué sans rien renvoyer, et Ctrl+C l'a interrompu. `dmesg` ne montre rien sur amdgpu ou le SMU. Interface probablement défaillante sur Cezanne (hypothèse) : aucune conclusion possible sur gfxoff.
- L'affirmation selon laquelle `0xffff7fff` modifie aussi les bits 14 et 19 par rapport au masque par défaut (`0xfff7bfff`) reste non vérifiée (donnée de mémoire). Le test pn_3 n'était donc peut-être pas « gfxoff seul ».
- Masque minimal : le défaut avec le seul bit 15 effacé, soit `0xfff73fff`, à confirmer avec la valeur par défaut du noyau.

### Lecture de pn_4
- Contre pn_3 seul (MTBF ~70 min) : P(0 freeze en 342 min) ≈ e⁻⁴·⁹ ≈ 0,7 %. Contre pn_2 + pn_3 poolés (6 freezes en ~255 min) : ≈ e⁻⁸. Confirme que `idle=poll` est le facteur décisif et que ppfeaturemask ne l'est pas.
- Contre pn_1 : aucune information. 5,7 h sans freeze sont compatibles avec un taux faible mais non nul. pn_4 ne distingue pas ppfeaturemask neutre / légèrement bénéfique / faiblement nocif.
- Limites : session en cours censurée ; charge qualitative et non mesurée ; valeur réellement appliquée de gfxoff non vérifiée.
- Conséquence : prolonger pn_4 n'apporte plus rien.

## Windows
22/10 → 05/12, tableau de sessions fourni
- ~545 h de sessions (borne basse), charge sensiblement comparable (navigateur, éditeur, terminaux) + WSL2 ; jeux vidéo très rares.
- 4 arrêts « inattendus » repérés, caractérisés via Observateur d'événements :
  - **13/11** : Kernel-Power 41 + 6008, sans 1074/6006. Limite de commit atteinte à 19:58-19:59, chrome échoue en 0xc000012d, WerSvc plante, dernier événement 20:01:13, boot 20:02:34. Arrêt probablement manuel après saturation mémoire. Cause de la saturation inconnue (fuite, pagefile trop petit, charge légitime). **Écarté du dossier freeze.**
  - **05/11 (détecté au boot du 06/11 ; date à vérifier, mon relevé indique 05/11)** : 41 + 6008, dernier événement 05:17:02, soit 12 min après le boot de 05:05, aucun précurseur, aucune saturation mémoire. Machine gelée ou éteinte ~23 h. Gel, coupure d'alimentation ou reset : indistinguable. **Seul candidat sérieux, non prouvé.**
  - **25/10 et 29/10** : ni 41, ni 6008, ni 1074/6006, silences de 34 min et 83 min avant le boot suivant. Incohérent avec un arrêt de session Windows unique (boot intermédiaire non listé, session Linux, journaux incomplets ?). Sessions Linux interleavées le 29/10. **Non qualifiables, exclus du calcul.**
- Décompte défendable : 0 à 1 événement de type freeze sur ~545 h, soit < ~1/200 h (borne haute ~1/100 h à 95 % si 1 événement). Erreur corrigée : l'estimation initiale (4 événements, ~1/135 h) était trop pessimiste.
- Contraste avec Linux sans `idle=poll` (~2/h) : facteur ≥ 200. Une session Windows de 12 h (04/12) aurait une probabilité ~e⁻²⁴ si le taux était celui de Linux.
- Windows a tourné sans freeze pendant la fenêtre où Linux freezait 7 fois (24-26/11), mais l'exposition Windows sur ces jours est limitée (quelques dizaines d'heures).

## Conclusions

- Établi : `idle=poll` est ce qui empêche les freezes (0 en ~99 h vs ~2/h sans). Les autres paramètres actifs ne protègent pas à eux seuls.
- Établi : le freeze survient avec C-states limités à C1/HLT (cpuidle = acpi_idle, pas de dossier cpuidle/ ; interprétation non vérifiée dans le code noyau). Piste « C-states profonds » fortement affaiblie.
- Établi : pas de panne matérielle franche (alimentation, RAM, carte mère) : Windows stable sur ~545 h avec 0 à 1 événement ambigu.
- Plus probable mais non démontré : interaction logiciel/firmware spécifique à Linux (HLT/idle, amdgpu, SMU/fabric/iGPU). Une fragilité matérielle conditionnelle (déclenchée par ce motif d'inactivité) reste possible ; Windows ne l'exclut pas (autre gestion d'inactivité, hyperviseur si WSL2 actif) mais ne la renforce plus.
- « pn_1 stable » ne veut pas dire taux nul : 99 h sans freeze restent compatibles avec un taux de l'ordre de 1/200 h (p ≈ 0,6). Comparaison pn_1/Windows non poussable plus loin.

- Désactiver gfxoff seul (via ppfeaturemask) ne supprime pas les freezes, mais son application effective n'est pas vérifiée.
- Non écartées : gfxoff / power gating / PSR de l'iGPU (aucun paramètre actif ne désactive gfxoff), Kingston NV1 (peu probable seule), s2idle, NTFS (peu probable).
- Erreur de méthode corrigée : retirer des paramètres un par un n'est informatif que depuis la config stable (avec idle=poll). Sans idle=poll, la seule démarche informative est d'ajouter des correctifs.

## Prochaines étapes
**Objectif retenu : B (supprimer `idle=poll`)**, par ajout de blocs de correctifs sans `idle=poll` (asymétrie : un freeze se détecte en 30-70 min, certifier la stabilité demande des heures). Réserve : le succès précédent de cette méthode est un n=1 et le bloc contenait le coupable ; un échec de tous les blocs serait informatif (`idle=poll` irréductible sur ce matériel).

1. **Historique des mises à jour** (gratuit, sans test) : le premier freeze récent suit une mise à jour du noyau. Les freezes existent sur 138 et 149, donc le changement est plutôt antérieur (saut de version majeure, `linux-firmware`, `amd64-microcode`, mesa). Commande à lancer, avec la date approximative du premier nouveau freeze :
   `zgrep -h -E " (install|upgrade) (linux-image|linux-firmware|linux-hwe|amd64-microcode|libdrm-amdgpu|mesa)" /var/log/dpkg.log* | sort`
   Si un ancien noyau est encore installé, le démarrer sans `idle=poll` : test très informatif, échec rapide si la régression n'est pas dans le noyau.
2. **pn_5** = pn_3 + `cpufreq.default_governor=performance`, sans `idle=poll` (donc pn_2 + ppfeaturemask + governor). Vérifier avant le governor actuel : `cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_governor` (non vérifié, et l'effet de ce paramètre avec acpi-cpufreq n'est pas confirmé). Critère : un freeze = échec immédiat ; ≥ 5 h propres = effet fort probable, mais rien sur un effet partiel. Ensuite, retirer les éléments un par un depuis pn_5.
3. Option BIOS « Global C-State Control » : abandonnée (avec `processor.max_cstate=1` et un freeze observé en C1, effet marginal probable faible ; menu AMD CBS souvent masqué sur portable ASUS, déblocage non officiel déconseillé).
4. Plus tard : masque ppfeaturemask minimal `0xfff73fff` à vérifier contre la valeur par défaut du noyau.

## Données manquantes
- Activité de la machine au moment des freezes.
- Point commun éventuel avec les freezes « possiblement différents » mentionnés dans l'historique.
- Date du premier nouveau freeze et historique des paquets installés à cette période.
- Governor actuel.
- Résultat final de la session pn_4 en cours (non nécessaire à la décision).

## Note pratique
`idle=poll` maintient les cœurs à 100 % : consommation, température et usure du ventirad. À considérer comme contournement temporaire.
