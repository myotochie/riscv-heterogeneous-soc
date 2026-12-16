# Preuve — p0-06 : suppression des branches de lot fusionnées

- Date : 2026-12-16
- Lot : p0-06-cloture
- Commit de départ : `main` à `ab2560d` ; branche du lot à `1e14575`
- Outils : git 2.34.1, gh 2.4.0 (Ubuntu), WSL2

## État avant (relevé par Claude Code)

```text
$ git branch -r --merged origin/main
  origin/lot/p0-02-github
  origin/lot/p0-03-doc-etat
  origin/lot/p0-04-vivado
  origin/lot/p0-05-regression-parallele
  origin/main
$ git rev-list --count origin/main..lot/<branche>    # pour les quatre
0
$ gh pr list --state all
8  p0-05 ...  lot/p0-05-regression-parallele  MERGED
7  p0-04 ...  lot/p0-04-vivado                MERGED
6  p0-03 ...  lot/p0-03-doc-etat              MERGED
5  p0-02 ...  lot/p0-02-github                MERGED
```

Hash des branches supprimées, tous dans l'historique de `main` :
p0-02 `5b8dff8`, p0-03 `9b7a979`, p0-04 `6f3037c`, p0-05 `871f627`.

## Commandes lancées (par Donald)

```bash
git branch -d lot/p0-02-github lot/p0-03-doc-etat lot/p0-04-vivado lot/p0-05-regression-parallele
git push origin --delete lot/p0-02-github lot/p0-03-doc-etat lot/p0-04-vivado lot/p0-05-regression-parallele
git push -u origin lot/p0-06-cloture
git fetch --prune && git branch -a && git stash list && gh pr list --state open
```

## Sortie observée (Donald)

```text
Branch 'lot/p0-06-cloture' set up to track remote branch 'lot/p0-06-cloture' from 'origin'.
* lot/p0-06-cloture
  main
  remotes/origin/lot/p0-06-cloture
  remotes/origin/main

There are no open pull requests in myotochie/riscv-heterogeneous-soc
```

## Contrôle indépendant (Claude Code, API GitHub)

```text
$ gh api repos/myotochie/riscv-heterogeneous-soc/branches --jq '.[].name'
lot/p0-06-cloture
main
$ git stash list
(vide)
```

## Résumé

Plus aucune branche fusionnée en suspens, ni stash. Seule reste la branche de
ce lot, à supprimer après fusion de sa PR.
