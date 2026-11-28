# Synthèse stabilité ROG Strix G713QM

Ce document regroupe ce qui est établi, pour reprendre dans une nouvelle discussion sans refaire les mêmes commandes. Faits, déclarations de l'utilisateur et hypothèses sont distingués.

Mise à jour : 28 nov 2026 01:40:00 (intégration du document antérieur `instabilite_system.md` : sections « Acquis du document antérieur » et « Croisement avec le document antérieur »). Version précédente : 27 nov 2026 23:59, après lecture du journal Windows et du rapport batterie.

## Consignes générales

- Une étape, une action à la fois. Attendre le retour de l'utilisateur avant d'enchaîner.
- Réponses courtes, objectives, sans flatterie. Distinguer faits, consensus, hypothèses. Signaler erreurs, biais et incertitudes.
- Ne pas proposer plusieurs pistes en même temps. Ne pas redemander ce qui figure ici.
- Document versionné sous git : mettre à jour par ajouts (nouvelles lignes ou sections), sans réécrire les lignes existantes sauf si elles deviennent fausses.
- Le document antérieur `instabilite_system.md` (mis à jour le 21 oct, séance du 23 oct) est intégré ici. Le conserver dans le dépôt comme archive ; ne pas redemander son contenu. Les lignes devenues fausses à cause de lui sont corrigées en place et signalées « (corrigé le 28 nov) » ou « (doc antérieur) ».

## Machine

ASUS ROG Strix G713QM version 1.0, AMD Ryzen 9 5900HX with Radeon Graphics, NVIDIA GeForce RTX 3060 Mobile / Max-Q, iGPU AMD Cezanne.
Ubuntu 22.04, noyau 6.8.0-138-generic. Sur secteur uniquement (adaptateur secteur d'origine ; son état n'est pas vérifié). BIOS G713QM.331. Double démarrage avec Windows.
Adaptateur secteur d'origine (étiquette 240 W, 20 V, 12 A), câble et boîtier sans anomalie visible.
Windows 11 Famille 25H2. Stockage : Kingston NV1 1 To (firmware `S8B40103`, sans DRAM, HMB 64 Mo) contenant Ubuntu (ext4), l'EFI Linux et la partition NTFS `DocumentsSSD` ; Samsung (NVMe) avec Windows (disposition d'origine ASUS : `OS`, `SYSTEM`, `RESTORE`, `MYASUS`). Les noms `nvme0` / `nvme1` changent d'un boot à l'autre : identifier les disques par modèle ou numéro de série. Écran interne et HDMI externe sur l'iGPU AMD ; la RTX 3060 ne pilote aucun écran. Machine hors garantie (neuve en nov. 2021, reprise d'occasion en juin 2022) (doc antérieur).

## Problème

