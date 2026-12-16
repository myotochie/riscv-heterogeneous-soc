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

## 2026-12-16 — Lot p0-07 : choix et mesure d'une chaîne GCC récente

Guide de relecture : [p0-07](relecture/p0-07-gcc.md).

### Dépôt

- Décision (statut « proposé ») : [chaine-gcc](decisions/chaine-gcc.md),
  archive précompilée `riscv-collab/riscv-gnu-toolchain` `2026.12.08`
  (GCC 16.1.0, Binutils 2.47), options B et « mesurer seulement » validées par
  Donald à l'étape A.
- Aucun fichier RTL, banc, script ou workflow modifié : la chaîne utilisée par
  le projet et la CI reste GCC 10.2 / Binutils 2.35.

### Environnement local

- Chaîne extraite dans `.tools/riscv-collab-2026.12.08/` (ignoré par Git,
  2,5 Go).
- Constaté : `origin/main` avait disparu des références locales après le
  `git fetch --prune` du lot p0-06 ; `main` mis à jour depuis GitHub en HTTPS
  (`FETCH_HEAD`), sans réécriture.

### Preuves

- [preuves/2026-12-16-essai-gcc16](verification/preuves/2026-12-16-essai-gcc16.md) :
  GCC 10 36/36 PASS ; GCC 16 35/36, seul échec `tb_elf_to_hex.py`, dû au
  segment `RISCV_ATTRIBUTES` placé en premier par Binutils 2.47.

### Clôture

- Lot validé par Donald le 2026-12-16 : décision passée en « accepté »,
  dernière case de la phase 0 cochée. La phase 0 est franchie quand la PR de
  ce lot est fusionnée et la branche `lot/p0-06-cloture` supprimée.

### Reste à faire

- Lot du changement effectif de chaîne (au plus tard en phase 3) : CI, guide
  de reconstruction, et correction de `tb_elf_to_hex.py` avec accord de Donald.
- Phase 4 : chaîne multilib ou libc compilée pour le cœur (l'archive n'a que
  `rv64gc`/`lp64d`).

---

## 2026-12-16 — Lot p0-06 : clôture de la phase 0 (branches, journal)

Guide de relecture : [p0-06](relecture/p0-06-cloture.md).

### Dépôt

- Journal : les « Reste à faire » des entrées du 2026-12-01 au 2026-12-02 qui
  étaient réalisés sont barrés, avec la date et le lot (`~~…~~`, convention
  déjà en usage). Aucune autre ligne des anciennes entrées n'est modifiée.
- Branches `lot/p0-02-github`, `lot/p0-03-doc-etat`, `lot/p0-04-vivado` et
  `lot/p0-05-regression-parallele` : toutes fusionnées (PR #5 à #8, aucun commit
  absent de `origin/main`). Suppression locale et distante préparée ; exécutée
  par Donald (voir le guide de relecture).

Aucun fichier RTL, banc, script ou workflow modifié.

### Environnement local

- Constaté le 2026-12-16 : l'agent SSH ne tourne pas dans le shell de Claude
  Code (`SSH_AUTH_SOCK` vide), la clé `~/.ssh/id_ed25519` n'y est donc pas
  utilisable. Les push restent faits par Donald.

### Preuves

