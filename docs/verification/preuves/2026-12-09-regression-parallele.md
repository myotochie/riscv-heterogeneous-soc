# Preuve — régression parallèle (lot p0-05-regression-parallele)

- Commit testé : `e3ae737` (empreinte des sources du manifeste
  `3f01e504e299d87e…`, identique pour les 4 exécutions)
- Dates : du 2026-12-07 22:20 au 2026-12-09 22:15 (heure de Paris)
- Machine : PC de Donald, WSL2, 4 cœurs, 3,8 Go de RAM
- Outils : Verilator 5.040, g++ 11.4.0, GCC RISC-V 10.2.0, Binutils 2.35.1,
  GNU findutils 4.8.0, Bash 5.1.16
- Graines aléatoires : sans objet

## Commandes

```bash
export VERILATOR=/opt/verilator-modern/bin/verilator
bash scripts/test_regression_launcher.sh
JOBS=4 bash scripts/run_clean_regression.sh   # trois fois
JOBS=1 bash scripts/run_clean_regression.sh   # une fois
```

Pendant chaque exécution, la mémoire disponible et le swap utilisé ont été
relevés toutes les 2 s dans `/proc/meminfo`.

## Test du lanceur

17 contrôles avec de fausses suites, sans compiler de RTL :

| Lanceur | Résultat |
|---|---|
| ancien (`8b50bad`) | 12 PASS, 5 FAIL : verdict perdu non signalé, aucun chevauchement des suites, trois `JOBS` invalides acceptés |
| nouveau (`e3ae737`) | 17 PASS |

## Régressions complètes

| Exécution | `JOBS` | Code | Verdicts | Durée | Mémoire libre min. | Swap | Relevés (attendus) |
|---|---|---|---|---|---|---|---|
| jobs1 | 1 | 0 | 36 PASS | **46 min 15 s** | 2 601 Mo | 0 | 1 381 (~1 387) |
| jobs4_a | 4 | 0 | 36 PASS | **21 min 40 s** | 1 850 Mo | 0 | 636 (~650) |
| jobs4_b | 4 | 0 | 36 PASS | non retenue | 1 847 Mo | 0 | 655 (~814) |
| jobs4_c | 4 | 0 | 36 PASS | non retenue | 1 815 Mo | 0 | 763 (~83 403) |

Un relevé manquant signale que la machine était en pause ou en veille. jobs4_b
et jobs4_c ont été interrompues ainsi : leurs verdicts comptent, pas leurs
durées. Gain mesuré entre jobs1 et jobs4_a : **×2,1**, soit 24 min 35 s.

Les quatre `summary.tsv` ont la même empreinte SHA-256, `d82a4aa8…`, qui est
aussi celle de la régression séquentielle du 2026-12-01
([preuve](2026-12-01-regression-2fe7d10.md)) : mêmes 36 suites, même ordre,
même format.

## Journaux archivés

Hors du dépôt : `~/projects/riscv-heterogeneous-soc-preuves/2026-12-07_regression_parallele/`
(sorties console, journaux de suite, manifestes, résumés, relevés mémoire,
162 fichiers listés dans `SHA256SUMS`).

## Ce que cette preuve ne montre pas

- La CI tourne toujours en séquentiel : rien n'est mesuré sur GitHub.
- Quatre exécutions ne prouvent pas l'absence de tout conflit entre suites ;
  elles n'en ont révélé aucun.
