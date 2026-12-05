# Diagnostic freezes Linux

Etat au 05/12/2026 vers vers 12 h 50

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

## Configuration stable (≈99 h de sessions propres, noyaux 138 et 149, NTFS non monté automatiquement)
`quiet splash tsc=nowatchdog processor.max_cstate=1 idle=poll amd_pstate=disable pcie_aspm=off pcie_port_pm=off nvme_core.default_ps_max_latency_us=0 amdgpu.dcdebugmask=0x10 amdgpu.sg_display=0 amdgpu.runpm=0 vt.handoff=7`

## Paramètres noyau

- **pn\_1** (stable) : `ro quiet splash tsc=nowatchdog processor.max_cstate=1 idle=poll amd_pstate=disable pcie_aspm=off pcie_port_pm=off nvme_core.default_ps_max_latency_us=0 amdgpu.dcdebugmask=0x10 amdgpu.sg_display=0 amdgpu.runpm=0 vt.handoff=7`
- **pn\_2** = pn\_1 sans `idle=poll`
- **pn\_3** = pn\_2 + `amdgpu.ppfeaturemask=0xffff7fff`
- **pn\_4** = pn\_3 + `idle=poll` (contrôle, en cours)

## Données

- **pn\_1** : \~99 h de sessions propres (noyaux 138 et 149), 0 freeze. Le NTFS n'est pas monté automatiquement.
- **pn\_2** : 4 freezes en \~118 min d'exposition, MTBF ≈ 30 min.
- **pn\_3** : 2 freezes en \~137 min (91 + 28 + 18 min), MTBF ≈ 70 min. La 3e session (18 min) s'est terminée volontairement avec un terminal qui refusait de s'ouvrir.
- **pn\_4** : démarré le 05/12 à 10:20, en cours, aucun symptôme au moment du résumé.
- Les durées de session avec freeze sont des bornes basses, car le dernier log connu précède le freeze.
- pn\_2 vs pn\_3 : différence non significative (p ≈ 0,28, test conditionnel). IC 95 % du MTBF de pn\_3 : \~20 min à > 9 h.
- Utilisation constante : Codium, Chrome, terminaux, pas de jeux. La colonne « utilisation » du tableau a été remplie après coup : ce n'est pas une mesure.


## Journal du boot pn\_3 de 01:48 (seul exploitable)

Rien de pertinent : pas de NVMe, de hung task ni d'erreur noyau amdgpu au niveau warning. Le timeout `user@128.service` (GDM/pulseaudio) est bénin, et avait été jugé anormal à tort. Reste `flip queue failed` à 02:06:42, à l'arrêt, probablement une conséquence de la fermeture de session. Le symptôme terminal reste inexpliqué, unique, et non interprétable statistiquement.

## Vérifications faites sur ppfeaturemask

- `/sys/module/amdgpu/parameters/ppfeaturemask` affiche `0xffff7fff` : le module a reçu la valeur, ce qui ne prouve pas l'état réel de gfxoff.
- Les fichiers `amdgpu_gfxoff*` existent dans `/sys/kernel/debug/dri/0000:06:00.0/`.
- `cat amdgpu_gfxoff_status` s'est bloqué sans rien renvoyer, et Ctrl+C l'a interrompu. `dmesg` ne montre rien sur amdgpu ou le SMU. Interface probablement défaillante sur Cezanne (hypothèse) : aucune conclusion possible sur gfxoff.
- L'affirmation selon laquelle `0xffff7fff` modifie aussi les bits 14 et 19 par rapport au masque par défaut (`0xfff7bfff`) reste non vérifiée (donnée de mémoire). Le test pn\_3 n'était donc peut-être pas « gfxoff seul ».
- Masque minimal : le défaut avec le seul bit 15 effacé, soit `0xfff73fff`, à confirmer avec la valeur par défaut du noyau.

## Conclusions

- Établi : `idle=poll` est ce qui empêche les freezes (0 en ~99 h vs ~2/h sans). Les autres paramètres actifs ne protègent pas à eux seuls.
- Établi : le freeze survient avec C-states limités à C1/HLT (cpuidle = acpi_idle, pas de dossier cpuidle/ ; interprétation non vérifiée dans le code noyau). Piste « C-states profonds » fortement affaiblie.
- Hypothèse non démontrée : problème lié à l'inactivité en HLT (horloge coupée) et son interaction avec SMU/fabric/iGPU. Un défaut sur les transitions de charge reste compatible. Piste alimentation affaiblie (idle=poll augmente la conso sans freeze).
- Désactiver gfxoff seul (via ppfeaturemask) ne supprime pas les freezes, mais son application effective n'est pas vérifiée.
- Non écartées : gfxoff / power gating / PSR de l'iGPU (aucun paramètre actif ne désactive gfxoff), Kingston NV1 (peu probable seule), s2idle, NTFS (peu probable).
- Erreur de méthode corrigée : retirer des paramètres un par un n'est informatif que depuis la config stable (avec idle=poll). Sans idle=poll, la seule démarche informative est d'ajouter des correctifs.

## Prochaines étapes

1. **Test Windows de plusieurs heures**, sous charge comparable (navigateur, éditeur, terminaux, périodes d'inactivité réelles). C'est le discriminant matériel/logiciel. Windows utilise les C-states profonds par défaut, donc un test propre y est déjà informatif. Repères : 3 h sans freeze ont une probabilité d'environ 0,25 % si le MTBF était de 30 min, et d'environ 8 % s'il était de 70 min. Moins de 2 h ne conclut pas. Noter l'heure de tout freeze ou comportement anormal, et l'activité à ce moment.
2. Si Windows est stable, orienter vers le logiciel Linux (amdgpu, gestion d'énergie). Si Windows freeze, orienter vers le matériel (alimentation, carte mère).
3. BIOS : désactiver « Global C-State Control » si l'option est exposée.
4. Retour sous Linux : identifier le jeu minimal de paramètres en retirant un paramètre à la fois depuis pn\_1 uniquement (avec `idle=poll`) : d'abord `nvme_core.default_ps_max_latency_us=0`, puis les paramètres amdgpu, puis PCIe. NTFS en dernier, après désactivation du démarrage rapide Windows.

## Données manquantes
- Activité de la machine au moment des freezes.
- Point commun éventuel avec les freezes « possiblement différents » mentionnés dans l'historique.
- Test Windows déjà fait ou non.

## Note pratique
`idle=poll` maintient les cœurs à 100 % : consommation, température et usure du ventirad. À considérer comme contournement temporaire.
