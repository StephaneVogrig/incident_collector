# Spécification : Normalisation des données de boots Linux

Version 2.0

## 1. Contexte

### Source

Le journal provient d'un script maison exploitant les fichiers `wtmp` et `wtmp.1` présents sur la machine.

Le script :

- lit uniquement `wtmp.1` puis `wtmp`, concaténés dans cet ordre
- ne fait aucun tri : conserve l'ordre dans les fichiers d'origine
- n'utilise que les enregistrements `reboot` et `shutdown`
- produit une ligne par session : début | noyau | fin | durée
- session normale : `reboot` suivi d'un `shutdown`, durée = shutdown - boot
- reboot → reboot : fin `not recorded`, durée `<= écart` entre les deux reboot
- shutdown → shutdown : début `not recorded`, noyau `unknown`, durée `<= écart` entre les deux shutdown
- shutdown en tout début de log : début `before log`, noyau `unknown`, durée `unknown`
- `ongoing` si le dernier reboot du flux n'est suivi d'aucun shutdown ; durée = maintenant - boot
- convertit l'horodatage ISO 8601 en epoch en awk, puis l'affiche dans le fuseau choisi (`--tz`)

### Contenu

Le journal liste les sessions (intervalles boot–arrêt) d'un système Linux sur un ordinateur en dual-boot Windows / Linux, à raison d'une entrée par session.

Les horodatages sont en heure locale suivie de l'abréviation du fuseau (`CET` ou `CEST`), ce qui permet de les convertir sans ambiguïté en UTC.

Chaque entrée contient :

- le début :
  - l'horodatage du boot
  - `not recorded` lorsque le boot n'est pas enregistré (shutdown → shutdown)
  - `before log` pour un shutdown en tout début de log
- la version du noyau, ou `unknown` lorsque le boot est `not recorded` ou `before log`
- la fin :
  - l'horodatage de l'arrêt
  - `not recorded` lorsque l'arrêt n'est pas enregistré (reboot → reboot)
  - `ongoing` pour la session en cours
- une durée, calculée et non mesurée :
  - `arrêt − boot` lorsque début et fin sont connus
  - `<= écart` lorsque le début ou la fin est `not recorded` : l'écart est calculé entre les deux enregistrements de même type consécutifs dans l'ordre du fichier (deux reboot, ou deux shutdown). Il inclut alors l'éventuel temps hors session. Il peut être négatif lorsque les horodatages ne suivent pas l'ordre du fichier.
  - `unknown` lorsque le début est `before log`
  - pour `ongoing`, `instant d'extraction − boot` : elle dépend de l'instant d'extraction du journal.

### Extrait

```
...
2026-10-23 21:38:35 CEST  6.8.0-138-generic  not recorded                  <= 23m49s
2026-10-23 22:02:24 CEST  6.8.0-138-generic  not recorded               <= -1h12m34s
2026-10-23 20:49:50 CEST  6.8.0-138-generic  not recorded                <= 2h48m13s
2026-10-23 23:38:03 CEST  6.8.0-138-generic  not recorded                  <= 30m31s
2026-10-24 00:08:34 CEST  6.8.0-138-generic  not recorded                  <= 43m23s
2026-10-24 00:51:57 CEST  6.8.0-138-generic  2026-10-24 00:56:55 CEST          4m58s
2026-10-25 20:34:35 CET   6.8.0-138-generic  2026-10-25 19:41:06 CET         -53m29s
...
2026-12-02 16:49:44 CET   6.8.0-149-generic  ongoing                        6h36m26s
```

### Ordre et fiabilité des horodatages

Les entrées sont listées dans l'ordre d'enregistrement, qui n'est pas toujours celui des horodatages de boot.

Les différences de gestion de l'horloge matérielle (RTC) entre les deux systèmes ont pu provoquer des horodatages décalés de l'heure réelle.

L'ordinateur n'a pas toujours été connecté au réseau, la RTC n'a donc pas toujours été resynchronisée, que ce soit par Windows ou par Linux.

## 2. Objectif

À partir du journal, produire un jeu de données comprenant, pour chaque session :

