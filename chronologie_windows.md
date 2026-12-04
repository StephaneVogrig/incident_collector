# Chronologie des incidents et test sous Windows

Mise à jour : 2026-12-01.

- 2026-04-09 : minidump `040926-10609-01.dmp` (supprimé depuis).
- 2026-06-07 : minidump `060726-11093-01.dmp`.
- 2026-06-20 : BSOD `0x3B` (`SYSTEM_SERVICE_EXCEPTION`), minidump `062026-12812-01.dmp`.
- 2026-07-12 : BSOD `0x9F` (`DRIVER_POWER_STATE_FAILURE`), pas de minidump.
- 2026-08-01 : BSOD `0xBE` (`ATTEMPTED_WRITE_TO_READONLY_MEMORY`), minidump `080126-13812-01.dmp`.
- 2026-08-21, 2026-08-25, 2026-09-10, 2026-09-24 : coupures brutes (`Kernel-Power 41`, `BugcheckCode = 0`).
- 2026-10-18 : plantage sur secteur, plus de 7 h après un réveil de veille.
- 2026-10-19 12:00:25 : BSOD `0x20001` (`HYPERVISOR_ERROR`), minidump `101926-29828-01.dmp`.
- 2026-10-19 15:05 : coupure brute sur batterie à ~7 % (événement 41, `CsEntryScenarioInstanceId = 3`).
- 2026-10-19 (heures non consignées) : deux autres coupures brutes sur batterie, quelques minutes après sortie de veille moderne.
- 2026-10-21 11:52 : redémarrage inopiné sur batterie (56 %), machine au repos (événement 41, `CsEntryScenarioInstanceId = 4`).
  - HWiNFO : 41–46 °C, aucun throttling, 0 erreur PCIe ou disque.
- 2026-10-21 ≈ 13:52 : freeze complet puis écran noir, arrêt forcé.
  - Sur secteur, ~2 h après le boot de 11:53, sans veille, navigation web, CPU 3–9 %.
  - Événement 41 à 13:53:41 (`BugcheckCode = 0`, `CsEntryScenarioInstanceId = 0`).
  - HWiNFO (`hwinfo_3.csv`) et Observateur d'événements (13:30–14:15) : aucun signe avant-coureur, thermique et alimentation normaux, 0 erreur PCIe, `Recovery Count` du dGPU stable à 10, aucun `WHEA-Logger`, aucun TDR / `Display`.
  - Seul élément notable : cœurs presque tous en C6 juste avant le gel.
  - L'horodatage de l'événement `EventLog 6008` (13:39:49) n'est pas l'heure du gel.
  - HWiNFO relancé dans un nouveau fichier.
- 2026-10-21 16:02:19 : freeze complet sur secteur, 2 h 09 après le démarrage de 13:53, sans veille ni changement de source.
  - BSOD `0x20001` (`HYPERVISOR_ERROR`, 0x32, 0x1, 0, 0), redémarrage automatique à 16:04:52, minidump `102126-20765-01.dmp`.
  - Journal Système (30 min), WHEA-Logger et Display : rien.
  - HWiNFO (`hwinfo_4.csv`) : CPU 2–4 %, 53–58 °C, 0 erreur PCIe, `Recovery Count` du dGPU à 16.
  - Dernier échantillon : pic de boost (cœurs 6/7 à 4,44 GHz, ~1,3 V) après repos profond en C6.
  - Antérieur au test `IDLEDISABLE` de 19:15.
- 2026-11-06 04:13 et 2026-11-13 20:02 : événements postérieurs au test `IDLEDISABLE`, probablement sur secteur d'après le rapport batterie (granularité hebdomadaire).

Lecture d'ensemble : 12 événements sur 14 sont des coupures sans bugcheck, mais des BSOD de codes variés existent avant et pendant la période (0x3B, 0x9F, 0xBE, 0x20001).
Le lien avec la veille concerne une partie des événements seulement.
Gels Windows en août-septembre 2026, période de non-usage de Linux : la machine n'était pas saine à ce moment.
