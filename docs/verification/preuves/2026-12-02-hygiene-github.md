# Preuve — hygiène GitHub (lot p0-02-github)

- Date : 2026-12-02, entre 21:35 et 21:37 (heure de Paris)
- Commit de `main` au moment des actions : `f845463` (fusion de la PR #4)
- Outils : `gh` 2.4.0 (paquet Ubuntu), Git local
- Actions lancées par Claude Code, avec l'accord explicite de Donald
  (« validé, lance les commandes toi-même »).

Aucun test RTL n'est concerné : ce lot ne modifie que l'état de GitHub, le
déclencheur `push` de la CI et la documentation.

## État avant

```text
$ gh api repos/myotochie/riscv-heterogeneous-soc/branches/main/protection
{"message":"Branch not protected", ... "status":"404"}
$ gh pr list --state open
1	Feat/rv64 memory validation	feat/rv64-memory-validation	OPEN
$ git stash list
stash@{0}: On rv64-machine-csr: wip: rv64 machine csr before CI fix
$ git rev-parse stash@{0}
ab000b690e4a2d9b432b7d2d79aaaf933b4b9b1f
$ git branch -a
  feat/rv64-memory-validation
* main
  remotes/origin/feat/rv64-memory-validation
  remotes/origin/lot/p0-01-docs-branche
  remotes/origin/main
```

Nom exact de la vérification CI, relevé sur le commit `f845463` :

```text
$ gh api repos/myotochie/riscv-heterogeneous-soc/commits/f845463/check-runs --jq '.check_runs[].name'
Full RTL regression - Verilator 5.040
```

## Commandes lancées

```bash
# 1. Protection de main
gh api -X PUT repos/myotochie/riscv-heterogeneous-soc/branches/main/protection --input - <<'EOF'
{
  "required_status_checks": { "strict": false, "contexts": ["Full RTL regression - Verilator 5.040"] },
  "enforce_admins": true,
  "required_pull_request_reviews": null,
  "restrictions": null,
  "allow_force_pushes": false,
  "allow_deletions": false
}
EOF

# 2. PR #1 (gh 2.4.0 n'accepte pas « gh pr close --comment » : commentaire séparé)
gh pr comment 1 --body "Obsolète : le correctif ... est déjà dans main ..."
gh pr close 1 --delete-branch
git branch -D feat/rv64-memory-validation

# 3. Stash : sauvegardé hors du dépôt avant suppression
git stash show -p stash@{0} > ~/projects/riscv-heterogeneous-soc-preuves/stash0-machine-csr.patch
git stash drop stash@{0}

# 4. Branche du lot p0-01, déjà fusionnée
git push origin --delete lot/p0-01-docs-branche
```

## Sorties observées

```text
== 1 protection
{"checks":["Full RTL regression - Verilator 5.040"],"deletions":false,"enforce_admins":true,"force_push":false,"strict":false}
== 2 PR #1
https://github.com/myotochie/riscv-heterogeneous-soc/pull/1#issuecomment-7358006017
✓ Closed pull request #1 (Feat/rv64 memory validation)
✓ Deleted branch feat/rv64-memory-validation
Deleted branch feat/rv64-memory-validation (was 0433eef).
== 3 stash
0b6b89c3edd3d26eedb93733ff6d10b3f83891c8ed4d16a054469e54093e9efb  .../stash0-machine-csr.patch
Dropped stash@{0} (ab000b690e4a2d9b432b7d2d79aaaf933b4b9b1f)
== 4 branche p0-01
 - [deleted]         lot/p0-01-docs-branche
```

Le patch du stash ne contient qu'une ligne ajoutée, `input logic [63:0] mtvec,`
dans `rtl/core/exception/exception_controller.sv`, port que `main` possède
déjà (ligne 5). Commit de la PR #1 fermée, pour mémoire : `0433eef`.

## État après

```text
$ gh api .../branches/main/protection --jq '{...}'
{"checks":["Full RTL regression - Verilator 5.040"],"deletions":false,"enforce_admins":true,"force_push":false,"reviews":false,"strict":false}
$ gh pr view 1 --json state,closedAt
{"closedAt":"2026-12-02T20:36:12Z","state":"CLOSED"}
$ gh pr list --state open
(vide)
$ git stash list
(vide)
$ git branch -a
* main
  remotes/origin/main
```

## Correction du 2026-12-07 : PR obligatoire

La relecture du lot a montré que la protection du 2026-12-02 exigeait une CI
verte, mais **pas une PR** (`required_pull_request_reviews: null`). D'après la
documentation de GitHub, un commit dont la CI est déjà verte sur une autre
branche pouvait donc être poussé directement sur `main`. Ce cas n'a pas été
testé, car un push accepté aurait modifié `main`.

Correction lancée par Claude Code à 20:41 (heure de Paris), avec l'accord
explicite de Donald. Seul `required_pull_request_reviews` change :

```bash
gh api -X PUT repos/myotochie/riscv-heterogeneous-soc/branches/main/protection --input - <<'EOF'
{
  "required_status_checks": { "strict": false, "contexts": ["Full RTL regression - Verilator 5.040"] },
  "enforce_admins": true,
  "required_pull_request_reviews": { "required_approving_review_count": 0 },
  "restrictions": null,
  "allow_force_pushes": false,
  "allow_deletions": false
}
EOF
```

Lecture de la protection avant et après (`gh api .../protection --jq '{...}'`) :

```text
AVANT
{"approvals":null,"checks":["Full RTL regression - Verilator 5.040"],"deletions":false,"enforce_admins":true,"force_push":false,"pr_required":false,"strict":false}
APRES
{"approvals":0,"checks":["Full RTL regression - Verilator 5.040"],"deletions":false,"enforce_admins":true,"force_push":false,"pr_required":true,"strict":false}
```

Vérifié : la configuration lue après coup. Non testé : le refus effectif d'un
push direct.

Référence : GitHub Docs, « About protected branches » (règles sur les PR et
sur les vérifications d'état obligatoires).

## Blocage constaté sur la PR #5 (2026-12-07)

Commit de tête `5b8dff8`, heures de Paris, lecture par `gh api` (champ
`mergeable_state` de la PR et `check-runs` du commit) :

| Heure | CI de `5b8dff8` | `mergeable` | `mergeable_state` |
|---|---|---|---|
| 20:45 | absente (panne de GitHub Actions) | `true` | `blocked` |
| 20:51 | `in_progress` | `true` | `blocked` |
| 21:11 | `success` (run `47904182912`) | `true` | `clean` |

La CI verte du commit précédent (`a373599`) n'a donc pas suffi : GitHub exige
celle du commit de tête. La PR a été fusionnée après la CI verte, commit de
fusion `fe3b0dc`.

Le refus d'un push direct sur `main` reste non testé.

## Comment refaire la vérification

```bash
gh api repos/myotochie/riscv-heterogeneous-soc/branches/main/protection
gh pr list --state all
git stash list
git ls-remote --heads origin
```
