# Diagnostic freezes Linux

Etat au 07/12/2026 vers 15 h 05

## Consignes de collaboration

- Une étape, une action à la fois ; attendre le retour de l'utilisateur avant d'enchaîner.
- Ne pas proposer plusieurs pistes en même temps.

## Machine
- ASUS ROG Strix G713QM, Ryzen 9 5900HX, RTX 3060 Mobile (ne pilote aucun écran), iGPU AMD Cezanne (écran interne + HDMI)
- BIOS G713QM.331 (dernière version). Alimentation d'origine jamais testée. Hors garantie.
- Dual boot : Windows 11 25H2 sur Samsung MZVLQ512HBLU ; Ubuntu 22.04 (noyaux 6.8.0-138 et 149) sur Kingston NV1 1 To (sans DRAM, HMB 64 Mo, firmware S8B40103), qui héberge aussi l'EFI Linux et la partition NTFS `DocumentsSSD`.
- cpufreq : driver acpi-cpufreq, governor schedutil par défaut (cohérent avec amd_pstate=disable). Sous pn_5 : performance sur les 16 cœurs (vérifié).
- Secure Boot activé ; lockdown noyau [integrity] (écriture MSR bloquée). msr-tools installé. Lecture MSR (valeurs brutes, interprétation issue de ma mémoire de ZenStates-Linux, non vérifiée pour Cezanne) : 0xC0010292 = 0x104002b12 (bit 32 à 1 : package C6 autorisé), 0xC0010296 = 0x484848 (bits 6, 14, 22 à 1 : CC6 autorisé sur les cœurs). Mesuré sous pn_6.

