# Synthèse stabilité ROG Strix G713QM

Mise à jour : 2026-12-01.
Ce fichier = état des connaissances, protocole de test, actions.
Fichiers complementaires :
  - `synthese-stabilite-annexe.md`
  - `synthese-stabilite-chronologie_linux.md`
  - `synthese-stabilite-chronologie_windows.md`

## État actuel

- Config Linux en place : base + blocs A à E (cmdline), NTFS démonté.
- Bloc F (GPU `power/control`) abandonné le 2026-11-27, effectivité jamais prouvée.
- Base seule (essai 0) : 2 gels en ~35 min chacun, le 2026-11-26.
- Essai 1 : 5 runs consécutifs sans gel, ~42 h cumulées (maximum 13 h 05), tous terminés par un arrêt propre.
- **Observation, pas un fait** : A à E ont coïncidé avec la stabilité ; `max_cstate=1` seul a gelé 2 fois sur 2.
- N = 2 pour la base seule, sans contrôle : l'effet des paramètres et une « bonne période » ne sont pas séparés.
- Même signature sous Windows et sous Linux : gel total sans trace, pas de WHEA.
- Cause, composant et déclencheur (vers le 2026-04-10/11) : non identifiés.
- Coût du contournement : `idle=poll` (chaleur, bruit ; Tctl 82,8 °C au run 2).
- Prochaine décision (à trancher par l'utilisateur) : test d'alimentation, voir « Actions restantes ».

## Consignes de collaboration

- Une étape, une action à la fois ; attendre le retour de l'utilisateur avant d'enchaîner.
- Ne pas proposer plusieurs pistes en même temps.
- Réponses courtes, objectives, sans flatterie.
- Distinguer faits, consensus, hypothèses ; signaler erreurs, biais et incertitudes.
- Ne pas redemander ce qui figure ici.

## Invariants du dossier (garde-fous techniques)

- La ligne 14 de `/etc/fstab` (NTFS) reste commentée : ne pas la rétablir sans décision explicite.
- En cas de gel Linux : ne rien modifier avant d'avoir lu les logs du boot précédent.
- Windows : ne pas modifier `IDLEDISABLE` sans avoir relevé d'abord son état.
- Windows : préserver les minidumps avant tout nettoyage de disque ou de journaux.
- Format du document : une phrase par ligne (diffs git lisibles), pas plus de deux niveaux de puces.

## Machine

ASUS ROG Strix G713QM 1.0, Ryzen 9 5900HX, RTX 3060 Mobile / Max-Q, iGPU AMD Cezanne.
BIOS G713QM.331 (dernière version).
Adaptateur d'origine (240 W, 20 V, 12 A), sans anomalie visible, jamais testé électriquement ni remplacé.
Hors garantie (neuve en novembre 2021, reprise d'occasion en juin 2022).
Écran interne et HDMI externe sur l'iGPU AMD ; la RTX 3060 ne pilote aucun écran.
Double démarrage : Windows 11 Famille 25H2 ; Ubuntu 22.04, noyaux série 6.8.0 (138 puis 149 durant l'essai 1).
Stockage (noms `nvme0`/`nvme1` instables, identifier par modèle) :
- Kingston NV1 1 To (firmware `S8B40103`, sans DRAM, HMB 64 Mo) : Ubuntu (ext4), EFI Linux, NTFS `DocumentsSSD`.
- Samsung MZVLQ512HBLU : Windows (disposition ASUS d'origine).

## Problème

Depuis avril 2026, gels totaux sous Linux (Caps Lock mort, parfois écran noir).
Certains gels surviennent très tôt (juste après le boot ou avant le bureau).
Instabilités aussi sous Windows, moins fréquentes (BSOD de codes variés, coupures brutes).
Ces gels ont entraîné un usage important de Windows en remplacement.
Détail des incidents : annexe.

## Interprétation et hypothèses

### Orientation générale

Matériel, firmware ou alimentation, sans composant désigné.
Appuis : signature identique sur deux OS, absence de trace, gels précoces, BSOD de codes variés, rafales épisodiques.
Limite : formulation trop large pour être falsifiée ; seuls des tests discriminants la précisent.

### Hypothèses actives (non départagées)

- **H1, alimentation** (adaptateur, batterie, carte mère).
  - Pour : redémarrages Windows sur batterie en septembre (peu documentés), gels précoces, pas de trace.
  - Contre : au moins 3 événements Windows sur secteur ; capacité batterie à 65 % sans chute en avril 2026 (le rapport mesure la capacité, pas la tenue en tension).
  - Départage : autre adaptateur, ou secteur sans batterie.
- **H2, états d'inactivité profonds du CPU (C6, transitions de boost).**
  - Pour : freezes Windows du 2026-10-21 précédés de C6 ; stabilité Linux avec `idle=poll` et A à E.
  - Contre : `max_cstate=1` seul a gelé (2 runs) ; sous Windows, des événements existent après le début de `IDLEDISABLE=1` sur secteur (2026-11-06, 2026-11-13).
  - Nature de ces deux événements (coupure brute ou BSOD) non consignée.
  - Départage : retrait d'un paramètre à la fois (`idle=poll` en premier).
- **H3, bonne période plutôt que correctif.**
  - Pour : rafales épisodiques sur les deux OS ; absence de contrôle ; critère de 3 h non discriminant.
  - Contre : 0a/0b (base seule, gels en ~35 min), non-usage de Linux de mai à septembre (pas une rémission).
  - Départage : retour à la base seule pendant plusieurs jours.

### Affaiblies ou peu probables (non exclues)

- Thermique : Windows à 41–58 °C, aucun throttling.
- RAM : MemTest86 et diagnostic Windows propres (limites : transitions d'idle/boost non sollicitées, nombre de passes non noté).
- Régression noyau : corrélation partielle avec -107 à -117 et -136/-138, affaiblie par les gels sous -111 et -117 et par Windows.
- Batterie comme déclencheur : pas de chute de capacité vers le 2026-04-10/11.
- NVIDIA : hors de cause dans ce mode (`prime-select` = `intel`), sous réserve de `readlink`/`lsmod` non collés.
- USB (`usb 3-2`, erreur -110 isolée) : aucun lien démontré.

### Observations non conclusives

- Déclencheur possible : minidump Windows du 2026-04-09 (supprimé, code perdu), 1 à 2 jours avant les premiers « crash » courts Linux.
- Indice d'un début simultané sur les deux OS, non prouvé.
- Au boot, `01:00.0` est « boot VGA device » pour `vgaarb` avant bascule sur l'iGPU ; aucune conclusion.
- Gels précoces : évoquent un défaut touchant l'initialisation (affichage, firmware, bus), hypothèse seulement.

## Tests

### Windows : `IDLEDISABLE` (depuis 2026-10-21 19:15)

Objectif : tester l'hypothèse H2 sous Windows.
État initial (profil `SCHEME_BALANCED`) : `AC` = 0, `DC` = 0.
Modification : `AC` = 1 (secteur seulement), `DC` inchangé à 0.
Résultat partiel : événements Windows postérieurs (2026-11-06 04:13, 2026-11-13 20:02), probablement sur secteur.
Pas de bilan consigné au-delà.
Arrêt seulement sur décision explicite :

```
powercfg /setacvalueindex SCHEME_CURRENT SUB_PROCESSOR 5d76a2ca-e8c0-402f-a133-2158492d58ad 0
powercfg /setactive SCHEME_CURRENT
```

### Linux : base et sauvegardes

Base : `GRUB_CMDLINE_LINUX_DEFAULT="quiet splash tsc=nowatchdog processor.max_cstate=1"`.
Sauvegardes dans `~/stab/` : `grub.orig`, `cmdline.orig`, `etat-origine.txt`, `fstab.orig`, `last-wtmp1.txt`.
Script `stab-etat.sh` (lecture seule, modes `origine` et `courant`).
Procédure détaillée : `stab-procedure.md` (non inclus).
`/etc/default/grub.d/init-select.cfg` ne définit aucune ligne `GRUB_CMDLINE`.

### Linux : essai 1 (configuration)

Essai groupé, volontairement non isolé.
Blocs A à E : base + `idle=poll amd_pstate=disable pcie_aspm=off pcie_port_pm=off nvme_core.default_ps_max_latency_us=0 amdgpu.dcdebugmask=0x10 amdgpu.sg_display=0 amdgpu.runpm=0`.
Effets vérifiés : `scaling_driver` = `acpi-cpufreq`, `pm_qos_latency_tolerance_us` = 0 sur nvme0 et nvme1.
NTFS démonté ; ne pas le remonter à la main pendant l'essai.
Bloc F : abandonné, non vérifié (voir annexe).

Critère initial : 3 h sans gel, à répéter une fois.
Statut : **atteint et dépassé** (runs 1 et 2, > 11 h) ; devenu non discriminant pour trancher entre effet des paramètres et bonne période (H3).
Un nouveau critère n'a pas été défini : à décider avec la prochaine variable testée.

### Retour arrière Linux

```bash
sudo cp ~/stab/grub.orig /etc/default/grub
sudo cp ~/stab/fstab.orig /etc/fstab
sudo update-grub
sudo reboot
```

Attention : `fstab.orig` rétablit la ligne 14 (NTFS), voir invariants.
Si le système ne démarre plus : maintenir Échap (UEFI) pour afficher GRUB, sélectionner Ubuntu, touche `e`, retirer les paramètres ajoutés sur la ligne `linux`, `Ctrl+X`.
Valable pour ce démarrage seulement.

### Journal des essais (UTC)

| Essai | Paramètres (en plus de la base) | Config vérifiée | Usage | Noyau | Début | Fin | Durée | Arrêt | Résultat |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 0a | Aucun | cmdline conforme | non consigné | non consigné | 2026-11-26 09:56:55 CET | 2026-11-26 10:33:09 CET (estimée) | ≥ 35 min | Forcé | Gel |
| 0b | Aucun (NTFS monté) | non consignée | non consigné | non consigné | 2026-11-26 10:34:42 CET | 2026-11-26 11:08:06 CET (estimée) | ≥ 33 min | Forcé | Gel |
| 1, run 1 | A à E, NTFS démonté | A à E oui ; F jamais relu | travail réel, ~3 h de pauses (nature inconnue) | 6.8.0-138 | 2026-11-26 11:09:11 CET | 2026-11-26 22:55:03 CET | 11:45:52 | Volontaire | Stable |
| 1, run 2 | A à E, NTFS démonté | A à E oui (22:28) ; F non actif | pauses de nature non précisée | 6.8.0-138 | 2026-11-27 09:41:17 CET | 2026-11-27 22:46:54 CET | 13:05:37 | Volontaire | Stable |
| 1, run 3 | A à E | cmdline oui ; F non relevé | non précisé | 6.8.0-149 | 2026-11-28 01:14:01 CET | 2026-11-28 04:04:45 CET | 2:50:44 | Volontaire | Stable |
| 1, run 4 | A à E | cmdline oui ; F non relevé | non précisé | 6.8.0-149 | 2026-11-28 10:36:26 CET | 2026-11-28 16:22:14 CET | 5:45:48 | Volontaire | Stable |
| 1, run 5 | A à E | cmdline oui ; F non relevé | non précisé | 6.8.0-149 | 2026-11-28 17:53:02 CET | 2026-11-29 02:23:32 CET | 8:30:30 | Volontaire | Stable |
| 1, run 6 | A à E | cmdline oui ; F non relevé | non précisé | 6.8.0-149 | 2026-11-29 10:39:49 CET | 2026-11-30 01:32:18 CET | 14:52:29 | Volontaire | Stable |

Écarts de protocole connus : F non actif au run 2 ; changement de noyau 138 → 149 au run 3 (raison inconnue).

## Actions restantes

### Priorité : test d'alimentation (une seule variable)

Variable la moins testée et la moins coûteuse.
Autre adaptateur de puissance au moins équivalente, ou secteur sans batterie si faisable sans risque.
À mener avec la base seule (gel en ~35 min observé, signal rapide), en séquence A/B/A (adaptateur d'origine, autre adaptateur, retour à l'origine) pour ne pas confondre avec H3.
Critère à fixer avant le test.

### Autres actions, optionnelles

- Contrôle : retour à la base seule pendant plusieurs jours (sépare paramètres et bonne période, H3).
- Réduire la chaleur : retirer un paramètre à la fois (`idle=poll` en premier), quelques jours par étape ; un gel ramène aux logs avant toute autre modification.
- Bisection complète (blocs A à E, NTFS compris) seulement si le contrôle ou un retrait fait revenir les gels.
- Un essai sans `max_cstate=1`.

### Windows

- Si un gel survient : relire `PowerBtn` et WHEA.
- Lecture seule : état de `IDLEDISABLE`, Id 41 par noms de champs.
- Copier les 5 minidumps, lister `LiveKernelReports`, puis WinDbg (en priorité les deux `HYPERVISOR_ERROR`).
- Observateur d'événements, sources `stornvme`, `disk`, `Ntfs` (ID 129, 153, 140, 55) autour des incidents.

## Questions ouvertes

### Bloquantes pour l'interprétation

- Boots courts « crash » récents : gels ou resets volontaires ? Seul le boot -5 (2026-11-25) a été examiné.
- Nature des événements Windows du 2026-11-06 et 2026-11-13 (coupure brute ou BSOD), et source d'alimentation exacte.
- Nature des pauses des runs 1 à 5 (veille ou éveillé inactif) : conditionne la portée du résultat.

### Secondaires

- Gel 0b : logs détaillés non relevés ; fin des boots -3 et -2 (message d'arrêt ou non).
- `readlink` du pilote de `01:00.0` et `lsmod` non collés.
- MemTest86 et diagnostic Windows : nombre de passes non précisé.
- Heure exacte des arrêts volontaires des runs 1 et 2.

## Règles d'édition

- Ce fichier garde l'état actuel, les hypothèses, le protocole et les actions.
- Un point tranché (résolu, écarté, obsolète) est déplacé vers l'annexe, pas laissé en tête.
- Une correction remplace la formulation erronée ; l'historique des corrections reste dans git, pas dans le texte.
- Un résultat de test est écrit dans la section du test, pas dans une autre.
- Un fait établi se distingue d'une observation : un résultat sur peu de runs reste une observation.