Gels totaux (Caps Lock mort, parfois écran noir), à faible charge. Depuis mai 2026, certains gels surviennent très tôt (juste après le boot ou avant l'apparition du bureau) (déclaratif).
Gels précoces documentés (doc antérieur) : 12/10 vers 00:01, blocage à l'ouverture de session ; 23/10, gel 22 s après le boot (pilote NVIDIA non chargé) ; 23/10, gel du boot recovery environ 3 min après le démarrage.

## Base et sauvegardes

Base : `GRUB_CMDLINE_LINUX_DEFAULT="quiet splash tsc=nowatchdog processor.max_cstate=1"`. L'amélioration attribuée à `max_cstate=1` n'a jamais été mesurée.

Sauvegardes dans `~/stab/` : `grub.orig`, `cmdline.orig`, `etat-origine.txt`, `fstab.orig`, `last-wtmp1.txt` (sortie complète de `last -F -f /var/log/wtmp.1`, si créé). Script `stab-etat.sh` (lecture seule, modes `origine` et `courant`). Procédure détaillée : `stab-procedure.md` (7 sections).

`/etc/default/grub.d/init-select.cfg` existe mais ne définit aucune ligne `GRUB_CMDLINE` (la cmdline effective a été vérifiée).

## Faits vérifiés (machine)

- cpuidle : driver `acpi_idle`, états POLL et C1 seulement. `max_cstate=1` est appliqué.
- Driver fréquence d'origine : `amd-pstate-epp`, mode `active`. Aucun fichier `boost` sur la machine.
- `prime-select query` = `intel` (mode iGPU, y compris pour AMD). L'affichage passe par l'iGPU AMD Cezanne (`06:00.0`).
- RTX 3060 en `01:00.0`, `power/control` = `auto` à l'origine. `lsmod | grep nvidia` est vide : pilote NVIDIA non chargé, donc hors de cause dans ce mode.
- ASPM d'origine : `default`. NVMe `pm_qos_latency_tolerance_us` d'origine : 100000.
- Deux NVMe avec HMB de 64 MiB (`04:00.0`, `05:00.0`). Wi-Fi MT7921. Affichage hybride ATPX.
- Journal systemd persistant (depuis le 2026-10-23). `kern.log` présent.
- BIOS 331 (2023-03-30) : c'est la dernière version. Piste BIOS probablement fermée. Le microcode chargé par l'OS est une piste distincte, non explorée (voir « Croisement », point 6).
- Volume NTFS `/dev/nvme1n1p2` (`/mnt/DocumentSSD`, ntfs-3g) : monté via `/etc/fstab` ligne 14, désormais commentée.
- Noyaux installés : 6.8.0-138 (en cours) et 6.8.0-149 (jamais démarré, aucun boot dans `wtmp`). Les noyaux 6.8.0-124 et -106 sont purgés (non disponibles via `apt`). Le doc antérieur gardait le 6.8.0-136 comme filet dans GRUB ; il n'apparaît pas dans cette liste : à vérifier (`dpkg -l 'linux-image-6.8*'`).
- Règles udev `/lib/udev/rules.d/71-nvidia.rules` : ligne 28, sur `ACTION=="bind"` d'un périphérique NVIDIA de classe VGA/3D (0x03xxxx), écrit `power/control=auto` ; lignes 31 à 37, mêmes écritures sur `add` pour l'audio, l'USB xHCI et l'UCSI NVIDIA. Journal du boot du 27 nov : aucun bind de pilote `nouveau`/`nvidia` vu sur `01:00.0` (sortie limitée à `tail -20` ; `readlink` et `lsmod` non collés). Ce qui a remis `auto` reste **inconnu** ; piste abandonnée. Contexte (doc antérieur) : `nvidia-driver-595-open` a été installé en octobre, puis `prime-select` est passé de `on-demand` à `intel` (date non consignée). Ces règles viennent probablement de ce paquet (non vérifié : `dpkg -S /lib/udev/rules.d/71-nvidia.rules`).
- Services : `tlp` et `nvidia-powerd` inactifs, `power-profiles-daemon` actif (probablement sans effet sur le contrôle PCI du GPU, non vérifié).
- Le 27 nov à 22:28 : `power/control` = `auto`, `runtime_status` = `suspended` (GPU en suspension runtime) : bloc F **non actif** à ce moment.

## Lire `last` et le journal : règles

- `last` : « crash » = pas d'arrêt propre enregistré (gel, reset forcé, coupure, panique). La durée affichée court jusqu'au démarrage suivant et inclut le temps gelé : **borne haute**.
- Journal systemd : dernière entrée du boot = **borne basse** du temps tenu. Exemple : boot du 26 nov 01:26 = 21 min dans le journal, 8 h 30 dans `last`.
- `last -f /var/log/wtmp.1` lit l'archive (déc. 2023 → 5 mars 2026). Le `awk` utilisé pour lister les noyaux affiche le **démarrage le plus récent** de chaque bloc de noyau, pas le premier. Ne pas s'en servir pour dater le début d'un noyau.
- Les heures de `wtmp` comportent des sauts d'horloge (durées négatives, par ex. `-1:12`), cause non vérifiée.
- Les redémarrages courts pour choisir Windows (Linux démarre avant le choix dans GRUB) sont normalement des « down ». Un « crash » court suppose une extinction non propre, y compris un bouton maintenu : le journal seul ne distingue pas gel et reset volontaire.

## Historique `last` / `wtmp` (faits)

- **Déc. 2023 → mars 2026 (`wtmp.1`)** : 26 « crash », tous avec durées de 13 h à 7 jours (le plus court : 29 min le 17 mars 2024). Incompatibles avec des gels subis. Le plus ancien date de janvier 2024. Pas de gel vécu à l'époque (déclaratif). Régime sans rapport démontré avec l'état actuel.
- **Mars 2026 →** : stable jusqu'au 10 avril. Premiers « crash » courts le 11, 16, 17 et 19 avril 2026 (premiers gels vécus, déclaratif). Aggravation à partir du 16 mai : « crash » nombreux, souvent très courts. Changement de type de session vers le 18-19 mai : correspond aux premiers essais de résolution (déclaratif, probablement Wayland vers Xorg, non vérifié). Bascule en grande partie sous Windows à cette période (déclaratif).
- **22 mai → 30 sept.** : seulement 2 « crash » dans `wtmp`, longs (27 mai, 10 h ; 6 sept., 17 h), sessions de 4 à 17 h. **Correction de l'utilisateur (déclaratif)** : ce n'est pas une rémission, mais un non-usage de Linux, car les sessions finissaient la plupart du temps en gel. Cohérent avec `wtmp` : un gel suivi d'un démarrage sous Windows ne laisse aucun « crash » côté Linux, et les deux « crash » longs peuvent être des gels. La rémission n'est donc pas un fait établi (biais de sélection). Non vérifiable dans les logs Linux ; les événements Windows ne datent que les gels Windows.
- **30 sept. 2026 →** : retour des gels, avec rafales les 30 sept., 10-11 oct., 22-23 oct., 24-26 nov. La cause du retour est inconnue.
- **Boots récents du journal** (heure début → dernière entrée) : -7 : 21:07 → 21:11 (4,5 min) ; -6 : 22:27 → 23:31 (64 min) ; -5 : 23:35:24 → 23:35:55 (31 s) ; -4 : 01:26 → 01:47 (21 min) ; -3 : 09:56 → 10:33 (36 min) ; -2 : 10:34 → 11:08 (33 min) ; -1 : 11:09 → 22:55 (11 h 45). Maximum récent hors run 1 : ~65-71 min.
- **Boot -5 (25 nov, 31 s)** : le journal s'arrête sur des warnings gnome-shell d'initialisation des raccourcis clavier, sans message d'arrêt, `last` le classe « crash ». Cohérent avec un gel ou un reset forcé pendant l'initialisation de la session graphique. Ne prouve rien sur le composant en cause.
- Noyau : série 6.8 depuis sept. 2024. En 2026, les « crash » courts apparaissent dès les premiers boots sous 6.8.0-107 (après -106, stable en mars-avril), mais aussi sous -111 et -117 (alternés en mai). Détail des blocs noyau disponible dans `wtmp` ; la frontière exacte entre noyaux est incertaine (heures peu fiables).
- Windows : redémarrages inexpliqués sur batterie en septembre (déclaratif, non daté, aucun log relevé). Aucun vécu sur secteur. Journal Windows non encore lu.
  - Mise à jour 28 nov : journal Windows lu et rapport batterie obtenu, voir les sections « Événements Windows » et « Batterie et adaptateur secteur » ci-dessous.
  - Mise à jour 28 nov (doc antérieur) : des gels sous Windows ont eu lieu sur secteur (21/10 13:52 et 16:02, notamment), donc « aucun vécu sur secteur » est caduc. Des écrans bleus et minidumps Windows existent depuis avril : voir « Acquis du document antérieur ».

## Événements Windows (Id 41 / 6008), lus le 27 nov au soir

Faits (journal System, heure locale ; la date de l'Id 41 est celle du boot qui suit le gel) :

- 14 couples Id 41 (Kernel-Power) / 6008 entre le 13 août et le 13 nov 2026 : 13/08 15:25, 22/08 18:50, 26/08 01:39, 10/09 14:57, 24/09 12:03, 18/10 19:12, 19/10 12:00 / 14:10 / 15:05, 21/10 11:52 / 13:53 / 16:04, 06/11 04:13, 13/11 20:02.
- Colonne « Bugcheck » des lignes 6008 : c'est l'**heure du dernier arrêt connu**, pas un code.
- `BugcheckCode` = 0 pour 12 événements sur 14 (coupure sans écran bleu enregistré). 131073 (0x20001) pour le 19/10 12:00:25 et le 21/10 16:04:55 : **`HYPERVISOR_ERROR`** (écran bleu ; minidumps `101926-29828-01` et `102126-20765-01`, paramètres du 21/10 : 0x32, 0x1, 0, 0), d'après le doc antérieur. Non analysé avec WinDbg. (Corrigé le 28 nov : « non interprété » et « pas d'écran bleu » étaient incomplets.)
- `SleepInProgress` = 0 pour les 14 : aucun événement pendant une transition de veille ou de reprise. **Nuance (doc antérieur)** : cela n'exclut pas la veille moderne. `CsEntryScenarioInstanceId` est non nul le 19/10 à 15:05 (= 3) et le 21/10 à 11:52 (= 4) ; des coupures sur batterie ont suivi de peu une sortie de veille moderne, et un `0x9F` (`DRIVER_POWER_STATE_FAILURE`) date du 12/07. Cette propriété n'a pas été relevée dans la sortie du 27 nov.
- `PowerButtonTimestamp` renseigné uniquement le 13/08 (FILETIME 134311008962511063, soit environ 15:21:36 locale) : gel suivi d'un appui long, cohérent avec le dernier signe de vie (15:14:22) et le boot (15:25:36). Valeur 0 pour les 13 autres : cela ne prouve ni l'absence d'appui (système figé, l'arrêt forcé peut ne pas être enregistré, hypothèse) ni une coupure spontanée.
- `Microsoft-Windows-WHEA-Logger` : aucun événement. La commande utilisée avait `-ErrorAction SilentlyContinue`, donc « aucun événement » et « fournisseur absent » ne se distinguent pas. Cohérent avec l'absence de MCE/AER côté Linux ; ne prouve pas que le matériel est sain.
- Écart dernier signe de vie (6008) → boot (Id 41) : 6 à 25 min pour la plupart (inférence : gel constaté puis reset manuel). Exceptions : 19/10 15:05 (25 s), 26/08 (environ 7 h, 6008 à 18:40 la veille), 06/11 (heure du 6008 : 05:05:04, **postérieure** à l'Id 41 : 04:13:13, incohérence d'horloge, cause inconnue).
- Le journal Windows ne remonte pas avant le 13/08 dans la sortie (rotation possible, non vérifiée) : l'absence d'événement avant cette date n'est pas une preuve. Le doc antérieur recense 15 Id 41 du 20/06 au 21/10, dont 3 avant le 13/08 (20/06 `0x3B`, 12/07 `0x9F`, 01/08 `0xBE`) : 15 − 3 + 2 (06/11, 13/11) = 14, cohérent avec une rotation. Des minidumps du 09/04 et du 07/06 prouvent aussi des plantages antérieurs au 20/06, alors qu'aucun Id 41 n'y était recensé : rotation probable là aussi.
- Aucun événement Windows les 30 sept. et 10-11 oct. (usage de Windows ces jours-là inconnu). La rafale Windows du 18-21 oct. précède d'un jour la rafale Linux du 22-23 oct. (observation, aucune conclusion).
- `LiveKernelReports` non analysés (doc antérieur) : WATCHDOG les 26/01, 25/09 et 06/10 ; AMD_REPORT_UM le 25/09. Ils couvrent des périodes sans Id 41 lu (25/09, 06/10) et un cas antérieur à avril (26/01).

