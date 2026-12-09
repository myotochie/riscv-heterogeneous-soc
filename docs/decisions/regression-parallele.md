# Exécution parallèle de la régression : `xargs -P` dans le lanceur Bash

- Date : 2026-12-09
- Lot : `p0-05-regression-parallele`
- Statut : accepté (par Donald, 2026-12-07, à l'étape A)

## Problème

La régression complète lance 36 suites l'une après l'autre. Sur la CI, elle
prend 13 min 37 s, en plus des 9 min de compilation de Verilator ; sur le PC de
Donald, 46 min. Le nombre de suites va croître à chaque lot de la phase 1.

## Contraintes

- Un verdict faux est pire qu'une régression lente : aucun échec ne doit être
  masqué.
- Le PC de travail : 4 cœurs, 3,8 Go de RAM dans WSL. Chaque suite compile du
  C++ produit par Verilator.
- Pas de nouvelle dépendance sans nécessité ; le lanceur doit rester lisible.
- Le lanceur donnait déjà un dossier de build propre à chaque suite.

## Options envisagées

| Option | Avantages | Inconvénients | Coût estimé |
|---|---|---|---|
| **A. `xargs -P` dans le lanceur Bash** | Changement court ; GNU findutils déjà présent partout | Particularités de `xargs` à connaître (code 255) | ~50 lignes modifiées |
| B. Lanceur réécrit en Python | Plus souple (délais, statistiques) | Réécriture complète à relire | ~150 lignes |
| C. GNU Make ou GNU Parallel | Robustes et éprouvés | Formalisme de Make, ou nouvelle dépendance | Moyen |

## Décision

Option A. `xargs -P "$JOBS"` lance les suites ; chacune écrit son verdict dans
son propre fichier, dans un dossier créé pour cette exécution ; le résumé est
reconstruit ensuite dans l'ordre fixe des suites, et **seul un PASS explicite
compte**. `JOBS` vaut 1 par défaut, ce qui garde le comportement séquentiel.
La CI reste en séquentiel dans ce lot.

## Conséquences

- Mesuré sur le PC de Donald, même commit : 46 min 15 s en séquentiel,
  21 min 40 s avec `JOBS=4` (×2,1). Il restait au moins 1,8 Go de mémoire
  libre, sans swap ([preuve](../verification/preuves/2026-12-09-regression-parallele.md)).
- Une nouvelle suite ne doit écrire que dans `BUILD_ROOT`, `BUILD_DIR` ou
  `BASE_BUILD_DIR`, jamais dans un chemin fixe partagé.
- L'extrait du journal d'une suite en échec s'affiche à la fin, et non plus
  au moment de l'échec.
- À reprendre dans un lot CI séparé : `JOBS=4` sur la CI et cache de
  Verilator (9 min par exécution aujourd'hui).
- À réévaluer si un lanceur doit gérer des délais par suite, des relances ou
  des statistiques : l'option B redeviendrait intéressante.

## Références

- GNU findutils, manuel de `xargs`, options `-P`, `-0` et `-n`, et codes de
  retour (dont 255, 124 et 125).
- `scripts/test_regression_launcher.sh` : comportements vérifiés.

## Pour la soutenance

- *Comment savez-vous que le parallélisme ne cache pas d'échec ?* Éléments :
  verdict par fichier, PASS explicite obligatoire, test qui tue un lanceur de
  suite et vérifie l'échec, quatre exécutions complètes au résumé identique.
- *Pourquoi seulement ×2,1 avec 4 suites à la fois ?* Éléments : 4 cœurs pour
  compiler, et la suite la plus longue (`run_unit_tests.sh`) borne la durée.
- *Pourquoi ne pas avoir accéléré la CI en même temps ?* Éléments : un sujet par
  lot ; le cache de Verilator gagnerait plus que le parallélisme.
