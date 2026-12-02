# Journal des modifications

Ce journal trace, dans l'ordre chronologique, chaque intervention faite sur le
dépôt et son environnement : ce qui a changé, pourquoi, et où en trouver la
preuve. Il complète [PROJECT_PROGRESS](PROJECT_PROGRESS.md) (état des
fonctionnalités) et [GUIDE_RECONSTRUCTION](GUIDE_RECONSTRUCTION.md) (comment
tout reconstruire). L'entrée la plus récente est en haut.

Chaque entrée distingue :

- **Dépôt** : fichiers, commits, branches ou état GitHub modifiés ;
- **Environnement local** : changements hors du dépôt (outils, SSH, archives) ;
- **Preuves** : tests lancés, résultats et emplacement des journaux ;
- **Reste à faire** : ce qui est volontairement laissé en suspens.

---

## 2026-12-01 / 02 — Audit, validation et publication des 4 commits CF-05/CF-06

### Point de départ (audit `~/outils/audit_depot.sh`)

- Branche `feat/rv64-program-loader` à `2fe7d10`, worktree propre.
- 4 commits présents uniquement en local : `5d8f45e`, `9773823`, `a9224af`,
  `2fe7d10` (le 5e commit d'avance, `1723b25`, était déjà sur `origin/main`).
- `main` local en retard de 12 commits sur `origin/main`.
- Accès GitHub SSH en échec (`Permission denied (publickey)`).
- Aucune preuve de régression récente dans `/tmp`.
- Un stash : `stash@{0}` « wip: rv64 machine csr before CI fix ».

### Environnement local

- **SSH vers GitHub.** La clé `~/.ssh/id_ed25519` est acceptée par GitHub, mais
  elle est protégée par une phrase de passe et aucun agent ne tournait. Un
  `ssh-agent` a été démarré sur un socket fixe, `~/.ssh/agent.sock` (durée de
  vie 8 h), et la clé y a été ajoutée par l'utilisateur dans un terminal
  Ubuntu. Pour l'utiliser :
  `export SSH_AUTH_SOCK=~/.ssh/agent.sock`. Après expiration ou redémarrage :
  relancer `ssh-agent -a ~/.ssh/agent.sock` puis `ssh-add`.
- **Verilator.** Deux versions sont installées : `/usr/bin/verilator` (4.038,
  trop ancienne) et `/opt/verilator-modern/bin/verilator` (5.040, référence
  CI). La régression doit être lancée avec `VERILATOR=` pointant sur la 5.040.
- **Archive des preuves** créée hors du dépôt :
  `/home/myodo/projects/riscv-heterogeneous-soc-preuves/`.

### Preuves

- Régression propre complète à `2fe7d10` : **36/36 PASS, 0 FAIL**, Verilator
  5.040. Détail, versions d'outils, empreintes et archive :
  [preuves/2026-12-01-regression-2fe7d10](verification/preuves/2026-12-01-regression-2fe7d10.md).

### Dépôt et GitHub

| Action | Avant | Après |
|---|---|---|
| `git push origin feat/rv64-program-loader` | `fba48fa` | `2fe7d10` |
| `main` local mis à jour en avance rapide (`git fetch origin main:main`) | `aec569b` | `1723b25` (= `origin/main`) |
| PR `feat/rv64-program-loader` → `main` ouverte par l'utilisateur sur GitHub | — | ouverte |
| Commit de documentation sur `feat/rv64-program-loader`, poussé (s'ajoute à la PR) | `2fe7d10` | voir `git log` |

Contenu du commit de documentation :

- ajout de ce journal ;
- ajout de [la preuve de régression](verification/preuves/2026-12-01-regression-2fe7d10.md) ;
- [PROJECT_PROGRESS](PROJECT_PROGRESS.md) : le tableau « Fonctionnalités et
  versions » marquait CF-05.2b « non commité » et CF-06 « Futur ». Il indique
  désormais le commit et l'état de publication de chaque lot, de CF-05.2b à
  CF-06. Les « Prochains jalons » sont réécrits : les anciens points 1, 2 et 4
  étaient réalisés.

Choix : la documentation est ajoutée à la PR existante plutôt qu'à une PR
séparée, car elle décrit la validation de ces mêmes commits ; les relire
ensemble est plus simple. Aucun fichier source (RTL, bancs, scripts) n'a été
modifié pendant cette intervention.

### Reste à faire

- Vérifier la CI distante de la PR, puis la fusionner.
- Décider du sort de `stash@{0}` (WIP CSR sur `feat/rv64-machine-csr`).
- Après fusion de la PR : remettre `main` local à jour.
- Optionnel : installer `gh` (`sudo apt install gh`, puis `gh auth login`)
  pour que les PR puissent être créées depuis le terminal.