Interprétation (hypothèses) :

- Signature proche sous Windows et sous Linux : gel total sans trace, pas de WHEA. Sous Windows, 12 événements sur 14 sont des coupures sans bugcheck, mais des écrans bleus aux codes variés existent avant et pendant la période (0x3B, 0x9F, 0xBE, 0x20001) ; le lien avec la veille concerne une partie des événements seulement. Windows n'était pas forcément en configuration par défaut : `IDLEDISABLE` est à 1 sur secteur depuis le 21/10 (voir « Acquis du document antérieur »). Les réglages Linux ne sont donc pas la cause racine. (Corrigé le 28 nov.) Orientation : matériel, firmware ou alimentation (CPU/iGPU, RAM, NVMe, EC, alimentation, thermique), **sans désigner de composant**. Thermique non retenu pour les gels Windows (41–58 °C, aucun throttling, HWiNFO du 21/10). RAM peu probable : MemTest86 sur une nuit complète et diagnostic mémoire Windows à 0 erreur (limites : voir « Acquis du document antérieur »).
- Rafales sous Windows (18/10 ×1, 19/10 ×3, 21/10 ×3) comme sous Linux : renforce l'hypothèse de périodes épisodiques (« bonne période ») et réduit la valeur probante de 3 h ou 12 h sans gel sous Linux.
- Des gels existent sous Windows en août-septembre, période de non-usage de Linux : la machine n'était pas saine à ce moment.
- Rappel : les événements Windows ne datent que les gels survenus sous Windows.

## Batterie et adaptateur secteur (rapport `powercfg` du 27 nov, 23:33)

