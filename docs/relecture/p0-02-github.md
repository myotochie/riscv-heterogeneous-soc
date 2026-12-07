# Relecture — p0-02-github

## En une phrase

Ce lot n'ajoute rien au processeur : il protège `main` sur GitHub (PR et CI
verte obligatoires, aucun push direct, même pour l'administrateur), ferme la PR #1,
supprime le stash obsolète et retire de la CI une branche qui n'existe plus.

## Ordre de lecture conseillé

1. `docs/verification/preuves/2026-12-02-hygiene-github.md` : état avant,
   commandes, sorties, état après. C'est le cœur du lot.
2. `.github/workflows/rtl-ci.yml` ligne 5 : déclencheur `push` réduit à `main`.
3. `docs/FEUILLE_DE_ROUTE.md`, phase 0 : les 3 cases cochées et leur lien de
   preuve.
4. `docs/JOURNAL_MODIFICATIONS.md` : entrée p0-02 et clôture de p0-01.

## Ce qui a changé dans le pipeline

Rien. Aucun fichier de `rtl/`, `verification/` ou `scripts/` n'est modifié.

Ce qui change dans le flux de travail :

```text
avant : branche ──push──> main            (accepté sans CI)
après : branche ──PR──> CI verte ──fusion──> main
        push direct sur main ──> refusé par GitHub, même pour l'admin
```

## Points délicats

- **Exiger une CI verte n'est pas exiger une PR.** Ce sont deux règles
  séparées. `required_status_checks` porte sur le commit : s'il est déjà vert
  sur une autre branche, GitHub accepte qu'il soit poussé directement.
  `required_pull_request_reviews` impose le passage par une PR, même avec zéro
  approbation. La première version du lot n'avait que la première règle ; la
  seconde a été ajoutée le 2026-12-07, après relecture.
- **Nom de la vérification exigée.** GitHub compare la chaîne exacte
  `Full RTL regression - Verilator 5.040`, qui est le `name:` du job dans
  `rtl-ci.yml`. Il a été relevé sur un vrai run avant d'activer la règle. Si
  ce nom change un jour (par exemple en passant à Verilator 5.0xx), il faudra
  mettre à jour la protection **dans le même lot**, sinon plus aucune PR ne
  pourra être fusionnée.
- **Suppression du stash.** Un `git stash drop` est difficile à annuler. Le
  patch a été sauvegardé hors du dépôt avant, et vérifié : il ne contient que
  le port `mtvec`, déjà présent dans `main`.
- **PR #1.** Son unique commit (`0433eef`) reste lisible sur la page de la PR
  fermée.

## Choix faits dans ce lot

Choix de configuration GitHub, validés par Donald à l'étape A (pas d'ADR : ce
ne sont pas des choix de conception du processeur) :

- `enforce_admins: true` ;
- `strict: false` ;
- PR obligatoire, avec zéro approbation exigée (corrigé le 2026-12-07).

## Tests

- Vérifié le 2026-12-07 : la protection lue après correction exige une PR.
  Le refus effectif d'un push direct n'a pas été testé.
- Vérifié le 2026-12-02 : lecture de la protection après coup
  (`gh api …/protection`), PR #1 `CLOSED`, aucun stash, seules `main` et
  `origin/main` restent.
- Diff vide sur `rtl/`, `verification/` et `scripts/` : à revérifier sur la PR.
- CI de cette PR : à constater. Elle valide aussi la modification de
  `rtl-ci.yml`, puisque le déclencheur `pull_request` n'a pas changé.
- Régression complète : non relancée (lot sans code, même dérogation qu'en
  p0-01).

## Questions de compréhension

1. Que se passerait-il si on renommait le job CI sans toucher à la protection
   de `main` ?
2. Quelle différence concrète ferait `strict: true` lors de deux fusions faites
   l'une après l'autre ?
3. Avec `enforce_admins: true`, comment corrigerais-tu une erreur urgente sur
   `main` ?
4. Pourquoi la suppression de `feat/rv64-program-loader` dans `rtl-ci.yml` ne
   change-t-elle rien pour les PR ?

## Hors périmètre

- `gh` 2.4.0 (Ubuntu 22.04) est ancien. Une version récente apporterait
  `gh pr close --comment` et de meilleures sorties JSON. Ce serait un
  changement d'outil, à décider plus tard.
- Les PR n'ont pas de modèle de description (`.github/pull_request_template.md`)
  qui reprendrait le cycle de travail des lots ; à envisager.