## Symptômes
- Freezes totaux : écran noir, pas de ping, pas de SSH, caps lock inactif (confirmé pour les 4 freezes récents; pour les 2 freezes de pn_5, caps lock bloqué, et son vidéo coupé lors du premier).
- Historique : instabilité initiale, ~2 ans stables, nouvelle instabilité depuis quelques mois. Avant correctif : 7 freezes entre le 24 et le 26 nov (noyau 138), exposition ≤ ~15 h (borne haute, donc taux d'avant = minimum ≥ ~0,5/h, non comparable au taux actuel).
- Tests matériels (memtest, etc.) sans anomalie.
- Journal du boot freezé inexploitable (s'arrête sur du bruit bénin, aucun précurseur). Journal systemd purgé trop vite
- Sauts RTC dus au dual boot.

## Linux
### Chronologie reconstituée (tableau de sessions, 10/04 → 05/12)

- **Premier freeze : 11/04/2026**, ~12:07 heure réelle (14:06 affiché, décalage RTC), noyau 6.8.0-107, après 6 h 52 propres le 10/04. Le noyau 107 est installé le 10/04 à 00:52 (106 → 107) ; `linux-firmware` 3.42 n'est installé que le 11/04 à 22:42, donc **après** le premier freeze : écarté pour l'origine.
- **Épisode 1 (avril-mai)** : « not recorded » sous 107, 110, 111, 117 (noyaux alternés en mai sans effet). Pic le 18-19/05 : dizaines de sessions de 1 à 5 min (freezes rapides après boot ou resets pendant les essais de pilotes).
- **Phase calme : 27/05 → 05/09**, sans aucun « not recorded », sous 111, 117, 124, **sans `idle=poll`** (paramètres noyau de l'époque non confirmés). Exposition ≈ 180 h cumulées (estimation ; l'ancienne estimation > 250 h est à recalculer), dont des sessions de 36-49 h à activité réelle inconnue.
- **Épisode 2 (septembre-décembre)** : premier « not recorded » le 06/09 (boot de 136), puis séries : 30/09, 10-11/10, 23-24/10, 24-26/11 (7 freezes, noyau 138), puis tests pn_2/pn_3 les 03-05/12, pn_5 le 06/12 (2 freezes). La phase est donc active au 06/12.
- Les freezes sont **groupés en phases actives**, séparées de phases calmes longues. Le déclencheur des phases est inconnu.
- **Nouveau (06/12 soir)** : pn_5 (sans `idle=poll`) a tenu 3 h 01 en usage actif juste après 2 freezes le matin : le taux n'est pas stationnaire, même à l'intérieur d'une journée.

### Éliminé par la chronologie
- NVIDIA 595 (installé 18/05, retour 535 le 19/05) : des « not recorded » existent avant (11/04, 16/04, 17/04, 19/04, 03/05, 07/05, 13/05, 16/05, 17/05). Ces essais étaient des tentatives de remède, sans effet. Cause d'origine exclue ; aggravation en mai non exclue.
- `curseforge` (15/05) : postérieur au début. Sans mécanisme plausible.
- `linux-firmware` 3.42 : postérieur au premier freeze.
- Régression noyau : les freezes apparaissent sous 107, 110, 111, 117, 136, 138, 149. Peu plausible. Limite : ce sont tous des 6.8.0-xxx Ubuntu, donc la même base amont 6.8. Une cause propre à la base 6.8 (idle, CPPC, SMU, amdgpu) n'est pas testée ; aucun noyau plus récent n'a été essayé.
- `/etc` : aucun fichier modifié entre le 19/05 12:40 et le 01/06 ; rien ne coïncide avec le début du calme. Piste abandonnée. (Limites : ne couvre pas BIOS, matériel, lieu d'usage ; fichiers re-modifiés après le 05/06 exclus du filtre.)
- Installation spécifique (paquets, configuration utilisateur, Codium, Chrome) : écartée comme condition nécessaire par le live USB (voir plus bas).

### Configuration stable (≈116 h de sessions propres, noyaux 138 et 149, NTFS non monté automatiquement)
`quiet splash tsc=nowatchdog processor.max_cstate=1 idle=poll amd_pstate=disable pcie_aspm=off pcie_port_pm=off nvme_core.default_ps_max_latency_us=0 amdgpu.dcdebugmask=0x10 amdgpu.sg_display=0 amdgpu.runpm=0 vt.handoff=7`

### Paramètres noyau

- **pn_0** : `quiet splash tsc=nowatchdog processor.max_cstate=1`.

- **pn_1** (stable) : `ro quiet splash tsc=nowatchdog processor.max_cstate=1 idle=poll amd_pstate=disable pcie_aspm=off pcie_port_pm=off nvme_core.default_ps_max_latency_us=0 amdgpu.dcdebugmask=0x10 amdgpu.sg_display=0 amdgpu.runpm=0 vt.handoff=7`
- **pn_2** = pn_1 sans `idle=poll`
- **pn_3** = pn_2 + `amdgpu.ppfeaturemask=0xffff7fff`
- **pn_4** = pn_3 + `idle=poll`
- **pn_5** = pn_3 + `cpufreq.default_governor=performance`, sans `idle=poll`
- **pn_6** = pn_5 + `idle=poll`

### Données

- Les durées de session avec freeze sont des bornes basses, car le dernier log connu précède le freeze.
- Utilisation habituelle : Codium, Chrome, terminaux, pas de jeux.

- **pn_1** : ~116 h de sessions propres (noyaux 138 et 149), 0 freeze. Le NTFS n'est pas monté automatiquement.
- **pn_2** : 4 freezes en ~118 min d'exposition, MTBF ≈ 30 min.
- **pn_3** : 2 freezes en ~145 min (91 + 28 + 18 + 8 min), MTBF ≈ 70 min. La 3e session (18 min) s'est terminée volontairement avec un terminal qui refusait de s'ouvrir. La 4e session (7 min 54 s, 05/12 19:39) s'est terminée volontairement, sans freeze.
- pn_2 vs pn_3 : différence non significative (p ≈ 0,28, test conditionnel). IC 95 % du MTBF de pn_3 : ~20 min à > 9 h.
- **pn_4** : 05/12, deux sessions, arrêts volontaires : 10:20 → 13:24 (3 h 03) et 15:37 → 19:39 (4 h 01). Total ≈ 7 h 04, 0 freeze.
- **pn_5** :
  - 05/12 19:47 → 06/12 02:32 : 6 h 44 propres, arrêt volontaire, activité réelle de la nuit inconnue (veille, verrouillage ?).
  - 06/12 matin : freeze après ≥ 1 h 03 (Codium, terminal, Chrome, YouTube ; caps lock bloqué, son coupé), puis freeze après ≥ 12 min 46 s (Codium, terminal, Chrome ; caps lock bloqué). Exposition active ≈ 76 min pour 2 freezes.
  - **06/12 21:23:32 → 07/12 00:24:27 : 3 h 00 min 55 s propres, arrêt volontaire** (Codium, terminal, Chrome, YouTube, programmation OpenGL ; secteur). Usage actif réel.
  - Bilan pn_5 actif : 2 freezes en ~257 min (hors nuit).
- **pn_6** (contient en plus de pn_1 : ppfeaturemask et governor=performance ; ce n'est pas pn_1) :
  - 06/12 12:35:53 → 19:18:28 : 6 h 42 min 35 s, arrêt volontaire (Codium, terminal, Chrome, YouTube, OpenGL ; secteur).
  - 07/12 11:36:11 → 11:41:10 : 4 min 59 s, arrêt volontaire (terminal, Chrome).
  - 07/12 12:20:14 → en cours (37 min 28 s au dernier relevé), activité non renseignée.
  - Total ≈ 7 h 25, 0 freeze (session en cours censurée).
- **Total sans `idle=poll`** (pn_2 + pn_3 + pn_5) : 8 freezes en ~520 min d'exposition active (MTBF ≈ 65 min), ou ~15,4 h en incluant la nuit de pn_5 (MTBF ≈ 115 min). Taux non stationnaire : ces MTBF sont des moyennes sur des phases très différentes.
- **Total avec `idle=poll`** (pn_1 + pn_4 + pn_6) : 0 freeze en ~130 h.

### Journal du boot pn_3 de 01:48 (seul exploitable)

Rien de pertinent : pas de NVMe, de hung task ni d'erreur noyau amdgpu au niveau warning. Le timeout `user@128.service` (GDM/pulseaudio) est bénin, et avait été jugé anormal à tort. Reste `flip queue failed` à 02:06:42, à l'arrêt, probablement une conséquence de la fermeture de session. Le symptôme terminal reste inexpliqué, unique, et non interprétable statistiquement.

### Vérifications faites sur ppfeaturemask

- `/sys/module/amdgpu/parameters/ppfeaturemask` affiche `0xffff7fff` : le module a reçu la valeur, ce qui ne prouve pas l'état réel de gfxoff.
- Les fichiers `amdgpu_gfxoff*` existent dans `/sys/kernel/debug/dri/0000:06:00.0/`.
- `cat amdgpu_gfxoff_status` s'est bloqué sans rien renvoyer, et Ctrl+C l'a interrompu. `dmesg` ne montre rien sur amdgpu ou le SMU. Interface probablement défaillante sur Cezanne (hypothèse) : aucune conclusion possible sur gfxoff.
- L'affirmation selon laquelle `0xffff7fff` modifie aussi les bits 14 et 19 par rapport au masque par défaut (`0xfff7bfff`) reste non vérifiée (donnée de mémoire). Le test pn_3 n'était donc peut-être pas « gfxoff seul ».
- Masque minimal : le défaut avec le seul bit 15 effacé, soit `0xfff73fff`, à confirmer avec la valeur par défaut du noyau.

### Lecture de pn_4
- Calcul initial : contre pn_3 seul (MTBF ~70 min), P(0 freeze en 342 min) ≈ 0,7 % ; contre pn_2 + pn_3 poolés ≈ e⁻⁸. **Ces calculs supposent un taux constant sans `idle=poll`, hypothèse désormais mise en défaut** (pn_5 soir : 3 h propres sans `idle=poll`). Ils surestiment la force de la preuve.
- Contre pn_1 : aucune information. pn_4 ne distingue pas ppfeaturemask neutre / légèrement bénéfique / faiblement nocif.
- Limites : session en cours censurée ; charge qualitative et non mesurée ; valeur réellement appliquée de gfxoff non vérifiée.
- Conséquence : prolonger pn_4 n'apporte plus rien.

## Lecture de pn_5
- Matin (2 freezes en ~76 min) puis soir (0 freeze en 181 min) sous la même configuration : le taux varie fortement dans le temps. Probabilité d'un soir propre si le MTBF était ~42 min : ≈ 1,3 % (sous hypothèse de taux constant, donc à ne pas sur-interpréter : elle sert surtout à montrer que le taux ne l'est pas).
- governor=performance seul ne supprime pas les freezes. La piste « P-states / tension bas » est affaiblie, pas éliminée : le governor est vérifié, mais les fréquences et tensions réelles n'ont pas été mesurées.
- Les freezes du matin surviennent en usage actif (lecture vidéo comprise). L'hypothèse « freeze au repos » est affaiblie ; « transitions fréquentes actif/idle » est plus compatible.
- La session propre de 6 h 44 (nuit) reste ambiguë.
- Conséquence : les durées sans freeze sous `idle=poll` (pn_4, pn_6) ont perdu une partie de leur valeur discriminante ; une phase calme peut les produire sans `idle=poll`.

## Secure Boot et MSR
Secure Boot actif, lockdown [integrity] : écriture MSR impossible sans désactiver Secure Boot. Risque BitLocker/chiffrement d'appareil sous Windows non vérifié (demande de clé de récupération possible).
Les valeurs lues indiquent CC6 et package C6 autorisés au niveau matériel (interprétation non vérifiée). Cela ne prouve pas qu'ils soient utilisés avec max_cstate=1.
Option MSR (désactiver CC6) mise de côté.

## Live USB Ubuntu 26.04.1 (07/12) : nouveau banc d'essai

- Live USB Ubuntu 26.04.1 (« resolute »), **noyau 7.0.0-30-generic**, clé Verbatim STORE N GO 64 Go. Aucune installation, aucun paramètre de contournement, `quiet splash` retiré pour les trois derniers essais.
- **Essai initial** : freeze pendant le boot sans `idle=poll`. Relancé avec `idle=poll` : boot complet sans problème (1 seul essai de ce côté).
- **Trois boots de test sans `idle=poll` : 3 freezes sur 3.** Total sans `idle=poll` : 4/4 (à confirmer que l'essai initial n'est pas l'un des trois fichiers fournis ; sinon 3/3).
- Dernier message visible, tous dans `casper-bottom` (après montage overlay / fstab, dernier horodatage noyau ≈ 8 s) :
  1. `Begin: Regenerating SSL certificate... _` (freeze le plus précoce)
  2. `Begin: Generating APT cache for cdrom...` après `Get:5 file:/cdrom resolute/restricted amd64 Packages` (le plus tardif)
  3. `Begin: Setting up console keyboard... _`
- Bruit bénin présent partout, sans lien apparent : `stdin: Invalid argument`, `fuse: device /dev/fuse not found`, `Failed to create stream fd`, `make-ssl-cert: Could not get FQDN`. `nvme1n1p4` est monté en lecture seule puis démonté par casper (sondage).
- **Interprétation (prudente)** :
  - Cause indépendante de la base 6.8, d'Ubuntu 22.04 et de l'installation. Compatible avec une interaction matériel/firmware avec l'idle sous Linux.
  - Points de blocage différents d'un boot à l'autre : pas de bug déterministe d'un composant précis ; gel aléatoire à taux élevé pendant une phase de transitions idle/actif fréquentes (boot).
  - Taux de freeze au boot (4/4) très supérieur à celui des sessions : première situation reproductible du dossier, test bien plus rapide que des sessions de plusieurs heures.
- **Limites** :
  - Côté `idle=poll` : n = 1. Test exact de Fisher 4/4 contre 1/1 : p ≈ 0,2, non significatif.
  - `idle=poll` modifie le timing de tout le boot : peut éviter un freeze par effet de timing sans que l'idle soit la cause.
  - Gel non caractérisé sur le live (écran seul ou total ? caps lock, ping non testés).
  - Un freeze de boot peut avoir une cause distincte des freezes de session (amdgpu/nouveau au démarrage du graphique, USB). Même matériel et même BIOS que l'installation : « indépendant de la distribution » ne dit rien sur le matériel.
  - Pas de journal persistant, dernier message = bruit bénin, aucun indice sur le mécanisme.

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

- **Établi (descriptif)** : `idle=poll` coïncide avec l'absence de freeze (0 en ~130 h cumulées sous pn_1/pn_4/pn_6, 1 boot live réussi), contre 8 freezes en ~520 min d'exposition active sans lui (pn_2/pn_3/pn_5) et 4 boots live sur 4 freezés. Non randomisé ; taux sans `idle=poll` non stationnaire, ce qui limite la force de la preuve sur les sessions longues.
- Établi : le freeze survient avec C-states limités à C1/HLT (cpuidle = acpi_idle, pas de dossier cpuidle/ ; interprétation non vérifiée dans le code noyau). Piste « C-states profonds » fortement affaiblie.
- **Établi** : le freeze survient aussi sur un noyau 7.0.0-30 en live USB, sans la configuration utilisateur. Cause propre à la base 6.8, à Ubuntu 22.04 ou à l'installation : très peu plausible.
- Établi : pas de panne matérielle franche (alimentation, RAM, carte mère) : Windows stable sur ~545 h avec 0 à 1 événement ambigu.
- **Établi** : aucune mise à jour logicielle identifiée ne précède le premier freeze, hors noyau 107 (mineur, peu discriminant). Noyau, firmware et NVIDIA écartés comme causes d'origine.
- **Établi (descriptif)** : phénomène par phases actives et calmes. Phase calme de ~3 mois (27/05 → 05/09) sans freeze et sans `idle=poll`. Les 116 h propres de pn_1 ne sont donc pas distinctives en elles-mêmes ; seule leur survenue en phase active compte.
- **Plus probable mais non démontré** : interaction logiciel/firmware spécifique à Linux (HLT/idle, états de fréquence bas, amdgpu, SMU/fabric/iGPU). Mécanisme candidat (mémoire, non vérifié ici) : freezes connus des Ryzen 5000 au repos ou en charge très faible, liés aux états P/tension bas ; `idle=poll` les éviterait. Fragilité matérielle conditionnelle non exclue. pn_5 (performance) a échoué : la variante « P-states bas » est affaiblie, sans mesure des fréquences réelles.
- « pn_1 stable » ne veut pas dire taux nul : 116 h sans freeze restent compatibles avec un taux de l'ordre de 1/200 h (p ≈ 0,55). Comparaison pn_1/Windows non poussable plus loin.
- **Non expliqué** : le déclencheur des phases actives (température/saison, alimentation/chargeur, lieu d'usage, état de l'SSD NV1, firmware modifié hors `dpkg` via fwupd/Windows Update, usage). Corrélation saisonnière sur un seul cycle : faible.
- Désactiver gfxoff seul (via ppfeaturemask) ne supprime pas les freezes, mais son application effective n'est pas vérifiée.
- Non écartées : gfxoff / power gating / PSR de l'iGPU (aucun paramètre actif ne désactive gfxoff), Kingston NV1 (peu probable seule), s2idle, NTFS (peu probable).
- governor=performance seul ne supprime pas les freezes (pn_5, 2 freezes).
- Erreur de méthode corrigée : retirer des paramètres un par un n'est informatif que depuis la config stable (avec idle=poll). Sans idle=poll, la seule démarche informative est d'ajouter des correctifs.

## Prochaines étapes
1. **Live USB Ubuntu 26.04.1, banc d'essai de boot** (une étape à la fois) : 3 boots avec `processor.max_cstate=1` seul (touche `e` dans GRUB, sans `quiet splash`), noter freeze/non et dernier message. Attendu d'après le dossier : freeze. Si les 3 freezent : étape suivante `idle=halt` (sépare « le polling évite le problème » de « tout état non-poll le déclenche »). Si un boot passe : à reconsidérer.
2. Optionnel : 2 boots supplémentaires avec `idle=poll` seul pour consolider le côté « avec » (n = 1 actuellement).
3. pn_6 en cours : contrôle non bloquant. Peut servir d'usage quotidien en attendant.
4. Abaissé en priorité : live Nobara (le live Ubuntu 7.0 apporte déjà l'information « indépendant de la distribution »).
5. Non retenu pour l'instant : MSR (Secure Boot et BitLocker à traiter), noyau mainline récent sur Ubuntu (déjà couvert par le live 7.0), nohz=off/clocksource, vérification amd64-microcode.
6. Plus tard : masque ppfeaturemask minimal 0xfff73fff à vérifier contre la valeur par défaut du noyau.

## À fournir au démarrage de la nouvelle conversation
- Résultat des boots live avec `processor.max_cstate=1` : freeze ou non, dernier message visible.
- Résultat de pn_6 : freeze ou arrêt volontaire, durée.
- Tableau de sessions mis à jour.
- Si freeze : heure, activité, symptôme précurseur ; sur live, caps lock actif ou non au moment du gel.

## Données manquantes
- Contenu de `/etc/gdm3/custom.conf` (modifié le 18/05) : Wayland ou Xorg ; session graphique actuelle.
- Pilote NVIDIA actif aujourd'hui (535 ou 595 ; nvidia ou nouveau) et date de sa mise « hors jeu ».
- Paramètres noyau et configuration pendant la phase calme (27/05 → 09/2026).
- Changements fin mai / début septembre (BIOS, chargeur, lieu d'usage, température ambiante, usage).
- Activité de la machine au moment des freezes.
- Part réelle d'exposition des sessions très longues (veille ?).
- État de BitLocker / chiffrement d'appareil sous Windows.
- Nature du gel au boot live (total ou affichage seul) ; l'essai initial du live est-il distinct des trois boots de test ?
- Activité réelle de la nuit de pn_5 (veille, écran verrouillé).
- Fréquences réelles sous governor=performance.
- amd64-microcode installé et à jour ?

## Note pratique
`idle=poll` maintient les cœurs à 100 % : consommation, température et usure du ventirad. À considérer comme contournement temporaire.
Pour l'usage courant : pn_1 (la configuration la plus éprouvée) ou pn_6 si le contrôle est propre.
