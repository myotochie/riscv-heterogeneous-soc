# Relecture — p0-01-docs-branche

## En une phrase

Ce lot n'ajoute rien au processeur : il fait passer par une branche et une PR
toute la documentation écrite le 2 décembre (journal, feuille de route,
décision VC707), et remet `main` en conformité avec la règle « pas de push sur
`main` ».

## Ordre de lecture conseillé

1. `git log --oneline origin/main..lot/p0-01-docs-branche` : les 6 commits du
   lot. Les 3 premiers (`cfb52f8`, `821ac57`, `23bc041`) datent d'avant
   `CLAUDE.md` et gardent leur message ; les 3 suivants suivent le format
   `p0-01: …`.
2. `docs/FEUILLE_DE_ROUTE.md` : les 11 phases et leurs critères de sortie.
   C'est le document qui guidera tous les lots suivants ; vérifier que l'ordre
   des phases te convient.
3. `docs/decisions/fpga-cible-vc707.md` : premier ADR au format §4. Regarder
   surtout « Options envisagées » et « Pour la soutenance ».
4. `docs/JOURNAL_MODIFICATIONS.md` : les entrées du 2 décembre (celle du
   1er décembre est déjà dans `main` depuis la PR #3).
5. `.gitignore`, dernières lignes : règle `*:Zone.Identifier`.

Fichiers du lot : 5 (`.gitignore`, feuille de route, journal, ADR, ce guide),
+555 / −2 lignes.

## Ce qui a changé dans le pipeline

Rien. Aucun fichier de `rtl/`, `verification/` ou `scripts/` n'est modifié.

## Points délicats

- **Déplacement de `main`.** `git branch -f main origin/main` n'a été lancé
  qu'après vérification que la branche contenait bien les 3 commits. Aucun
  commit n'a été perdu : ils sont tous sur `lot/p0-01-docs-branche`.
- **Chiffres FPGA.** Dans l'ADR, les budgets LUT, BRAM et DSP du XC7VX485T et
  du Zynq-7020 sont cités de mémoire depuis la fiche AMD DS180 : ce sont des
  estimations. Les chiffres de la Nexys Video viennent de son manuel. Les
  caractéristiques de la VC707 (DDR3, SD, UART…) viennent du manuel UG885.
- **`CLAUDE.md`** est exclu par `.git/info/exclude`, qui n'est pas versionné :
  sur un autre clone, il faudra refaire cette exclusion.

## Choix faits dans ce lot

- [ADR VC707](../decisions/fpga-cible-vc707.md), mis au format, déjà accepté.
- Messages des 3 anciens commits conservés (décision de Donald).
- Vérification par diff vide plus CI, sans régression complète (dérogation
  accordée par Donald pour un lot sans code).

## Tests

- Vérifié dans cette session : `git diff --stat origin/main..lot/p0-01-docs-branche -- rtl verification scripts`
  ne renvoie rien.
- CI de la PR : à constater sur GitHub (non vérifiée au moment d'écrire ce guide).
- Régression complète : non relancée pour ce lot. Dernière en date : 36/36
  PASS à `2fe7d10`, [preuve](../verification/preuves/2026-12-01-regression-2fe7d10.md).

## Questions de compréhension

1. Pourquoi `git branch -f` plutôt que `git reset --hard` pour remettre `main`
   sur `origin/main`, et qu'est-ce qui aurait pu être perdu avec la seconde ?
2. Après la fusion de cette PR, comment vérifier qu'aucun des 3 commits
   déplacés n'a disparu de l'historique de `main` ?
3. Pourquoi `.git/info/exclude` plutôt que `.gitignore` pour `CLAUDE.md` ?
4. D'après l'ADR, quelle mesure décidera s'il faut renoncer à 4 cœurs, et à
   quelle phase sera-t-elle faite ?

## Hors périmètre

- La section « Limitations » de `PROJECT_PROGRESS.md`, la spécification v0.1
  et le README sont périmés (lot `p0-03`).
- PR #1 et `stash@{0}` sont obsolètes, vérifié le 2026-12-02 : leur contenu
  est déjà dans `main` (lot `p0-02`).