- l'ensemble des couples (boot, arrêt) candidats en UTC, compatibles avec le journal et la cohérence chronologique entre sessions
- des bornes dérivées de cet ensemble : min et max du boot, de l'arrêt et de la durée
- des diagnostics signalant les sessions dont l'ensemble de candidats est vide, ou contient plusieurs couples

## 3. Hors périmètre

- Analyse statistique
- Agrégation par version de noyau
- Calcul de taux de panne ou de temps moyen entre pannes
- Comparaison de kernels
- Interprétation de stabilité

## 4. Mécanisme RTC

Windows peut laisser l'horloge matérielle (RTC) à l'heure locale, tandis que Linux la considère comme de l'UTC. La valeur brute lue par Linux est alors supérieure à l'instant UTC réel d'un écart égal au décalage local : `+1 h` (CET) ou `+2 h` (CEST) en France métropolitaine.

Ce décalage est celui en vigueur au moment où Windows a écrit la RTC, et non celui du moment où Linux la lit. Les deux diffèrent si un changement d'heure (DST) s'est produit entre l'écriture et la lecture.

Le boot, lu avant resynchronisation réseau (NTP), peut être décalé, tandis que l'arrêt, enregistré après resynchronisation, peut être exact. Cela peut expliquer les durées négatives inscrites dans le journal : un arrêt exact (ou le boot exact d'une session suivante) est comparé à un boot initialement surestimé.

Inversement, une durée plausible n'établit pas l'absence de décalage : si la RTC n'a pas été resynchronisée pendant la session, le boot et l'arrêt sont décalés du même écart, la durée est correcte, mais la session est mal positionnée sur l'axe temporel.

## 5. Hypothèses

Pour la session `ongoing`, l'arrêt désigne l'instant d'extraction, traité comme un horodatage d'arrêt : H1 et H2 s'y appliquent.

### H1. Décalage par horodatage.
Chaque horodatage brut vaut l'instant réel plus un décalage dans {0, +1 h, +2 h}, jamais négatif. Cela exclut un réglage manuel de l'horloge ou tout saut autre qu'une resynchro. Si violée : ensembles vides ou candidats faux.