- Batterie GA50358 : capacité de conception 90 005 mWh, charge complète 58 872 mWh (65,4 %, usure d'environ 35 %). Cycle count non renseigné.
- Historique de capacité : baisse régulière de 86,6 k mWh (juin 2022) à environ 61 k (avril 2026), puis 61,0 à 61,6 k jusqu'en juillet, 59,6 k fin sept., 58,9 k mi-nov. **Pas de chute vers le 10-11 avril** : la batterie n'explique pas le déclencheur. Le rapport mesure la capacité, pas la tenue en tension sous charge.
- Utilisation sur batterie (durée « active » par semaine) : 27 juil.-17 août : 4 h 33 à 6 h 47 ; 28 sept.-5 oct. : 1 min ; 19-26 oct. : 1 h 55 ; 2-9 nov. : 12 min ; autres semaines couvertes : aucune. Aucune donnée du 17 août au 21 sept. (couvre 22/08, 26/08 et 10/09). Du 20 au 27 nov : 100 % secteur.
- Événements Windows dans une semaine sans usage de la batterie, donc sur secteur : 24/09, 18/10, 13/11. Semaine du 19-26 oct. : 6 événements pour 1 h 55 de batterie, donc au plus 1 ou 2 concernés. 06/11 (04:13) : 12 min de batterie dans la semaine, improbable. 13/08 : semaine avec batterie, état inconnu. Granularité hebdomadaire seulement.
- Les « redémarrages inexpliqués sur batterie en septembre » (déclaratif) ne sont **pas corroborés** (semaine du 21-28 sept. : aucune batterie ; 17 août-21 sept. : pas de données). Ils ne sont pas non plus contredits.
- Données corrompues : durée sur secteur de 584 894 h pour la semaine du 5-12 oct. ; capacités agrégées multipliées par 3 (28 sept.-5 oct. : 181 108 / 273 565 mWh) et par 5 (5-12 oct. : 307 056 / 462 088 mWh). Suggère des sauts d'horloge, comme les durées négatives de `wtmp` et l'incohérence du 06/11. Coïncide avec les rafales Linux du 30 sept. et du 10-11 oct. Cause inconnue (pistes non vérifiées : RTC/CMOS, coupures brutales, double démarrage). Partiel (doc antérieur) : au démarrage, la RTC est décalée d'environ 2 h (probablement Windows en heure locale, Linux en UTC), puis corrigée par le réseau. Cela explique probablement une partie des durées négatives de `wtmp` et des boots Linux à fin antérieure au début, mais pas à lui seul les 584 894 h ni les capacités ×3 / ×5. Hors heure d'été, le décalage serait d'environ 1 h (inférence).
- Adaptateur : fourni avec la machine (déclaratif), étiquette 240 W, 20 V, 12 A, câble et boîtier sans anomalie visible. **Jamais testé électriquement ni remplacé** : non suspect visuellement, non testé.
- Conséquence : l'hypothèse « coupure sur batterie » n'est pas soutenue pour la majorité des gels. L'alimentation secteur (adaptateur, prise DC, circuits de charge, VRM) reste **non testée**.

## Acquis du document antérieur (`instabilite_system.md`, mis à jour le 21/10, séance du 23/10)

Faits repris du premier document, non revérifiés depuis. Heures Windows en heure locale ; heures des journaux Linux d'octobre à corriger (RTC, voir plus bas).

### Windows, avril → octobre

- Minidumps : `040926-10609-01` (09/04, **supprimé**, code perdu), `060726-11093-01` (07/06), `062026-12812-01` (20/06, `0x3B` SYSTEM_SERVICE_EXCEPTION), `080126-13812-01` (01/08, `0xBE` ATTEMPTED_WRITE_TO_READONLY_MEMORY), `101926-29828-01` (19/10, `0x20001` HYPERVISOR_ERROR), `102126-20765-01` (21/10, `0x20001`). Le `0x9F` (DRIVER_POWER_STATE_FAILURE) du 12/07 n'a pas de minidump. Cinq fichiers présents au 21/10, **aucun analysé** (WinDbg).
- 15 Id 41 recensés du 20/06 au 21/10 16:05, dont 5 avec code explicite (4 codes distincts) ; les autres ont `BugcheckCode` = 0. « Aucun avant le 20/06 » est à relativiser (rotation probable).
- 18/10 : plantage sur secteur, plus de 7 h après un réveil de veille.
- 19/10 : trois coupures sur batterie (15:05 à ~7 %, `CsEntryScenarioInstanceId` = 3 ; deux autres peu après sortie de veille moderne) et un BSOD `0x20001`.
- 21/10 11:52 : redémarrage sur batterie (56 %), machine au repos (`CsEntryScenarioInstanceId` = 4). HWiNFO : 41–46 °C, aucun throttling, 0 erreur PCIe ou disque.
- 21/10 ≈ 13:52 : gel complet sur secteur, ~2 h après le boot de 11:53, sans veille depuis, navigation web, CPU 3–9 %. Cœurs presque tous en C6 juste avant le gel ; `Recovery Count` du dGPU stable à 10 ; ni WHEA, ni TDR. L'heure du 6008 (13:39:49) n'est pas celle du gel.
- 21/10 16:02:19 : gel complet sur secteur, 2 h 09 après le boot de 13:53, sans veille ni changement de source ; BSOD `0x20001` (paramètres 0x32, 0x1, 0, 0). HWiNFO : CPU 2–4 %, 53–58 °C, 0 erreur PCIe, `Recovery Count` du dGPU à 16 (signification non vérifiée). Dernier échantillon : pic de boost (cœurs 6/7 à 4,44 GHz, ~1,3 V) après repos profond en C6. Antérieur au test `IDLEDISABLE`.
- Tests : MemTest86 sur une nuit complète (20/10) : 0 erreur ; diagnostic mémoire Windows : 0 erreur (nombre de passes non noté ; ces tests ne sollicitent pas les transitions d'idle ou de boost). `powercfg /energy` : aucun conflit de pilote ni réglage d'alimentation anormal. Batterie ~66 % (usure 33,9 % selon HWiNFO le 21/10).

### Test Windows `IDLEDISABLE` (début 21/10 à 19:15)

- Profil `SCHEME_BALANCED`. `IDLEDISABLE` (`5d76a2ca-e8c0-402f-a133-2158492d58ad`) : secteur (AC) passé de 0 à 1, batterie (DC) inchangée à 0, vérifié par `powercfg /qh`. Aucune autre modification.
- Protocole prévu : 2 à 3 jours sur secteur, sans autre changement. **Aucun résultat consigné ; état actuel non vérifié** (le réglage a pu être annulé ou le profil actif changer).
- Événements Windows postérieurs : 06/11 à 04:13 et 13/11 à 20:02, probablement sur secteur d'après le rapport batterie (granularité hebdomadaire).

### Linux, octobre

- Réglages antérieurs à cette synthèse : `processor.max_cstate=1` (amélioration « très nette » notée, jamais mesurée ; d'abord noté « gels réglés », infirmé par les gels du 11-12/10) ; `nvidia-driver-595-open` (modules signés Canonical, pas de MOK), puis `prime-select on-demand`, aujourd'hui `intel` ; `NVreg_DynamicPowerManagement` à `0x02` puis `0x00` dans deux fichiers au 23/10 ; `amd-pstate-epp` (governor `powersave`, EPP `performance`).
- 11/10 vers 15:2x, 15:30 et 22:59, puis 12/10 vers 00:01 : 4 gels malgré `max_cstate=1`. Seule trace : `snd_hda_intel 06:00.1: Refused to change power state from D0 to D3hot` (1 occurrence, vers 15:30 ; `06:00.1` = audio de l'iGPU AMD). 22:59 : après ~6 h stables ; 00:01 : à l'ouverture de session.
- Logs de ces gels potentiellement perdus : l'extension Chrome *Adblock Unlimited 1.1.13* bouclait (`syslog` à 17 Go, 96 184 messages `journald` supprimés). Extension supprimée, `syslog` vidé.
- 23/10 ≈ 19:11 (heure réelle ; journal 21:11) : gel 22 s après le boot (depuis Windows, `6.8.0-138`, `tsc=nowatchdog processor.max_cstate=1`), session GNOME X11 ouverte, gel dans l'explorateur de fichiers, Verr. Maj inopérant. Pilote NVIDIA non chargé. Aucun message `amdgpu`, `nvidia`, `Xid`, `MCE`, `AER`, `hung task`, NVMe ou NTFS ; `pstore` et `/var/crash` vides. Anomalies isolées, sans lien démontré : `usb 3-2: device descriptor read/64, error -110` (19:11:02, périphérique non identifié) ; `atkbd serio0: Failed to deactivate/enable keyboard` au démarrage (à comparer à un boot sain).
- 23/10 : gel du boot `recovery nomodeset dis_ucode_ldr` (sans `max_cstate=1` ni `tsc=nowatchdog`, sans pilote graphique, sans microcode OS) environ 3 min après le démarrage, juste après un `cd` dans la partition NTFS ; TSC marqué instable (1,7 ms sur 496 ms). Puis gel en session normale en fin de séance : ping muet, machine absente de l'interface de la box.
- Bilan 12/10 → 23/10 : 21 boots terminés, environ 15 sans arrêt propre (l'utilisateur force le redémarrage à chaque gel : beaucoup de vrais gels non consignés).
- Écartés au 23/10 : `ntfs-3g` (espace utilisateur, ne peut pas figer toute la machine), TRIM, `smartctl`, défaut du flash Kingston, extension Adblock (a seulement pollué les logs). Le `cd` sur NTFS : déclencheur possible ou coïncidence, non tranché.
- Microcode `0xa50000b` ; le noyau signale « IBPB-extending microcode not applied » (SRSO) et « no microcode » (TSA). `fwupd` : 7 appareils, dont 2 avec une mise à jour publiée, non identifiés (rien installé).
- Horloge : RTC décalée d'environ 2 h au démarrage ; heure réelle = heure du journal − 2 h tant que la RTC n'est pas resynchronisée. Ne pas croiser les heures Linux avec celles de Windows.
- Journal Linux : le doc antérieur le dit persistant mais remontant au 12/10 08:30 ; cette synthèse le dit persistant depuis le 23/10. Écart non résolu (rotation possible).
- Script `collecte_incident_linux.sh` v2.3 : défauts connus (indices de boot peu fiables, heure non corrigée, USB non identifié, NVMe nommés par `nvmeN`).

### Stockage (relevé du 23/10)

- Kingston NV1 1 To : Critical Warning 0x00, 0 erreur d'intégrité, 0 entrée au journal d'erreurs, usure 2 %, Power Cycles 39 337 (~2,8/h), Unsafe Shutdowns 506, 14 253 h. États PS3/PS4 supportés, `default_ps_max_latency_us` = 100000 à cette date.
- Samsung : usure 8 %, Power Cycles 51 969 (~6,4/h), Unsafe Shutdowns 340, 8 091 h. Critical Warning et erreurs d'intégrité **non relevés**.
- Compteurs élevés sur les deux SSD : le doc antérieur les attribue à la plateforme (veille, coupures) plutôt qu'à un disque. Interprétation, non démontrée.

## Croisement avec le document antérieur (28 nov)

Faits et hypothèses issus de la comparaison des deux documents.

1. **Windows a eu de vrais écrans bleus** (0x3B, 0x9F, 0xBE, 0x20001 ×2), pas seulement des coupures sans code. La signature « sans bugcheck » ne vaut que pour 12 des 14 événements lus le 27 nov. Quatre codes distincts plus des coupures brutes : compatible avec une instabilité matérielle ou firmware, sans la prouver. **Aucun minidump n'est analysé.** La présence d'un hyperviseur sous Windows 11 (VBS, WSL…) n'est pas vérifiée.
2. **Début d'avril** : un minidump Windows date du 09/04, 1 à 2 jours avant les premiers « crash » courts Linux (11/04). Hypothèse : début simultané sur les deux OS, donc cause commune ; un seul événement, contenu perdu. Le « début des freezes en mai » du doc antérieur correspond plutôt à l'aggravation du 16/05 ; `wtmp` fait foi. Le WATCHDOG du 26/01 montre que l'absence de problème Windows avant avril n'est pas établie.
3. **`IDLEDISABLE`** : s'il est toujours actif, Windows a gelé (06/11, 13/11) avec les états d'inactivité désactivés. Cela affaiblirait « C-states profonds » comme cause principale et empêcherait de transposer les essais Linux (`idle=poll`). Les runs Linux stables (≥ 11-12 h) contre des gels Windows demandent alors une explication : bonne période, mécanisme différent (transitions de fréquence, PCIe), ou test sans effet. À vérifier avant toute interprétation.
4. **Veille** : cause partielle seulement (19/10, 21/10 à 11:52, `0x9F`). Elle n'explique ni les gels sur secteur sans veille (21/10 à 13:52 et 16:02) ni les gels Linux.
5. **RAM, thermique, NVMe** : RAM peu probable (0 erreur, mais pas de stress sur idle/boost) ; thermique non retenu sous Windows (non mesuré sous Linux au moment d'un gel) ; NVMe : SMART propre au 23/10 pour le Kingston, Samsung partiel ; APST/ASPM déjà couverts par l'essai 1.
6. **Microcode** : piste distincte du BIOS (331 = dernière version). L'origine de `0xa50000b` (BIOS ou `amd64-microcode`) est inconnue ; les mitigations SRSO/TSA sont signalées non appliquées. Le gel du boot recovery (`dis_ucode_ldr`) s'est produit sans pilote graphique ni microcode OS, mais c'est un seul événement.
7. **Bloc PCIe/PM `06:00.x`** : le seul résidu Linux inexpliqué est le refus D0→D3hot du 11/10. `pcie_port_pm=off`, `amdgpu.runpm=0` et `amdgpu.dcdebugmask=0x10` sont dans l'essai 1 : en cas de bisection, ce groupe est suspect au même titre que `idle=poll`.

## Essai 0 (base seule) : terminé

- Gel n°1 (0a) : début 09:57:20 le 26 nov, fin du journal 10:33:09, tenue ≥ 35 min. Cmdline conforme. Aucun log utile (pas de MCE, AER, erreur `amdgpu`, `nvme` ou `pcie`).
- Gel n°2 (0b) : boot 10:34:42, NTFS monté, dernière entrée du journal 11:08:06, soit tenue ≥ 33 min. Gel avec écran noir et Caps Lock mort. Logs détaillés non relevés.
- Interprétation (hypothèse) : noyau figé sans trace, ce qui oriente vers un blocage bas niveau (CPU, firmware, alimentation, bus). Mais journald peut perdre les dernières secondes : l'absence de trace n'est pas une preuve.
- `max_cstate=1` ne suffit pas (fait).

## Essai 1 : configuration

Changements appliqués en même temps (essai groupé, volontairement non isolé ; le bloc F est finalement non vérifié, voir run 1 et run 2) :

- Cmdline : base + `idle=poll amd_pstate=disable pcie_aspm=off pcie_port_pm=off nvme_core.default_ps_max_latency_us=0 amdgpu.dcdebugmask=0x10 amdgpu.sg_display=0 amdgpu.runpm=0`. Vérifiée dans `/proc/cmdline` (encore le 27 nov, avec `vt.handoff=7` ajouté par le système).
- Effets vérifiés : `scaling_driver` = `acpi-cpufreq`, `pm_qos_latency_tolerance_us` = 0 sur nvme0 et nvme1.
- Bloc F (à chaud) : `echo on | sudo tee /sys/bus/pci/devices/0000:01:00.0/power/control`. **Abandonné le 27 nov** : constaté non actif (`auto`, GPU `suspended`) alors que le run 2 tenait sans gel (voir run 2). L'écho `on` de `tee` ne prouve pas la valeur effective.
- Volume NTFS démonté (ligne 14 de `/etc/fstab` commentée). Ne pas le remonter à la main pendant l'essai.

Critère : 3 h sans gel, à répéter une fois avant de conclure. Choisi car nettement supérieur au maximum récent observé (71 min). **Limite reconnue** : ce critère ne sépare pas l'effet des paramètres d'une « bonne période » (cf. rémission mai-septembre sans réglage).

## Essai 1, run 1 (26 nov) : critère atteint (bloc F non revérifié)

- Début 11:09:12 pour le boot (journal), bloc F appliqué vers 11:14:18 (`power/control` jamais relu ensuite). Tenue : **11 h 45 sans gel** (journal : dernière entrée 22:55:04). Fin de session : **arrêt volontaire** (déclaratif), donc durée = borne basse (observation censurée).
- Charge : travail réel (Codium, 3 terminaux, Chrome 3 à 5 onglets), avec environ 3 h de pauses (estimation). **Nature des pauses non précisée** (veille, écran éteint ou machine éveillée inactive). Une veille ne compte pas comme durée éveillée et peut masquer un défaut.
- Durée effective estimée ≈ 8 h 45, soit ≥ 7 fois le maximum récent (71 min).
- **Lecture prudente** : une seule observation, six blocs changés ensemble : cause non localisée. Compatible avec un effet des paramètres, avec un contournement, ou avec une bonne période (alternative affaiblie depuis la correction sur mai-septembre, voir Historique).

## Essai 1, run 2 (27 nov) : critère atteint, bloc F constaté non actif

- Boot à 09:41:11 (journal 09:41:17), `uptime -s` inchangé à 22:29 : aucun redémarrage. Cmdline complète, `acpi-cpufreq`, `pm_qos_latency_tolerance_us` = 0 sur nvme0 et nvme1 (vérifiés ~22:28).
- Bloc F oublié après le boot, puis réappliqué : début de la répétition 11:17:15, fin du critère 14:17:15.
- **Aucun gel (déclaratif) jusqu'à 22:29** : 12 h 48 depuis le boot, 11 h 12 depuis 11:17:15. Critère de 3 h largement dépassé. Fin de session prévue : arrêt volontaire pour passer sous Windows (heure à noter).
- **Écart de protocole** : à 22:28, `power/control` = `auto` et `runtime_status` = `suspended`. Le bloc F n'était donc pas actif. Moment du retour à `auto` inconnu ; il est possible que F n'ait jamais été effectif (la sortie `on` de `tee` est un écho). Cause non identifiée (voir faits vérifiés, piste abandonnée par choix de l'utilisateur).
- **Conséquence** : la configuration tenue sans gel sur ≥ 12 h est A à E, avec F actif sur une durée indéterminée (peut-être nulle). F n'est pas nécessaire en pratique à ce stade (hypothèse non prouvée, le même doute vaut pour le run 1).
- Thermique (22:28) : Tctl 82,8 °C (acpitz 82 °C), amdgpu edge 68 °C, PPT 63 W, ventilateurs 3600/3700 RPM, NVMe 35,9 °C. Seuil de throttling Ryzen 5000H ≈ 95 °C (valeur habituelle, non vérifiée sur ce modèle). Coût de `idle=poll` : chaleur, bruit, usure thermique.
- Nature des pauses (veille ou inactivité éveillée) : toujours non précisée.
- **Déclaratif** : l'utilisateur retrouve un usage de Linux qu'il n'avait pas connu depuis mai. Indice, non preuve.
- Limite : sans contrôle (retour à la base seule), on ne sépare pas l'effet des paramètres d'une période favorable.

## Suite prévue

1. **Maintenant : passage sous Windows.** Lecture des événements : `Get-WinEvent -FilterHashtable @{LogName='System'; Id=41,6008} | Select TimeCreated, Id, @{n='Bugcheck';e={$_.Properties[0].Value}}` (lecture de `Bugcheck` pour l'Id 41 à confirmer sur le résultat). Les dates comptent plus que le code : croiser avec les « crash » Linux (surtout autour du 30 sept. et mai-septembre). Si Windows gèle aussi sans lien avec Linux, les réglages Linux ne sont pas la cause : orienter vers matériel, alimentation, batterie. Les événements Windows ne datent que les gels survenus sous Windows.
   **Fait** (27 nov au soir) : résultats dans la section « Événements Windows ». Même signature sous Windows, réglages Linux non cause racine, pas de corrélation de dates établie avec les gels Linux.
2. **Retour sous Linux** : vérifier `uptime -s`, `/proc/cmdline`, `scaling_driver`. Ne pas réappliquer le bloc F. Utiliser la machine avec la configuration A à E sans la modifier. Si gel : noter l'heure et la durée, redémarrer, lire les logs du boot précédent (commandes ci-dessous) **avant** toute modification.
3. Optionnel, test de contrôle : retour à la base seule pendant plusieurs jours pour voir si les gels reviennent. C'est ce test qui sépare paramètres et bonne période. Non nécessaire si l'objectif est seulement de travailler.
4. Optionnel, réduire la chaleur : retirer **un** paramètre à la fois (`idle=poll` en premier ; `max_cstate=1` est déjà l'alternative), quelques jours par étape, même critère de charge. Un gel ramène aux logs avant toute autre modification.
5. Bisection complète (blocs A à E, NTFS compris) seulement si le contrôle ou un retrait fait revenir les gels.
6. Optionnel : noyau 6.8.0-149 avec la **base seule** (une variable à la fois). Un gel exclurait une régression propre à -136/-138 sans trancher entre matériel et paramètres. Un résultat stable serait ambigu. Retrouver -124 non recommandé.
7. Optionnel : un essai sans `max_cstate=1` pour valider l'impression d'amélioration.
8. **Prochaine étape, au retour sous Linux** : état SMART des deux NVMe (commandes ci-dessous, lecture seule). Informatifs : `Critical Warning`, `Media and Data Integrity Errors`, `Error Information Log Entries`, `Percentage Used`. `Unsafe Shutdowns` s'incrémente à chaque coupure non propre, quelle qu'en soit l'origine : il ne dit rien sur la cause. Comparer au relevé du 23/10 (doc antérieur : Kingston 506, Samsung 340) : le delta compte les coupures non propres depuis cette date, tous OS confondus. Identifier les disques par modèle, pas par `nvmeN`.
9. Optionnel : test avec un autre adaptateur de puissance au moins équivalente, si disponible, plusieurs jours, une seule variable à la fois. C'est le seul test qui tranche l'alimentation secteur ; sinon, piste laissée ouverte.
10. Si un gel survient sous Windows : relire `PowerBtn` et WHEA pour l'événement concerné (commandes ci-dessous).
11. Windows, lecture seule : état de `IDLEDISABLE` (profil actif et valeurs AC/DC) ; relire les Id 41 par noms de champs (`SleepInProgress`, `CsEntryScenarioInstanceId`). Sert à interpréter les gels du 06/11 et 13/11. Ne rien modifier (commandes ci-dessous).
12. Windows : copier les 5 minidumps de `C:\Windows\Minidump\` hors du dossier système (celui du 09/04 a disparu), lister `LiveKernelReports`, puis WinDbg (`!analyze -v`), en priorité sur les deux `HYPERVISOR_ERROR` (19/10 et 21/10).
13. À confirmer, indépendamment de l'ordre : sauvegarde de `DocumentsSSD` sur l'iMac (le NTFS partagé contient les documents ; ~15 arrêts non propres Linux depuis le 12/10).
14. Linux : `netconsole` vers l'iMac (Ethernet filaire) pour capter le dernier message du noyau avant un gel sans passer par le disque (journald perd les dernières secondes).
15. Linux, lecture seule : origine du microcode, RTC en heure locale ou non, provenance de `71-nvidia.rules` (commandes ci-dessous). Ne décider d'une action qu'ensuite.
16. Optionnel, lecture seule : identifier le périphérique `usb 3-2` (contrôleurs xHCI `06:00.3/.4`) ; `fwupdmgr get-updates` (rien installer sans accord préalable) ; vérifier que le démarrage rapide de Windows est désactivé ; Observateur d'événements Windows, sources `stornvme`, `disk`, `Ntfs` (ID 129, 153, 140, 55) autour des incidents.

## Hypothèses ouvertes (non établies)

- Les paramètres du run 1 et du run 2 seraient un contournement plutôt qu'un correctif. L'alternative « bonne période » est affaiblie par la correction de l'utilisateur sur mai-septembre (non-usage, pas rémission) et par 0a/0b (base seule : gels en ~35 min), mais pas écartée faute de contrôle.
- Rôle du bloc F : inconnu, probablement nul ou faible puisque le run 2 tient avec le GPU suspendu (non prouvé).
- Régression noyau (corrélation partielle avec -107 à -117 et -136/-138, affaiblie par les gels sous -111 et -117 et par Windows).
- Cause matérielle ou alimentation (batterie, adaptateur d'origine éventuellement usé, carte mère, RAM) : appuyée par les redémarrages Windows sur batterie en septembre (peu documentés), les gels précoces et l'absence de trace dans les logs. RAM : MemTest86 et diagnostic Windows propres (28 nov, doc antérieur).
- Événement déclencheur vers le 10-11 avril 2026 : **non identifié**. Candidat (doc antérieur) : minidump Windows du 09/04 (supprimé, code perdu), 1 à 2 jours avant les premiers « crash » courts Linux. Indice d'un début simultané sur les deux OS, non prouvé.
- Gels précoces : défaut touchant l'initialisation (GPU/affichage, firmware, bus). Observation : au boot, `01:00.0` est désigné « boot VGA device » par `vgaarb` avant que l'affichage passe par l'iGPU ; aucune conclusion.
- NVIDIA hors de cause dans ce mode : maintenu, sous réserve de `readlink`/`lsmod` non collés.
- 28 nov : cause sous les deux OS (matériel, firmware, alimentation) plus probable que les réglages Linux, vu les gels Windows de même signature. Non prouvé, aucun composant désigné.
- 28 nov : épisodicité des gels (rafales sur les deux OS) : renforce l'alternative « bonne période », ce qui nuance la formulation « affaiblie » ci-dessus.
- 28 nov : alimentation sur batterie non soutenue (au moins 3 événements Windows sur secteur) ; capacité batterie à 65 % sans chute en avril ; alimentation secteur non testée.
- 28 nov : anomalies d'horloge (`wtmp`, 06/11 Windows, rapport batterie du 28 sept. au 12 oct.), cause inconnue.
- 28 nov (doc antérieur) : hypothèses issues du premier document (`IDLEDISABLE` et gels Windows du 06/11 et 13/11, `HYPERVISOR_ERROR`, microcode, bloc PCIe/PM `06:00.x`, gel du boot recovery) : voir « Croisement avec le document antérieur ».

## Commandes utiles

Logs du boot précédent après un gel :

```bash
journalctl --list-boots | tail -3
sudo journalctl -b -1 -n 30 --no-pager
sudo journalctl -b -1 -p warning --no-pager | tail -40
sudo journalctl -b -1 -k --no-pager | grep -i -E 'mce|amdgpu|nvme|pcie|aer|xid'
sudo journalctl -b -1 -k -g 'Kernel command line' --no-pager | tail -1
```

Vérifier l'essai en cours :

```bash
uptime -s
cat /proc/cmdline
cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_driver
grep -H . /sys/class/nvme/nvme*/power/pm_qos_latency_tolerance_us
cat /sys/bus/pci/devices/0000:01:00.0/power/control
sensors
```

Historique (lecture seule) :

```bash
last -F | head -60
last -F -f /var/log/wtmp.1 > ~/stab/last-wtmp1.txt
grep crash ~/stab/last-wtmp1.txt | tail -30
dpkg -l 'linux-image-6.8*' | grep ^ii
```

Windows (PowerShell) :

```powershell
Get-WinEvent -FilterHashtable @{LogName='System'; Id=41,6008} | Select TimeCreated, Id, @{n='Bugcheck';e={$_.Properties[0].Value}}
Get-WinEvent -FilterHashtable @{LogName='System'; Id=41} | Select TimeCreated, @{n='Bugcheck';e={$_.Properties[0].Value}}, @{n='Sleep';e={$_.Properties[5].Value}}, @{n='PowerBtn';e={$_.Properties[6].Value}}
Get-WinEvent -FilterHashtable @{LogName='System'; ProviderName='Microsoft-Windows-WHEA-Logger'} | Select TimeCreated, Id, LevelDisplayName, Message | Format-List
powercfg /batteryreport /output "$env:USERPROFILE\batt.html"
```

Sur les lignes 6008, la colonne « Bugcheck » est en fait l'heure du dernier arrêt connu. Indices de propriétés de l'Id 41 : 0 (BugcheckCode) et 6 (PowerButtonTimestamp) cohérents avec la sortie du 27 nov ; l'indice 5 (SleepInProgress) n'est pas confirmé (valeur 0 partout). Pour WHEA, ne pas ajouter `-ErrorAction SilentlyContinue` (une erreur de fournisseur absent resterait visible).

Windows, état de `IDLEDISABLE` et champs de l'Id 41 par nom (lecture seule) :

```powershell
powercfg /getactivescheme
powercfg /qh SCHEME_CURRENT SUB_PROCESSOR 5d76a2ca-e8c0-402f-a133-2158492d58ad
Get-WinEvent -FilterHashtable @{LogName='System'; Id=41} | ForEach-Object { $d=@{}; ([xml]$_.ToXml()).Event.EventData.Data | ForEach-Object { $d[$_.Name]=$_.'#text' }; [pscustomobject]@{Heure=$_.TimeCreated; Bugcheck=$d.BugcheckCode; Sleep=$d.SleepInProgress; Cs=$d.CsEntryScenarioInstanceId; Btn=$d.PowerButtonTimestamp} }
```

Windows, préserver les minidumps (PowerShell administrateur) :

```powershell
New-Item -ItemType Directory "$env:USERPROFILE\Documents\dumps" -Force
Copy-Item C:\Windows\Minidump\*.dmp "$env:USERPROFILE\Documents\dumps"
Get-ChildItem C:\Windows\LiveKernelReports -Recurse | Select FullName, Length, LastWriteTime
```

Linux, microcode, horloge, règles NVIDIA, USB (lecture seule) :

```bash
grep -m1 microcode /proc/cpuinfo
sudo dmesg | grep -i microcode
apt policy amd64-microcode
timedatectl
dpkg -S /lib/udev/rules.d/71-nvidia.rules
lsusb -t
```

État SMART des NVMe (Linux, lecture seule ; paquet `smartmontools`) :

```bash
sudo smartctl -a /dev/nvme0n1 | grep -E 'Model|Critical Warning|Percentage Used|Media and Data|Error Information|Unsafe Shutdowns|Power On Hours|Power Cycles'
sudo smartctl -a /dev/nvme1n1 | grep -E 'Model|Critical Warning|Percentage Used|Media and Data|Error Information|Unsafe Shutdowns|Power On Hours|Power Cycles'
```

## Retour arrière

```bash
sudo cp ~/stab/grub.orig /etc/default/grub
sudo cp ~/stab/fstab.orig /etc/fstab
sudo update-grub
sudo reboot
```

Si le système ne démarre plus : au démarrage, maintenir Échap (UEFI) pour afficher GRUB, sélectionner Ubuntu, touche `e`, retirer les paramètres ajoutés sur la ligne `linux`, démarrer avec `Ctrl+X`. Modification valable pour ce démarrage seulement.

Windows, arrêt du test `IDLEDISABLE` (seulement sur décision explicite) : `powercfg /setacvalueindex SCHEME_CURRENT SUB_PROCESSOR 5d76a2ca-e8c0-402f-a133-2158492d58ad 0` puis `powercfg /setactive SCHEME_CURRENT` (valeurs d'origine : AC = 0, DC = 0).

## Informations encore manquantes

- Heure de l'arrêt volontaire du run 2 (passage sous Windows) et nature des pauses (veille ou inactivité éveillée).
- Dates et codes des événements Windows Id 41/6008.
- Événement survenu vers le 10-11 avril 2026 (mise à jour firmware/BIOS, matériel, choc, déplacement, usage, environnement thermique). Piste : minidump Windows du 09/04 (supprimé).
- Les boots courts « crash » récents sont-ils des gels ou des resets volontaires ? Seul le boot -5 (25 nov) a été examiné : fin sans message d'arrêt, non tranché.
- Logs détaillés du gel 0b ; fin des boots -3 et -2 (message d'arrêt ou non).
- Memtest : MemTest86 sur une nuit complète (20/10) = 0 erreur et diagnostic mémoire Windows = 0 erreur (doc antérieur) ; nombre de passes et lien avec « memtest86+ » non précisés.
- État de l'adaptateur secteur (d'origine) et de la batterie.
- Noyau 149 : jamais testé.
- Cause du retour de `power/control` à `auto` (abandonnée) ; sorties de `readlink` du pilote de `01:00.0` et de `lsmod`.
- Heure exacte de l'arrêt volontaire du run 1 (26 nov), si utile.
- **Résolu le 28 nov** : dates et codes des événements Windows Id 41/6008 (voir section dédiée) ; état de la batterie (65 %, cycle count non renseigné) ; adaptateur (240 W conforme à l'étiquette, visuel normal, non testé).
- Nouveau, ouvert : état SMART des deux NVMe (relevé partiel du 23/10 dans le doc antérieur, à refaire pour comparer) ; analyse WinDbg des 5 minidumps (131073 = `HYPERVISOR_ERROR`, corrigé le 28 nov) ; test avec un autre adaptateur ; cause des sauts d'horloge ; fonctionnement sur secteur ou batterie des événements Windows d'août-septembre (aucune donnée du 17 août au 21 sept.) ; heure de l'arrêt volontaire du run 2.
- Nouveau, ouvert (doc antérieur) : état actuel de `IDLEDISABLE` et résultat du test ; sauvegarde de `DocumentsSSD` sur l'iMac faite ou non ; `netconsole` non mis en place ; 2 mises à jour `fwupd` publiées non identifiées ; démarrage rapide Windows désactivé ou non ; `LiveKernelReports` non analysés ; origine du microcode `0xa50000b` ; réglage RTC Windows/Linux ; SMART complet du Samsung ; périphérique `usb 3-2` (erreur -110) non identifié.

## Journal des essais

| Essai | Paramètres (en plus de la base) | Début | Durée tenue | Résultat |
| --- | --- | --- | --- | --- |
| Antérieur, Linux (doc antérieur) | Base seule (`tsc=nowatchdog processor.max_cstate=1`) | 11/10 → 23/10 | de 22 s à ~6 h | Gels : 11/10 ×3, 12/10 ×1, 23/10 ×2 (+ boot recovery sans `max_cstate=1`) ; ~15 boots sur 21 sans arrêt propre (12 → 23/10). Amélioration « très nette » attribuée à `max_cstate=1` : jamais mesurée |
| Antérieur, Windows `IDLEDISABLE` = 1 (secteur) | Profil `SCHEME_BALANCED`, AC = 1, DC = 0 | 21/10 19:15 | non consignée | Aucun résultat consigné ; état actuel inconnu ; événements Windows postérieurs : 06/11 04:13, 13/11 20:02 |
| 0a | Aucun | 26 nov 09:57:20 | ≥ 35 min | Gel complet, aucun log utile |
| 0b | Aucun (NTFS monté) | 26 nov 10:34:42 | ≥ 33 min (journal) | Gel, écran noir, Caps Lock mort |
| 1, run 1 | A à F, NTFS démonté | 26 nov 11:09:12 (bloc F vers 11:14:18, non revérifié) | 11 h 45 (dont ~3 h de pauses) | Stable, critère atteint ; arrêt volontaire (durée = borne basse) |
| 1, run 2 | A à E (F constaté non actif à 22:28), NTFS démonté | 27 nov, boot 09:41:11 (répétition 11:17:15) | ≥ 12 h 48 depuis le boot, ≥ 11 h 12 depuis 11:17:15 (à 22:29) | Stable, critère atteint ; arrêt volontaire prévu (durée = borne basse) |

## En cours

Session Linux du 27 nov sans gel jusqu'à l'arrêt volontaire prévu (heure non notée). Journal Windows et rapport batterie lus le 27 nov au soir (voir sections dédiées). Prochaine étape : retour sous Linux, vérifications habituelles, puis état SMART des NVMe (Suite prévue, point 8).

28 nov : document antérieur intégré. Si la machine est encore sous Windows : relever l'état de `IDLEDISABLE` et préserver les minidumps (Suite prévue, points 11 et 12), en lecture seule. Ne pas remettre `IDLEDISABLE` à 0 sans décision explicite.

## Consignes pour la suite

- Au retour sous Linux : vérifier `uptime -s`, `/proc/cmdline`, `scaling_driver`, puis utiliser la machine sans modifier la configuration. Ne pas réappliquer le bloc F.
- La ligne 14 de `/etc/fstab` (NTFS) reste commentée : ne pas la rétablir sans décision explicite.
- Ne rien modifier avant d'avoir lu les logs du boot précédent en cas de gel.
- Windows : ne pas modifier `IDLEDISABLE` (relever d'abord son état) ; préserver les minidumps avant tout nettoyage de disque ou de journaux.