- [preuves/2026-12-16-cloture-branches](verification/preuves/2026-12-16-cloture-branches.md) :
  branches supprimées par Donald, il ne reste que `main` et `lot/p0-06-cloture`
  (contrôlé aussi par l'API GitHub).

### Reste à faire

- Supprimer `lot/p0-06-cloture` après fusion de sa PR.
- Dernière case de la phase 0 : mise à jour de GCC (lot p0-07, ADR).

---

## 2026-12-09 — Lot p0-05 : régression parallèle

Guide de relecture : [p0-05](relecture/p0-05-regression-parallele.md).

### Dépôt

- `scripts/run_full_regression.sh` : suites lancées par `xargs -P "$JOBS"`,
  `JOBS=1` par défaut ; verdict par fichier, seul un PASS explicite compte.
- Nouveau test `scripts/test_regression_launcher.sh` (17 contrôles), hors de
  la régression.
- Décision : [regression-parallele](decisions/regression-parallele.md).
- README : variable `JOBS`.

Aucun fichier RTL, banc ou workflow modifié ; la CI reste en séquentiel.

### Preuves

- [preuves/2026-12-09-regression-parallele](verification/preuves/2026-12-09-regression-parallele.md) :
  36/36 PASS quatre fois ; 46 min 15 s en séquentiel, 21 min 40 s avec
  `JOBS=4` sur le PC de Donald.

### Clôture

- Lot validé par Donald, case de la phase 0 cochée. Fusion de la PR #8 déléguée
  à Claude Code, une fois la CI verte.

### Reste à faire

- Lot CI séparé : `JOBS=4` et cache de Verilator.
- Dernière case de la phase 0 : mise à jour de GCC (ADR).

---

## 2026-12-07 — Lot p0-04 : Vivado et carte de travail monocœur

Guide de relecture : [p0-04](relecture/p0-04-vivado.md).

### Dépôt

- Nouveau script `fpga/toolcheck/check_part.tcl` : vérifie qu'un Vivado peut
  cibler un composant, de la synthèse au bitstream.
- Décision de Donald : [Nexys Video pour le monocœur](decisions/fpga-monocoeur-nexys-video.md),
  VC707 conservée pour le multicœur, sur un futur PC.
- Feuille de route : critère de sortie de la phase 0 et phase 6 sur la Nexys
  Video ; vérification du XC7VX485T en tête de la phase 7.
- README, spécification v0.1 et ADR VC707 mis en cohérence.

Aucun fichier RTL, banc, script de test ou workflow modifié.

### Environnement local

- Vivado 2023.1 trouvé sous Windows (`C:\Xilinx\Vivado\2023.1`). Rien n'a été
  installé.

### Preuves

- [preuves/2026-12-07-vivado-composants](verification/preuves/2026-12-07-vivado-composants.md) :
  Nexys Video PASS jusqu'au bitstream, VC707 absente de l'installation.

### Clôture

- Lot validé par Donald, case de la phase 0 cochée. Fusion de la PR #7 déléguée
  à Claude Code : CI verte sur `6f3037c` (run `47921590049`), commit de
  fusion `8b50bad`.
- Phase 0 restante : `p0-05-regression-parallele`, puis la case GCC.

---

## 2026-12-07 — Lot p0-03 : documentation alignée sur l'état réel

Guide de relecture : [p0-03](relecture/p0-03-doc-etat.md).

### Dépôt

| Document | Avant | Après |
|---|---|---|
| `README.md` | cible Zynq-7000 et DDR4 ; état arrêté à CF-03 | VC707 et DDR3 ; état à CF-06 |
| `system-spec-v0.1.md` | Zynq-7000, DDR4, carte non décidée | VC707 et DDR3, révisions datées dans le texte |
| `PROJECT_PROGRESS.md` | LUI/AUIPC dits absents, PR #3 dite ouverte | limitations relues dans le RTL, PR #3 fusionnée, jalons renvoyés à la feuille de route |
| `ARCHITECTURE_OVERVIEW.md` | formes W et petites tailles mémoire dites absentes | table ISA complète, 49 formes sur 52 |

Aucun fichier RTL, banc, script ou workflow modifié.

### Preuves

- Inventaire ISA relancé le 2026-12-07 : 11 tests réussis, 49 formes sur 52.
- Régression complète : laissée à la CI de la PR (dérogation accordée par
  Donald pour ce lot sans code).

- Détail : [preuves/2026-12-07-doc-etat](verification/preuves/2026-12-07-doc-etat.md).

### Clôture

- Donald a demandé la fusion de la PR #6 dès que sa CI est verte ; fusion
  déléguée à Claude Code pour cette PR. CI verte sur `9b7a979` (run
  `47910038911`), commit de fusion `da89a0b`.
- Deux cases de la phase 0 cochées.
- Phase 0 restante : `p0-04-vivado`, `p0-05-regression-parallele`, puis la
  case GCC (ADR le moment venu).

---

## 2026-12-02 — Lot p0-02 : hygiène GitHub

Guide de relecture : [p0-02](relecture/p0-02-github.md). Commandes lancées par
Claude Code avec l'accord explicite de Donald.

### Dépôt et GitHub

| Élément | Avant | Après |
|---|---|---|
| Protection de `main` | aucune (404) | CI « Full RTL regression - Verilator 5.040 » obligatoire, `enforce_admins`, ni force-push ni suppression |
| PR #1 `feat/rv64-memory-validation` (`0433eef`) | ouverte | fermée avec commentaire, branche supprimée (local et GitHub) |
| `stash@{0}` (`ab000b6`) | présent | supprimé, patch sauvegardé hors du dépôt |
| Branche `lot/p0-01-docs-branche` sur GitHub | présente | supprimée (déjà fusionnée) |
| CI, déclencheur `push` | `main`, `feat/rv64-program-loader` | `main` seul (la seconde branche n'existe plus) |

Choix validés par Donald : `enforce_admins` activé (la règle « pas de push sur
`main` » s'applique aussi à lui) ; `strict` désactivé (une branche n'a pas à
être rebasée sur `main` avant fusion, ce qui éviterait de relancer 22 min de
CI à chaque fusion) ; aucune approbation exigée (impossible d'approuver sa
propre PR).

**Correction du 2026-12-07, après relecture.** La première configuration
exigeait une CI verte mais pas de PR : un commit déjà vert pouvait être poussé
directement sur `main`. La protection exige maintenant une PR, avec zéro
approbation (`required_approving_review_count: 0`), avec l'accord de Donald.

Conséquence : depuis le 2026-12-07, toute modification de `main` passe par une
PR dont la CI est verte.

### Environnement local

- Patch du stash : `~/projects/riscv-heterogeneous-soc-preuves/stash0-machine-csr.patch`
  (SHA-256 `0b6b89c3…`).
- `gh` installé est la version 2.4.0 (Ubuntu) : pas d'option `--comment` sur
  `gh pr close`.

### Preuves

- [preuves/2026-12-02-hygiene-github](verification/preuves/2026-12-02-hygiene-github.md) :
  état avant et après, commandes et sorties.

### Clôture (2026-12-07)

- Blocage de la PR #5 constaté sans CI puis pendant la CI (voir la preuve).
- CI verte sur `5b8dff8` (run `47904182912`), lot validé par Donald. Fusion
  faite par Claude Code à sa demande explicite, pour cette PR seulement :
  commit de fusion `fe3b0dc`.
- Phase 0 restante : `p0-03-doc-etat`, `p0-04-vivado`,
  `p0-05-regression-parallele`, puis la case GCC (ADR le moment venu).

---

## 2026-12-02 — Lot p0-01 : documentation sortie de `main`

Premier lot conduit selon les règles de `CLAUDE.md` (fichier local, non
versionné). Guide de relecture : [p0-01](relecture/p0-01-docs-branche.md).

### Dépôt

- Les 3 commits de documentation faits directement sur `main` local
  (`cfb52f8`, `821ac57`, `23bc041`) sont déplacés sur la branche
  `lot/p0-01-docs-branche`. Leurs messages sont conservés (décision de Donald).
- `main` local remis sur `origin/main` (`82d1d31`) avec `git branch -f`,
  sans `reset --hard`.
- `.gitignore` : ajout de `*:Zone.Identifier` (métadonnée Windows).
- [ADR VC707](decisions/fpga-cible-vc707.md) mis au format de `CLAUDE.md` §4 :
  statut « accepté », options comparées, questions de soutenance. Contenu
  factuel inchangé.

### Environnement local

- `CLAUDE.md` exclu de Git par `.git/info/exclude` (non versionné), pour que
  ni le fichier ni son nom ne soient publiés. Décision de Donald : il reste
  local.

### Preuves

- Lot sans code : vérification par un diff vide sur `rtl/`, `verification/`
  et `scripts/` entre `origin/main` et la branche, plus la CI de la PR
  (dérogation à la régression complète accordée par Donald pour ce lot).

### Clôture

- CI de la PR #4 verte (« Full RTL regression - Verilator 5.040 », 22 min 12 s,
  run `46953763371`), lot validé puis fusionné par Donald : commit de fusion
  `f845463`. Branche du lot supprimée en local et sur GitHub (lot `p0-02`).

---

## 2026-12-02 — Choix de la carte FPGA : VC707

### Dépôt

- Ajout de [la décision](decisions/fpga-cible-vc707.md) : carte AMD VC707,
  Virtex-7 XC7VX485T-2FFG1761C, 1 Go DDR3 SODIMM, SD, UART, Ethernet.
  Les caractéristiques de la carte viennent du manuel UG885 ; le budget logique
  (~303 600 LUT) vient de la fiche 7-series et sera confirmé par Vivado.
- [FEUILLE_DE_ROUTE](FEUILLE_DE_ROUTE.md) : choix de carte coché en phase 0,
  phases 6 et 7 adaptées à la VC707.

### Contexte

- La première carte évoquée était une Nexys Video XC7A200T : environ
  134 600 LUT (33 650 slices × 4, d'après son manuel), et non 250 000. Ce
  dernier chiffre correspond plutôt à ses bascules (~269 200). Elle reste
  disponible comme carte secondaire.

### Reste à faire

- ~~Confirmer que la licence Vivado couvre le XC7VX485T.~~ Reporté en phase 7
  le 2026-12-07 (lot p0-04) : échec avec Vivado 2023.1, voir
  [la décision](decisions/fpga-monocoeur-nexys-video.md).
- ~~Mettre à jour la spécification v0.1 et le README (cible Zynq-7000).~~ Fait
  le 2026-12-07 (lot p0-03).

---

## 2026-12-02 — Feuille de route

### Dépôt

- Ajout de [FEUILLE_DE_ROUTE](FEUILLE_DE_ROUTE.md) : onze phases (0 à 10),
  de l'état actuel (RV64I partiel, monocœur, simulation) jusqu'à RVA23, un cœur
  hors ordre et un tape-out. Chaque phase a des étapes à cocher et un critère
  de sortie mesurable.
- Le document définit ce que « l'un des meilleurs au monde » peut viser de
  façon réaliste : rigueur de vérification, efficacité sur FPGA et
  reproductibilité d'abord, performance brute ensuite.

Aucun fichier source modifié.

---

## 2026-12-02 — Fusion de la PR #3 dans `main`

### Dépôt et GitHub

- CI distante de la PR #3 verte (constatée par l'utilisateur sur GitHub).
- La fusion depuis l'interface GitHub n'avait pas abouti : après deux
  tentatives, `git ls-remote` montrait encore `main` à `1723b25` et la PR
  ouverte (`refs/pull/3/merge` présent).
- À la demande de l'utilisateur, fusion faite en Git : commit de fusion
  `--no-ff` créé localement sur `main`, puis `git push origin main`.

| Référence | Avant | Après |
|---|---|---|
| `main` (local et GitHub) | `1723b25` | `82d1d31` (parents `1723b25`, `b2c40ec`) |

Le titre du commit de fusion se termine par `(#3)`. GitHub marque une PR comme
fusionnée quand son commit de tête (`b2c40ec`) entre dans la branche cible.
Les SHA cités dans les preuves restent donc présents dans `main`.

### Preuves

- Aucun test relancé : le contenu fusionné est exactement `b2c40ec`, couvert
  par [la régression 36/36](verification/preuves/2026-12-01-regression-2fe7d10.md)
  (`b2c40ec` n'ajoute que de la documentation à `2fe7d10`) et par la CI verte.

Vérification avec `gh` : la PR #3 est `MERGED` (2026-12-02T19:01:49Z).
`main` n'a **aucune règle de protection** (`gh api …/branches/main/protection`
→ 404 « Branch not protected ») : un push direct sur `main` est donc toujours
accepté, avec ou sans CI.

### Nettoyage des branches

Branches entièrement contenues dans `main`, supprimées en local
(`git branch -d`) et sur GitHub (`git push origin --delete`) :

| Branche | Dernier commit | PR |
|---|---|---|
| `feat/rv64-program-loader` | `b2c40ec` | #3, fusionnée |
| `feat/rv64-machine-csr` | `70ca6cd` | aucune ; contenu déjà dans `main` |
| `fix/rv64-decoder-ci` | `32f1430` | #2, fusionnée |

Branche **conservée** : `feat/rv64-memory-validation` (`0433eef`). La PR #1 est
encore ouverte et son commit « ci(rv64): fix missing exception controller
dependency » (3 lignes dans `scripts/run_unit_tests.sh`) n'est pas dans `main`.

Le stash `stash@{0}` (« wip: rv64 machine csr before CI fix ») est conservé :
un stash ne dépend pas de l'existence de sa branche d'origine.

### Environnement local

- `gh` installé et connecté au compte `myotochie` (protocole git : ssh). Les
  PR, la CI et les fusions peuvent désormais être consultées depuis le terminal.

### Reste à faire

- ~~PR #1 (`feat/rv64-memory-validation`) : vérifier si son correctif est encore
  utile sur `main` actuel, puis la fusionner ou la fermer.~~ Fermée le
  2026-12-02 (lot p0-02).
- ~~Décider du sort de `stash@{0}`.~~ Supprimé le 2026-12-02 après sauvegarde
  du patch (lot p0-02).
- ~~Envisager une protection de `main` (CI obligatoire avant fusion).~~ Fait le
  2026-12-02, PR obligatoire depuis le 2026-12-07 (lot p0-02).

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

- ~~Vérifier la CI distante de la PR, puis la fusionner.~~ Fait le 2026-12-02.
- ~~Décider du sort de `stash@{0}` (WIP CSR sur `feat/rv64-machine-csr`).~~
  Supprimé le 2026-12-02 après sauvegarde du patch (lot p0-02).
- ~~Après fusion de la PR : remettre `main` local à jour.~~ Fait le 2026-12-02.
- ~~Optionnel : installer `gh` (`sudo apt install gh`, puis `gh auth login`)
  pour que les PR puissent être créées depuis le terminal.~~ Fait le 2026-12-02.