### H2. Cohérence intra-session.
Pour une session, décalage_arrêt est dans {0, décalage_boot} : soit pas de resynchro (même décalage au boot et à l'arrêt), soit resynchro (arrêt exact). Cela exclut un boot exact avec un arrêt décalé, et deux décalages non nuls différents. si violée, le vrai couple est exclu, donc résultat faux (silencieux) ou ensemble vide (détecté).

### H3. Durée maximale hors réseau.
Aucune session sans connexion réseau ne dépasse 24 h. Non verifiable.

### H4. Resynchro conditionnée au réseau.
Toute session de plus de 24 h comporte une resynchro avant son arrêt. Donc une session dont l'arrêt porte le même décalage non nul que le boot dure au plus 24 h.

### H5. Ordre du fichier = ordre réel.
wtmp est en append-only, wtmp.1 est antérieur à wtmp, et aucun fichier n'a été réécrit, tronqué ou réordonné. Non vérifiable, et elle conditionne toutes les contraintes inter-sessions. Si violée : les diagnostics « vide » n'ont plus de sens.

### H6. Sessions successives sans chevauchement.
En temps réel, chaque session finit avant que la suivante commence (boot_i <= arrêt_i <= boot_{i+1}). Le temps d'extinction entre deux sessions n'est pas borné. Si violée : ensemble vide (détecté) ou résultat faux (silencieux).

### H7. Matériel constant.
Même carte mère et même pile RTC sur toute la période. Si violée : sauts de décalage non expliqués par H1.


## 6. Limites connues
- Le journal est pris tel quel ; les enregistrements absents de wtmp et wtmp.1 sont hors de portée.
- Pour les sessions dont le boot ou l'arrêt n'est pas enregistré, la durée est un majorant de la durée de session, qui inclut le temps hors session, et non une durée mesurée ni reconstituée.

## 7. Prétraitement

### 7.1 Lecture

Une ligne = une session. Les champs sont séparés par au moins deux espaces, car les horodatages contiennent des espaces simples. Une ligne qui ne se découpe pas en 4 champs est une erreur de parsing (rejet, pas de correction silencieuse).

### 7.2 Conversion

Notations :

- `r` : instant UTC brut, déduit du journal. Il peut être décalé de l'instant réel.
- `t` : instant réel UTC.
- `d` : décalage inconnu, avec `t = r − d`.

Calcul de `r` : heure locale − 3600 s (`CET`) ou − 7200 s (`CEST`). L'abréviation fait foi, ce qui lève l'ambiguïté de l'heure répétée au changement d'heure d'automne. Si l'abréviation est incompatible avec le calendrier Europe/Paris, un avertissement est émis (pas de rejet).

### 7.3 Types de session

| Type | Début | Fin | Événements enregistrés |
|---|---|---|---|
| NORMALE | horodatage | horodatage | B, A |
| REBOOT_REBOOT | horodatage | `not recorded` | B |
| SHUTDOWN_SHUTDOWN | `not recorded` | horodatage | A |
| AVANT_LOG | `before log` | horodatage | A |
| ONGOING | horodatage | `ongoing` | B, A (A = instant d'extraction) |

B = boot, A = arrêt.

### 7.4 Instant d'extraction

Pour ONGOING : `r_A = r_B + durée`. Paramètre optionnel `--extraction-utc` (instant réel connu) : s'il est fourni, `d_A = r_A − extraction_réelle` doit appartenir à l'ensemble des décalages autorisés `D`, sinon la session est signalée.

### 7.5 Contrôles de parsing

- NORMALE : `durée = r_A − r_B`.
- REBOOT_REBOOT : `écart = r_B(suivant) − r_B`.
- SHUTDOWN_SHUTDOWN : `écart = r_A − r_A(précédent)`.
- Tout écart avec la colonne `durée` est une erreur de parsing.
- Voisin requis par la substitution (§7.6) :
  - REBOOT_REBOOT : la session suivante existe et a un boot enregistré (NORMALE, REBOOT_REBOOT ou ONGOING).
  - SHUTDOWN_SHUTDOWN : la session précédente existe et a un arrêt enregistré (NORMALE, SHUTDOWN_SHUTDOWN ou AVANT_LOG).
  - Sinon : erreur de parsing.
- AVANT_LOG n'est admis qu'en première position.

Ces durées ne servent ensuite plus au calcul.

### 7.6 Substitution des événements absents

Quand le boot ou l'arrêt n'est pas enregistré, la valeur de la session voisine est utilisée à sa place.

| Type | Substitution | Champ `substitution` |
|---|---|---|
| REBOOT_REBOOT | arrêt := boot de la session suivante | `arret` |
| SHUTDOWN_SHUTDOWN | boot := arrêt de la session précédente | `boot` |
| AVANT_LOG | aucune ; boot `null`, durée `null` | `boot_absent` |
| autres | aucune | `aucune` |

Règles :

- La valeur substituée est celle du voisin **dans le même candidat**, avec le décalage du voisin : `d_A(i) := d_B(i+1)` pour REBOOT_REBOOT, `d_B(i) := d_A(i−1)` pour SHUTDOWN_SHUTDOWN. Le candidat d'une session dépend donc de celui de son voisin.
- Si `substitution ∈ {arret, boot}`, la durée n'est pas une durée de session mais un **majorant** de celle-ci. Elle inclut le temps hors session (machine éteinte, ou démarrée sous Windows).
- Le même champ signale que `arret_min/max` (resp. `boot_min/max`) sont des valeurs substituées : bornes, pas instants réels.
- Aucun minorant de durée n'est produit pour ces sessions (`duree_min = null`).
- Ces sessions sont exclues de toute exploitation qui suppose une durée de session.

## 8. Modèle de contraintes

Soit `D` l'ensemble des décalages autorisés, par défaut {0, 3600, 7200} s (paramétrable, par exemple restreint selon le DST). Soit `H_max` la durée maximale hors réseau, par défaut 24 h (paramétrable).

Pour chaque événement enregistré, `t = r − d` avec `d ∈ D` inconnu. Les événements non enregistrés n'ont pas de variable : ils sont remplacés par substitution (§7.6).

- **C1 (H1).** `d ∈ D` pour chaque événement enregistré.
- **C2 (H2).** Pour une session avec B et A enregistrés (NORMALE, ONGOING) : `d_A ∈ {0, d_B}`.
- **C3 (H4).** Pour une session avec B et A enregistrés, si `d_A = d_B ≠ 0` : `t_A − t_B ≤ H_max`. Aucune borne de durée si `d_A = 0`.
- **C4 (H6, intra).** Pour une session avec B et A enregistrés : `t_B ≤ t_A`.
- **C5 (H5 + H6, inter).** Pour deux événements enregistrés consécutifs dans l'ordre du fichier, `t` est non décroissant. La transitivité permet d'ignorer les événements non enregistrés.

C2, C3 et C4 ne s'appliquent pas côté substitué. Pour une session à substitution, `t_B ≤ t_A` résulte de C5, puisque la valeur substituée est celle d'un événement enregistré voisin. Aucune contrainte de durée n'est posée sur ces sessions : H4 ne s'y applique pas.

## 9. Calcul des candidats

### 9.1 Couples de décalages par session

Un candidat de la session `i` est un couple de décalages `(d_B, d_A) ∈ D²`. Les couples admis localement dépendent du type :

| Type | Contraintes locales |
|---|---|
| NORMALE, ONGOING | C1, C2, C3, C4 |
| REBOOT_REBOOT | C1 sur `d_B` ; `d_A` libre (imposé par le lien de §9.2) |
| SHUTDOWN_SHUTDOWN | C1 sur `d_A` ; `d_B` libre (imposé par le lien de §9.2) |
| AVANT_LOG | C1 sur `d_A` ; pas de `d_B` |

### 9.2 Chaîne

Une arête relie le couple `c_i` de la session `i` au couple `c_{i+1}` de la session `i+1` si :

- **Ordre (C5).** `t(dernier événement enregistré de i) ≤ t(premier événement enregistré de i+1)`.
- **Lien de substitution (§7.6).**
  - si `i` est REBOOT_REBOOT : `d_A(i) = d_B(i+1)` ;
  - si `i+1` est SHUTDOWN_SHUTDOWN : `d_B(i+1) = d_A(i)`.

### 9.3 Passes avant et arrière

Une passe avant et une passe arrière calculent l'accessibilité des couples. Un couple est un **candidat** s'il est accessible dans les deux sens. Le graphe est une chaîne, donc le résultat est exact en O(n·|D|⁴).

### 9.4 Valeurs par candidat

Pour un candidat `(d_B, d_A)` de la session `i` :

- `boot = r_B − d_B` (`null` pour AVANT_LOG). Pour SHUTDOWN_SHUTDOWN, `r_B := r_A(i−1)`.
- `arret = r_A − d_A`. Pour REBOOT_REBOOT, `r_A := r_B(i+1)`. Pour ONGOING, `r_A` est l'instant d'extraction brut (§7.4).
- `duree = arret − boot` (`null` pour AVANT_LOG).

### 9.5 Bornes de session

Min et max sur les candidats : `boot`, `arret`, `duree`, avec les restrictions suivantes :

- si `substitution ≠ aucune`, `duree_min = null` et `duree_max` est un majorant de la durée de session ;
- si `substitution = boot_absent`, `boot_min/max` et `duree_min/max` sont `null`.

Ce sont des enveloppes convexes d'un ensemble discret : elles peuvent contenir des valeurs impossibles et se lisent avec `n_candidats`.

## 10. Gestion des incohérences

### 10.1 Session intra-vide

Une session NORMALE ou ONGOING dont l'ensemble de couples locaux (§9.1) est vide est signalée `VIDE_INTRA`. Cause typique : durée négative de plus de 2 h, ou incompatibilité avec H2.

- Aucun candidat n'est publié et ses bornes sont `null`.
- Ses décalages sont libres dans `D` (seul C1 s'applique). Elle n'est soumise à aucun contrôle d'ordre avec ses voisines, et aucune rupture n'est comptée de ce fait.
- Une session voisine qui lui emprunte une valeur (§7.6) la prend avec un décalage libre dans `D`.

### 10.2 Rupture chronologique

Si la chaîne est infeasible (violation de H5, H6 ou H7), chaque condition d'ordre de §9.2 peut être coupée avec un coût de 1. Les liens de substitution ne sont jamais coupés. On retient les chemins de coût minimal (Viterbi) ; les candidats sont les couples situés sur au moins un chemin optimal.

- Une arête coupée dans au moins un chemin optimal est signalée `CONFLIT_CHRONO`.
- Elle est qualifiée `certain` si elle est coupée dans tous les chemins optimaux, `possible` sinon.
- Pour une session à substitution adjacente à une arête signalée `CONFLIT_CHRONO`, la propriété « majorant de la durée de session » n'est pas garantie (C5 violée, la valeur substituée peut précéder le boot).

Le minimum de ruptures est un critère de parcimonie, pas une preuve : plusieurs explications de même coût peuvent exister, d'où `possible`.

## 11. Sorties

Deux tables ; horodatages en ISO 8601 UTC, durées en secondes, `null` pour non borné ou non défini.

- **sessions** : `id`, `ordre_fichier`, `type`, champs bruts (`debut_brut`, `noyau`, `fin_brut`, `duree_brute`), `substitution` (`aucune`, `arret`, `boot`, `boot_absent`), `n_candidats`, `boot_min`, `boot_max`, `arret_min`, `arret_max`, `duree_min`, `duree_max`, `diagnostics`.
- **candidats** : `session_id`, `d_B`, `d_A`, `boot`, `arret`, `duree`.

Lecture de `substitution` :

- `arret` : `arret` est le boot de la session suivante ; `duree` est un majorant de la durée de session.
- `boot` : `boot` est l'arrêt de la session précédente ; `duree` est un majorant de la durée de session.
- `boot_absent` : pas de boot ni de durée.

## 12. Diagnostics

- `UNIQUE` : exactement un candidat.
- `MULTIPLE` : plusieurs candidats (décompte de couples de décalages). C'est le cas courant pour une session faiblement contrainte.
- `VIDE_INTRA` : voir 10.1.
- `CONFLIT_CHRONO` (`certain` ou `possible`) : voir 10.2.
- `SUBSTITUTION` : `substitution ≠ aucune`. Le champ précise la nature (`arret`, `boot`, `boot_absent`).
- `NON_BORNE` : au moins une borne `null` hors effet de `VIDE_INTRA` (cas de AVANT_LOG).
- `DEPEND_EXTRACTION` : session ONGOING.
- `PARSING` : écart au contrôle 7.5.

## 13. Validation

- **Déterminisme.** Même entrée et mêmes paramètres donnent la même sortie.
- **Cas test NORMALE.** Session `2026-10-25 20:34:35 CET` → `2026-10-25 19:41:06 CET` (durée −53m29s). En UTC brut : `r_B = 19:34:35`, `r_A = 18:41:06`.
  - `d_B = d_A = 0` est exclu (C4).
  - `d_A = d_B ≠ 0` est exclu (C4 : l'arrêt serait avant le boot).
  - Restent `d_A = 0` avec `d_B = 3600` (durée 6m31s) ou `d_B = 7200` (durée 1h06m31s), départagés ou non par C5. Le diagnostic attendu est `MULTIPLE` si les deux survivent.
- **Cas test REBOOT_REBOOT.** Les trois premières lignes de l'extrait (21:38:35 → 22:02:24 → 20:49:50 CEST), isolées de leur contexte et avec `D` par défaut :
  - `r_B` = 19:38:35, 20:02:24, 18:49:50.
  - Entre la 2ᵉ et la 3ᵉ, C5 impose `d_2 − d_3 ≥ 1h12m34s`, donc `d_2 = 7200` et `d_3 = 0`.
  - Entre la 1ʳᵉ et la 2ᵉ, C5 impose alors `d_1 = 7200`.
  - Résultat attendu : `duree_max` = 23m49s pour la 1ʳᵉ, 47m26s pour la 2ᵉ (et non −1h12m34s), `substitution = arret`, `duree_min = null`.
- **Cas test AVANT_LOG.** Une première ligne `before log | unknown | <arrêt> | unknown` donne `boot` et `duree` à `null`, `substitution = boot_absent`, et des candidats ne portant que sur `d_A`.
- **Propriété.** En l'absence de rupture (§10.2), retirer une session qui n'est pas voisine par substitution ne supprime aucun couple candidat des sessions restantes : on ne fait que retirer des contraintes.