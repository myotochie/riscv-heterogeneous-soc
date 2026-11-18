# Guide détaillé de reconstruction du projet RISC-V

**État de référence : 18 novembre 2026.** Ce document explique comment
sauvegarder l'état local, reconstruire l'environnement de développement,
comprendre et reconstruire progressivement le cœur, générer les programmes,
relancer les tests et interpréter les résultats. Il décrit l'état du dépôt
local associé au [bilan](BILAN_LOCAL_2026-11-18.md).

Il s'agit d'un guide de reprise, pas d'une garantie que des paquets externes ou
des chemins locaux seront encore présents sur une autre machine. Les
commandes sont écrites pour un environnement Linux avec Bash. Lire les
commandes avant de les adapter à une autre distribution.

---

## Sommaire

1. [Ce qu'il faut reconstruire](#1-ce-quil-faut-reconstruire)
2. [Sauvegarder l'état local](#2-sauvegarder-létat-local)
3. [Récupérer les sources sur une autre machine](#3-récupérer-les-sources-sur-une-autre-machine)
4. [Installer et sélectionner les outils](#4-installer-et-sélectionner-les-outils)
5. [Premiers contrôles](#5-premiers-contrôles)
6. [Relancer la régression complète](#6-relancer-la-régression-complète)
7. [Lire et conserver les preuves](#7-lire-et-conserver-les-preuves)
8. [Carte des fichiers](#8-carte-des-fichiers)
9. [Reconstruire le cœur étage par étage](#9-reconstruire-le-cœur-étage-par-étage)
10. [Reconstruire le décodeur et l'ALU](#10-reconstruire-le-décodeur-et-lalu)
11. [Reconstruire les dépendances et le forwarding](#11-reconstruire-les-dépendances-et-le-forwarding)
12. [Reconstruire la mémoire](#12-reconstruire-la-mémoire)
13. [Reconstruire branches et sauts](#13-reconstruire-branches-et-sauts)
14. [Reconstruire CSR, traps et MRET](#14-reconstruire-csr-traps-et-mret)
15. [Reconstruire la chaîne assembleur](#15-reconstruire-la-chaîne-assembleur)
16. [Reconstruire le premier programme C](#16-reconstruire-le-premier-programme-c)
17. [Reconstruire les globales C](#17-reconstruire-les-globales-c)
18. [Reconstruire la comparaison de traces](#18-reconstruire-la-comparaison-de-traces)
19. [Exécuter les suites ciblées](#19-exécuter-les-suites-ciblées)
20. [Comprendre la CI](#20-comprendre-la-ci)
21. [Diagnostic des erreurs fréquentes](#21-diagnostic-des-erreurs-fréquentes)
22. [Ordre proposé pour repartir de zéro](#22-ordre-proposé-pour-repartir-de-zéro)
23. [Limites et critères de reprise](#23-limites-et-critères-de-reprise)
24. [Glossaire et références internes](#24-glossaire-et-références-internes)

---

## 1. Ce qu'il faut reconstruire

Le dépôt contient trois niveaux qu'il est important de distinguer.

### 1.1 Le matériel décrit en RTL

Le RTL SystemVerilog décrit le cœur : registres, ALU, décodeur, pipeline,
forwarding, contrôle de flux, mémoires et exceptions. Le top de simulation
principal est `rtl/core/pipeline/rv64_pipeline.sv`.

Ce RTL peut être compilé en modèle C++ par Verilator. Sa simulation réussie ne
démontre pas automatiquement qu'il est synthétisable sur FPGA, qu'il respecte
une fréquence cible ou qu'il constitue déjà un SoC complet.

### 1.2 Les programmes exécutés par le cœur

Les programmes sont produits sur la machine hôte par des outils RISC-V
bare-metal. Certains sont écrits en assembleur, d'autres en C freestanding.
Ils sont liés en ELF, validés puis convertis en fichiers HEX que les modèles de
mémoire de simulation peuvent lire.

Le cœur ne lit pas directement un fichier ELF. Il lit des instructions depuis
sa ROM de simulation et des données depuis sa RAM de simulation. La conversion
ELF → HEX est réalisée sur l'hôte avant de démarrer Verilator.

### 1.3 Les tests et leurs preuves

Les bancs C++/SystemVerilog pilotent le modèle, observent ses sorties et
comparent les résultats. Les scripts Python génèrent certains programmes ou
vérifient des formats. Les runners enregistrent des journaux et, pour la
régression complète, un manifeste de sources et un résumé PASS/FAIL.

La suite CF-06 de trace est actuellement **locale et non commitée**. Elle
existe dans le répertoire de travail analysé, mais un clone de `a9224af` seul
ne la contient pas tant que ces fichiers ne sont pas sauvegardés ou commités.

---

## 2. Sauvegarder l'état local

### 2.1 Pourquoi le seul commit ne suffit pas

Git distingue :

1. les fichiers présents dans le dernier commit ;
2. les modifications de fichiers déjà suivis ;
3. les fichiers nouveaux non suivis ;
4. les fichiers ignorés, par exemple `.tools/` et les sorties de compilation.

Au moment du bilan, la suite de trace CF-06 appartient aux catégories 2 et 3.
Un `git diff` seul capture les changements de fichiers suivis, pas les fichiers
nouveaux. Un clone ne récupère ni les changements locaux ni les outils ignorés.

### 2.2 Inspecter avant de sauvegarder

Depuis le dépôt :

```bash
cd /home/myodo/projects/riscv-heterogeneous-soc

git status --short --branch
git log -8 --oneline --decorate
git diff --stat
git diff --cached --stat
git ls-files --others --exclude-standard
```

Interprétation :

- `M` indique un fichier suivi modifié ;
- `??` indique un fichier non suivi ;
- `git diff` montre les changements non indexés de fichiers suivis ;
- `git diff --cached` montre les changements déjà placés dans l'index ;
- un fichier non suivi n'apparaît ni dans l'un ni dans l'autre par défaut.

Ne pas utiliser `git reset --hard`, `git clean` ou une suppression des outils
pour « faire propre » avant d'avoir sauvegardé et compris les fichiers locaux.

### 2.3 Option recommandée : des commits locaux après revue

Quand les changements ont été relus et que leur auteur souhaite les conserver
dans Git, créer un ou plusieurs commits locaux. Un commit ne publie rien sur le
serveur ; le push est une action distincte.

Avant tout commit :

```bash
git diff --check
git diff
git status --short
```

Examiner aussi le contenu des fichiers indiqués par `??` : `git diff` ne les
montre pas. Le choix des fichiers à ajouter et la publication restent des
décisions de l'utilisateur.

### 2.4 Option de sauvegarde sans créer de commit

L'exemple suivant enregistre séparément l'état du HEAD, les différences Git et
les fichiers non suivis non ignorés. Le répertoire de sauvegarde est placé hors
du dépôt afin de ne pas être repris dans sa propre archive.

```bash
cd /home/myodo/projects/riscv-heterogeneous-soc

SAVE_DIR="$(mktemp -d /tmp/riscv-sauvegarde.XXXXXX)"
printf 'Sauvegarde : %s\n' "$SAVE_DIR"
git rev-parse HEAD > "$SAVE_DIR/head.txt"
git status --short --branch > "$SAVE_DIR/status.txt"
git diff --binary > "$SAVE_DIR/working-tree.patch"
git diff --cached --binary > "$SAVE_DIR/index.patch"
git ls-files --others --exclude-standard -z > "$SAVE_DIR/untracked.list0"
tar --null -T "$SAVE_DIR/untracked.list0" -czf "$SAVE_DIR/untracked.tar.gz"
```

Ces commandes sauvegardent les différences et les nouveaux fichiers non
ignorés, mais **pas** `.tools/`, les caches, les résultats dans `/tmp`, ni les
objets Git à eux seuls. Relire la liste des fichiers non suivis avant de
partager l'archive : elle peut contenir d'autres documents locaux. Si des
fichiers suivis sont à la fois indexés et modifiés, conserver les deux patches
et reproduire leur ordre avec soin ; vérifier le résultat avec `git diff` et
`git status` plutôt que supposer une restauration parfaite.

Pour rendre la sauvegarde durable, copier le répertoire `SAVE_DIR` hors de
`/tmp` vers un emplacement que l'utilisateur contrôle. Sauvegarder aussi le
dépôt Git complet ou créer des commits si les objets du HEAD ne sont pas
accessibles ailleurs. Sauvegarder séparément les outils privés si leur
réinstallation n'est pas possible et si leur redistribution est autorisée.

### 2.5 Sauvegarder les preuves temporaires si nécessaire

La dernière campagne relevée se trouve dans
`/tmp/rv64-trace-regression/results`. Elle contient des journaux, un résumé et
un manifeste. Le contenu de `/tmp` peut disparaître. Pour le conserver, copier
ce répertoire vers un stockage durable de son choix, après vérification de la
place disponible. Ne pas le confondre avec les sources Git.

---

## 3. Récupérer les sources sur une autre machine

### 3.1 Cloner puis sélectionner l'état voulu

Sur une machine disposant de l'accès au dépôt :

```bash
git clone <adresse-du-depot> riscv-heterogeneous-soc
cd riscv-heterogeneous-soc
git branch -a
git log --oneline --decorate -12
```

Remplacer `<adresse-du-depot>` par l'adresse réelle. Vérifier ensuite que le
commit souhaité est disponible :

```bash
git show --stat a9224af
```

Le commit `a9224af` contient le programme C avec globales, mais pas à lui seul
la trace CF-06 non commitée au moment de ce bilan. Il faut récupérer le commit
qui la contiendra ou restaurer les changements et fichiers non suivis
sauvegardés à la section précédente.

### 3.2 Restauration d'une sauvegarde non commitée

La procédure dépend de l'état exact de l'index au moment de la sauvegarde.
Sur une copie de travail propre, après avoir vérifié `head.txt`, on peut
inspecter les patches sans les appliquer :

```bash
git apply --check /chemin/vers/sauvegarde/index.patch
git apply --check /chemin/vers/sauvegarde/working-tree.patch
```

Ces vérifications sont utiles, mais le second patch peut dépendre du premier ;
un contrôle séparé sur l'arbre initial ne garantit pas que les deux
s'appliquent dans tous les cas. Adapter l'ordre à la sauvegarde réelle. Pour
examiner l'archive des fichiers non suivis :

```bash
tar -tzf /chemin/vers/sauvegarde/untracked.tar.gz
```

Restaurer uniquement après avoir vérifié que les chemins ne remplacent pas des
fichiers existants. Comparer ensuite `git status`, `git diff` et le contenu
réel aux fichiers sauvegardés. Les fichiers de ce guide ne doivent pas être
utilisés comme preuve qu'une restauration a eu lieu.

### 3.3 Ne pas déduire l'état distant d'une branche locale

`origin/main` est une référence locale mise à jour lors d'un fetch ou d'un
push réussi ; elle peut être ancienne. Pour connaître l'état distant, il faut
une connexion et une authentification fonctionnelles. Un refus SSH
`Permission denied (publickey)` concerne l'authentification, pas forcément la
qualité du RTL ou l'état de la CI.

---

## 4. Installer et sélectionner les outils

### 4.1 Dépendances nécessaires

La régression complète utilise :

| Dépendance | Utilisation |
|---|---|
| Bash | Lanceurs et résolution des outils |
| Git | Snapshot des fichiers suivis et non ignorés |
| Python 3 | Génération, conversion ELF, inventaire, modèle de référence |
| Compilateur C++ hôte et GNU Make | Compilation des modèles Verilator |
| Verilator **5 ou supérieur** | Simulation des bancs, 5.040 utilisé comme référence |
| GNU Binutils `riscv64-unknown-elf` | as, ld, objcopy, objdump, readelf |
| GCC `riscv64-unknown-elf` | Programmes et sondes C freestanding |

Le workflow CI présent dans `.github/workflows/rtl-ci.yml` utilise Ubuntu 22.04,
installe notamment `build-essential`, `python3`, `binutils-riscv64-unknown-elf`
et `gcc-riscv64-unknown-elf`, puis construit Verilator `v5.040` avec ses
prérequis (`autoconf`, `bison`, `flex`, `libfl-dev`, `help2man`). C'est une
recette de référence du dépôt ; les disponibilités de paquets et l'accès réseau
sur une nouvelle machine doivent être vérifiés par son administrateur.

Les runners du dépôt **n'installent pas** les dépendances. Ne pas supposer que
l'exécution d'un test téléchargera un outil manquant.

### 4.2 Vérifier les commandes disponibles

```bash
bash --version
python3 --version
g++ --version
make --version
verilator --version
riscv64-unknown-elf-as --version
riscv64-unknown-elf-gcc --version
```

Une commande introuvable indique que l'outil n'est pas accessible via `PATH` ;
elle ne démontre pas nécessairement qu'aucune autre installation n'existe.
On peut fournir des chemins explicites aux scripts.

### 4.3 Attention à Verilator 4.038 sur la machine observée

Sur la machine du bilan, la commande `verilator` par défaut indique 4.038. La
régression complète impose Verilator 5 ou supérieur et la version 5.040 se
trouve à `/opt/verilator-modern/bin/verilator`. Utiliser explicitement :

```bash
export VERILATOR=/opt/verilator-modern/bin/verilator
"$VERILATOR" --version
```

Sur une autre machine, remplacer ce chemin par celui de son installation.
La valeur de référence `5.040` doit être vérifiée dans la sortie ; ne pas
supposer qu'un chemin nommé « modern » contient nécessairement cette version.

### 4.4 Sélectionner les outils RISC-V locaux

Sur la machine observée, les outils ont été extraits sous `.tools/`, ignoré par
Git. Depuis la racine du dépôt, les chemins suivants pointent vers les outils
observés :

```bash
PROJECT_ROOT="$(pwd)"
export RISCV_PREFIX="$PROJECT_ROOT/.tools/binutils-riscv64-unknown-elf-2.35.1/usr/bin/riscv64-unknown-elf-"
export RISCV_GCC="$PROJECT_ROOT/.tools/gcc-riscv64-unknown-elf-10.2.0/usr/bin/riscv64-unknown-elf-gcc"

"${RISCV_PREFIX}as" --version
"${RISCV_PREFIX}ld" --version
"${RISCV_PREFIX}objcopy" --version
"${RISCV_PREFIX}objdump" --version
"${RISCV_PREFIX}readelf" --version
"$RISCV_GCC" --version
"$RISCV_GCC" -dumpmachine
```

Le préfixe se termine par un tiret : le script ajoute `as`, `ld`, etc. Le
compilateur doit cibler `riscv64-unknown-elf`. Si les outils croisés sont
déjà installés dans `PATH`, les scripts savent aussi les rechercher. Sur un
autre système, remplacer ces chemins : `.tools/` ne suit pas le dépôt.

### 4.5 Vérifier que GCC et Binutils correspondent

Le résolveur `scripts/riscv_c_toolchain_env.sh` demande à GCC quel assembleur
et quel linker il sélectionne avec le préfixe fourni. Il vérifie la cible et
l'identité des exécutables effectivement résolus. Cela évite de compiler avec
un GCC RISC-V qui appellerait par erreur un assembleur hôte x86.

Pour tester la résolution sans installer quoi que ce soit :

```bash
bash -c 'source scripts/riscv_c_toolchain_env.sh && printf "GCC=%s\nAS=%s\nLD=%s\n" "$RISCV_GCC" "$RISCV_AS" "$RISCV_LD"'
```

Si le contrôle échoue, lire le diagnostic `target`, `selected as`,
`reported as`, `selected ld` et `reported ld`. Ne pas contourner le contrôle
en supprimant le test : corriger les chemins d'outils.

---

## 5. Premiers contrôles

Depuis la racine du dépôt et après avoir sélectionné les outils :

```bash
pwd
git status --short --branch
git diff --check
"$VERILATOR" --version
"$RISCV_GCC" -dumpmachine
```

Résultat attendu :

- le chemin affiché est bien la racine du projet ;
- l'état Git correspond aux changements que l'on s'attend à voir ;
- `git diff --check` ne signale pas d'erreur de whitespace ;
- Verilator répond avec une version majeure au moins égale à 5 ;
- la cible GCC est `riscv64-unknown-elf`.

`git diff --check` n'est pas un test fonctionnel du matériel. Il ne vérifie pas
non plus le contenu des fichiers non suivis.

Pour vérifier la présence des fichiers CF-06 locaux :

```bash
ls verification/integration/tb_retirement_trace.cpp
ls verification/reference/compare_retirement.py
ls verification/scripts/run_retirement_trace.sh
ls verification/unit/retirement_trace/test_compare.py
```

Si ces fichiers manquent dans un clone au commit `a9224af`, c'est cohérent
avec l'état non commité observé lors du bilan. Les restaurer depuis une
sauvegarde ou récupérer le commit qui les contiendra.

---

## 6. Relancer la régression complète

### 6.1 Commande officielle recommandée

À la racine du dépôt, dans un shell où `VERILATOR`, `RISCV_PREFIX` et
`RISCV_GCC` sont correctement définis :

```bash
CLEAN_ROOT="$(mktemp -d /tmp/rv64-reconstruction.XXXXXX)"
export CLEAN_ROOT
printf 'Répertoire de validation : %s\n' "$CLEAN_ROOT"

bash scripts/run_clean_regression.sh
```

Le runner prend un snapshot des fichiers suivis et des fichiers nouveaux non
ignorés, puis exécute la régression depuis cette copie. Les fichiers ignorés,
dont `.tools/`, ne sont pas copiés : les chemins des outils fournis par les
variables d'environnement doivent donc rester accessibles **en dehors du
snapshot**. Les exemples de `RISCV_PREFIX` et `RISCV_GCC` ci-dessus utilisent
des chemins absolus calculés à partir de la racine originale.

Le script utilise par défaut :

```text
$CLEAN_ROOT/source/   copie des sources
$CLEAN_ROOT/results/  manifeste, résumé, journaux et répertoires de build
```

Choisir un nouveau répertoire pour chaque campagne évite de mélanger des
résultats. La reconstruction de tous les modèles peut prendre plusieurs minutes.

### 6.2 Ce que fait exactement le lanceur

1. Résout Verilator et la toolchain C RISC-V ; échoue si elles sont absentes.
2. Obtient le SHA Git courant pour le manifeste.
3. Utilise `git ls-files --cached --others --exclude-standard` pour sélectionner
   les sources suivies et non suivies non ignorées.
4. Copie ces fichiers dans un répertoire de snapshot, sans modifier `.git`.
5. Vérifie que Verilator a une version majeure au moins égale à 5.
6. Calcule des empreintes SHA-256 pour les sources et enregistre les versions.
7. Exécute `scripts/run_unit_tests.sh`.
8. Exécute tous les scripts `verification/scripts/run_*.sh`.
9. Écrit un résumé et renvoie un code non nul si une suite échoue.

Les sources effacées localement ne sont pas copiées, même si elles étaient
suivies. Le snapshot doit donc être interprété avec l'état Git et son manifeste.
Les chemins des anciens artefacts `/tmp` n'identifient pas automatiquement les
sources actuelles : c'est l'empreinte qui permet de les rapprocher.

### 6.3 Résultat attendu pour l'état décrit

Avec la suite CF-06 présente, l'état observé compte **36 suites** : le groupe
unitaire et 35 scripts `run_*.sh`. Le nombre peut évoluer si des suites sont
ajoutées ou retirées. Une réussite globale doit inclure toutes les suites
attendues et aucun échec : ne pas déduire un résultat global d'un seul message
`PASS` ciblé.

La campagne précédente à 36 suites a utilisé un orchestrateur local temporaire
qui lançait les mêmes suites en parallèle dans des répertoires séparés. Le
runner officiel ci-dessus les lance séquentiellement. Son résultat doit être
rapporté comme **une nouvelle exécution**, avec son propre manifeste, sans
prétendre que c'est exactement le même lanceur ou les mêmes journaux.

### 6.4 Capturer le code de retour

En shell interactif :

```bash
bash scripts/run_clean_regression.sh
STATUS=$?
printf 'Code de sortie : %s\n' "$STATUS"
```

`0` signifie que le lanceur s'est terminé sans suite en échec ; un code non nul
nécessite d'examiner les erreurs. Si le shell est configuré avec `set -e`, il
peut quitter avant l'affichage du code : tenir compte de sa propre configuration.

---

## 7. Lire et conserver les preuves

### 7.1 Résumé des suites

```bash
cat "$CLEAN_ROOT/results/summary.tsv"
```

Chaque ligne associe le nom d'une suite à `PASS` ou `FAIL`. Un résumé absent ou
incomplet peut indiquer que le processus a été interrompu avant son bilan.

### 7.2 Manifeste

```bash
cat "$CLEAN_ROOT/results/manifest.json"
```

Le manifeste du lanceur officiel contient notamment :

- le SHA Git de départ ;
- la date et l'heure de génération ;
- une empreinte globale et les empreintes des fichiers de sources sélectionnés ;
- les versions de Verilator, du compilateur C++ hôte, de Make, de Python,
  de GCC RISC-V et des outils Binutils.

Le SHA du commit ne suffit pas si l'arbre contient des modifications ou des
fichiers non suivis : l'empreinte du snapshot permet de distinguer ces sources.
Inversement, le manifeste ne couvre que les types de fichiers et répertoires
sélectionnés par le runner ; il ne faut pas en déduire que tous les documents
ou fichiers locaux ont été hachés.

### 7.3 Journaux et builds

Chaque suite écrit normalement un journal nommé d'après son script dans
`$CLEAN_ROOT/results/`. Ses répertoires de build sont sous `results/build/`.
Exemples :

```bash
cat "$CLEAN_ROOT/results/run_c_globals.log"
cat "$CLEAN_ROOT/results/run_retirement_trace.log"
cat "$CLEAN_ROOT/results/run_memory_traps.log"
```

Le nom exact vient de `basename` sans `.sh`. Pour une compilation Verilator
échouée, le journal principal peut renvoyer vers un fichier de build plus
profond ; consulter le message d'erreur complet avant de modifier le code.

### 7.4 Archiver

Si un résultat doit être conservé, copier le répertoire de validation complet
vers un stockage durable, avec le commit, les modifications, les fichiers non
suivis et les versions d'outils nécessaires pour l'interpréter. Un chemin
`/tmp` n'est pas une archive durable.

---

## 8. Carte des fichiers

### 8.1 Vue d'ensemble

```text
rtl/core/                 description matérielle SystemVerilog
scripts/                  outils, convertisseurs et lanceurs communs
software/baremetal/       programmes assembleur et C, scripts de lien
verification/unit/        bancs unitaires et générateurs de fixtures
verification/integration/ bancs du pipeline complet
verification/reference/   modèle séquentiel limité pour CF-06
verification/scripts/     suites exécutables par Bash
verification/historical/  catalogue des bancs exclus
.github/workflows/        définition de la CI
docs/                     documentation et journal du projet
```

Le répertoire documenté effectivement utilisé ici est `docs/`. Les autres
répertoires mentionnés dans le README comme cibles futures peuvent être vides ou
absents selon l'avancement.

### 8.2 Fichiers RTL principaux

| Fichier | Fonction |
|---|---|
| `rtl/core/core_pkg.sv` | Types partagés, notamment opérations ALU |
| `rtl/core/pc/pc.sv` | Registre et évolution du PC |
| `rtl/core/pipeline/fetch_path.sv` | Fetch et programmes intégrés historiques |
| `rtl/core/memory/instruction_memory.sv` | Mémoire d'instructions externe HEX |
| `rtl/core/decode/decode_stage.sv` | Assemblage du décodage |
| `rtl/core/decoder/decoder.sv` | Décodage des instructions et contrôles |
| `rtl/core/imm_gen/imm_gen.sv` | Génération des immédiats |
| `rtl/core/regfile/regfile.sv` | Registres entiers et bypass WB/ID |
| `rtl/core/alu/alu.sv` | Opérations arithmétiques et logiques |
| `rtl/core/execute/execute_stage.sv` | Opérandes EX, ALU et résultats |
| `rtl/core/hazard/` | Détection de dépendances et forwarding |
| `rtl/core/control/` | Branches, cibles et contrôle de flux |
| `rtl/core/memory/data_memory.sv` | RAM octets, tailles d'accès et fautes |
| `rtl/core/exception/exception_controller.sv` | Sélection des traps |
| `rtl/core/csr/` | Exécution et stockage partiel des CSR |
| `rtl/core/pipeline/pipeline_*.sv` | Registres entre étages |
| `rtl/core/pipeline/rv64_pipeline.sv` | Assemblage du cœur simulé |

### 8.3 Scripts principaux

| Fichier | Fonction |
|---|---|
| `scripts/run_clean_regression.sh` | Snapshot propre et lancement complet |
| `scripts/run_full_regression.sh` | Manifeste, suites et résumé |
| `scripts/run_unit_tests.sh` | Groupe historique de tests unitaires/intégration |
| `scripts/verilator_env.sh` | Résolution de Verilator |
| `scripts/riscv_toolchain_env.sh` | Résolution des Binutils RISC-V |
| `scripts/riscv_c_toolchain_env.sh` | Résolution et cohérence GCC/Binutils |
| `scripts/build_baremetal.sh` | Construction du smoke assembleur CF-04 |
| `scripts/elf_to_hex.py` | ELF texte seul vers HEX instructions |
| `scripts/elf_to_split_hex.py` | ELF du démonstrateur globales vers ROM et RAM |
| `scripts/riscv_isa_inventory.py` | Formes ISA et preuves recensées |
| `scripts/inspect_c_toolchain.py` | Inspection des sondes GCC, sans exécution RTL |

### 8.4 Programmes de référence du dépôt

- `software/baremetal/cf04-smoke/` : programme assembleur, linker texte seul.
- `software/baremetal/cf05-c-smoke/` : premier C freestanding avec pile et
  signature, sans données globales allouées.
- `software/baremetal/cf05-c-globals/` : globales C avec initialisation RAM
  de simulation et effacement `.bss`.
- `software/baremetal/cf05-probes/` : sondes d'inspection de génération GCC ;
  elles ne sont pas automatiquement des programmes C exécutés sur le RTL.

---

## 9. Reconstruire le cœur étage par étage

Cette section donne un ordre d'implémentation si l'on devait réécrire le cœur.
Pour reproduire le dépôt exact, utiliser les fichiers versionnés ; ce texte
explique leur rôle et ne remplace pas leur code.

### 9.1 Vue des cinq étages

```text
         instruction             opérandes             effet mémoire
PC ──> IF ── IF/ID ──> ID ── ID/EX ──> EX ── EX/MEM ──> MEM ── MEM/WB ──> WB
       fetch           décodage        ALU/branche        RAM/trap       registres
```

Les registres entre étages transportent non seulement les données, mais aussi
le PC de l'instruction, son encodage, sa validité et les signaux de contrôle.
Une instruction annulée ne doit plus produire d'effet architectural.

### 9.2 IF : fetch

Le PC de reset vaut `0x80000000`. En l'absence de redirection, l'étape
suivante correspond à l'instruction de quatre octets suivante. Les programmes
historiques peuvent être sélectionnés dans `fetch_path.sv`; une image externe
peut être fournie avec `IMEM_FILE`.

Pour reconstruire :

1. Définir le registre PC et ses comportements reset, stall et redirection.
2. Créer un chemin de lecture d'instruction 32 bits.
3. Transporter le PC et l'instruction ensemble vers IF/ID.
4. Tester reset, avance, maintien et redirection.
5. Ajouter le chargement HEX externe et ses contrôles de capacité, fichier et
   adresse, sans modifier les programmes historiques.

Les contrôles d'adresse du fetch externe sont des diagnostics de simulation ;
ils ne sont pas présentés ici comme un trap architectural de fetch complet.

### 9.3 IF/ID : premier registre de pipeline

Ce registre conserve l'instruction et son PC entre fetch et décodage. Reset,
flush et stall ne sont pas interchangeables :

- reset initialise l'état prévu par le module ;
- flush invalide un slot annulé ;
- stall conserve le contenu tant que l'étage ne peut avancer.

Les tests du registre IF/ID et les scénarios de branche doivent être relancés
après toute modification de ces priorités.

### 9.4 ID : décodage et lecture des registres

Le décodeur extrait opcode, `rd`, `rs1`, `rs2`, `funct3` et `funct7`. Il
produit les contrôles nécessaires à l'ALU, aux registres, à la mémoire et aux
instructions spéciales. Le générateur d'immédiats construit la valeur 64 bits
avec l'extension de signe et l'agencement adaptés au format.

Les signaux `uses_rs1` et `uses_rs2` sont essentiels : certains champs qui
occupent les mêmes bits qu'un numéro de registre sont en réalité des bits
d'immédiat. Les considérer comme des sources créerait de faux hazards.

### 9.5 ID/EX et EX : exécution

ID/EX transporte les opérandes et les contrôles. L'étage EX sélectionne les
valeurs après forwarding, choisit l'immédiat si nécessaire, exécute l'ALU et
calcule branches, sauts et valeurs CSR associées.

Les instructions LUI et AUIPC utilisent l'immédiat U ; AUIPC doit utiliser le
PC de **son instruction**, pas un PC global devenu plus récent. Les opérations
W calculent sur 32 bits puis étendent le bit 31 jusqu'au bit 63 avant les
consommateurs et le writeback.

### 9.6 EX/MEM et MEM

EX/MEM transporte le résultat, l'instruction, son PC, la donnée de store et
les contrôles. La RAM vérifie la taille, l'alignement et la plage avant de lire
ou d'écrire. Les faults sont transmis au contrôleur d'exceptions avec le PC et
l'adresse utiles à la capture du trap.

La mémoire est little-endian : l'octet de poids faible d'une valeur est placé à
l'adresse la plus basse. Un store étroit ne doit toucher que les octets de sa
taille.

### 9.7 MEM/WB et WB

MEM/WB transporte le résultat et les éventuelles données de chargement. Le
writeback choisit la valeur à écrire et ne doit pas écrire `x0`. Les signaux de
validité et de faute neutralisent les effets d'un slot annulé ou fautif.

La sortie `mem_wb_valid` décrit un slot de pipeline ; elle ne résume pas, à
elle seule, tous les effets architecturaux, notamment les stores déjà effectués
en MEM et les événements de trap. C'est une raison importante pour laquelle la
trace CF-06 actuelle est explicitement limitée.

---

## 10. Reconstruire le décodeur et l'ALU

### 10.1 Commencer par les valeurs sûres

Le décodeur initialise ses contrôles à des valeurs sûres : pas d'écriture de
registre, pas de lecture ou d'écriture mémoire, instruction indiquée illégale
par défaut. Une branche de décodage ne lève ces inhibitions que si l'encodage
est reconnu.

Cela permet de tester qu'un encodage réservé n'a pas d'effet de bord dans les
cas couverts. Dans le cœur actuel, neutraliser un encodage ne signifie pas
qu'un trap architectural général d'instruction illégale est généré.

### 10.2 Familles registre et immédiat

Les opérations entières utilisent les fonctions ALU définies dans
`core_pkg.sv`. Les shifts RV64 sur 64 bits utilisent six bits de quantité de
décalage. Les immédiats sont étendus selon leur format, y compris pour les
comparaisons non signées où l'immédiat est d'abord étendu avant comparaison.

Tester séparément :

- addition et soustraction ;
- AND, OR, XOR ;
- comparaison signée et non signée ;
- décalages logiques et arithmétiques, y compris 0 et les grandes quantités ;
- rejet des préfixes réservés ;
- destination `x0` et signaux de validité.

### 10.3 Formes W

Les formes W travaillent sur les 32 bits de poids faible, puis étendent le
résultat signé sur 64 bits. Un décalage W utilise cinq bits de quantité, pas
six. Exemples de propriétés à vérifier :

- `0x7fffffff + 1` en ADDW donne `0xffffffff80000000` ;
- le bit de signe provient du bit 31 du résultat ;
- un SRAW avec le bit 31 à 1 propage ce bit, indépendamment des bits hauts de
  l'opérande 64 bits ;
- les bits hauts de l'opérande de quantité ne changent pas le décalage W ;
- les formes immédiates avec préfixe réservé restent neutralisées.

La suite actuelle combine décodeur, immédiat, ALU, forwarding et pipeline. Ses
résultats et limitations sont dans `docs/verification/cf05-word-alu.md`.

### 10.4 LUI et AUIPC

`LUI` construit l'immédiat U étendu au format RV64. `AUIPC` l'ajoute au PC de
l'instruction courante. Les deux passent ensuite par les chemins normaux de
forwarding et writeback. Ils ne doivent pas créer de dépendances sur des champs
qui ne sont pas réellement des sources de registre.

---

## 11. Reconstruire les dépendances et le forwarding

### 11.1 Pourquoi le forwarding est nécessaire

Une instruction peut consommer un registre avant que le résultat de son
producteur précédent ait été écrit dans le banc de registres. Le forwarding
réutilise une valeur plus récente depuis un étage ultérieur au lieu de lire une
valeur ancienne.

Exemple conceptuel :

```text
add  x5, x1, x2   # produit x5
add  x6, x5, x3   # consomme immédiatement x5
```

Les chemins EX/MEM et MEM/WB doivent être arbitrés par âge : si deux
instructions plus anciennes écrivent la même destination, le producteur le plus
récent pertinent doit être choisi. `x0` ne doit jamais être traité comme un
producteur valide.

### 11.2 Cas load-use

Pour un chargement, la donnée mémoire n'est pas toujours disponible assez tôt
pour un consommateur immédiatement suivant. Le détecteur insère alors une
bulle. Tester les vrais consommateurs `rs1` et `rs2`, les champs d'immédiat qui
ressemblent à un registre, ainsi que `x0`.

### 11.3 Contrôles externes et annulations

Un stall global, une dépendance locale load-use et un flush ne représentent pas
la même chose. Tester les interactions plutôt que supposer qu'une propriété
locale suffit :

- un stall ne doit pas dupliquer une écriture ;
- un flush doit annuler les effets des instructions concernées ;
- une instruction plus âgée doit conserver la priorité architecturale appropriée ;
- les stores et CSR annulés ne doivent pas produire d'effet de bord.

---

## 12. Reconstruire la mémoire

### 12.1 ROM d'instructions

L'image d'instructions externe est constituée de mots 32 bits en texte HEX,
utilisés par `instruction_memory.sv`. Le paramètre `IMEM_FILE` sélectionne
l'image ; `IMEM_BASE` et `IMEM_WORDS` définissent la plage du modèle. Le PC de
reset du cœur demeure `0x80000000` : changer la base de l'image ne change pas
à lui seul le reset.

Un diagnostic de simulation sur une adresse de fetch invalide n'est pas un
trap architectural de fetch complet. Lire les limites et les conventions dans
`docs/architecture/cf04-program-loader.md`, en tenant compte du fait que ses
sections historiques sur les tailles de données précèdent les ajouts récents.

### 12.2 RAM de données

Le modèle `data_memory.sv` contient un tableau d'octets. La taille par défaut
est 4096 octets. Les chargements et stores utilisent les tailles suivantes :

| Taille | Chargements | Stockage | Alignement naturel |
|---|---|---|---|
| 1 octet | LB, LBU | SB | Toute adresse dans la plage |
| 2 octets | LH, LHU | SH | Adresse multiple de 2 |
| 4 octets | LW, LWU | SW | Adresse multiple de 4 |
| 8 octets | LD | SD | Adresse multiple de 8 |

Les chargements signés étendent le bit de signe de la valeur lue. Les formes
non signées remplissent les bits hauts avec zéro. L'accès doit tenir entièrement
dans la RAM ; l'alignement est vérifié selon la taille réelle.

### 12.3 Fautes

La classification actuelle donne la priorité à l'alignement lorsque l'adresse
est à la fois mal alignée et hors plage. Un store fautif ne doit pas modifier
la RAM. Un load fautif ne doit pas écrire son résultat dans le registre cible.
Le test doit aussi vérifier l'annulation des instructions plus jeunes et les
informations de trap, pas seulement un signal d'erreur isolé.

### 12.4 Initialisation de simulation

`MEM_INIT_FILE` transmet un fichier d'initialisation à la RAM du modèle. Ce
fichier est un artefact de simulation et ne constitue pas un protocole matériel
de chargement. Le reset inhibe certaines écritures ; il n'efface pas toute la
RAM. Un programme ou un banc doit donc établir l'état dont il dépend.

---

## 13. Reconstruire branches et sauts

### 13.1 Branches conditionnelles

Les six branches BEQ, BNE, BLT, BGE, BLTU et BGEU prennent leur décision en EX.
Les comparaisons signées et non signées doivent être distinguées. Pour une
branche prise, la cible est calculée à partir du PC de la branche et de son
immédiat ; les instructions plus jeunes sur le mauvais chemin sont annulées.

Tester les cas pris et non pris, égalité, signe, valeurs limites, dépendances et
collisions avec des événements plus âgés. Un simple contrôle de la cible ne
suffit pas à montrer que les mauvais stores ou writebacks ont été annulés.

### 13.2 JAL et JALR

JAL et JALR créent un lien correspondant au PC de leur propre instruction plus
4, sauf si la destination est `x0`. JALR utilise la base registre et son
immédiat ; seuls les encodages reconnus doivent être acceptés. Les cibles
mal alignées sont traitées par le mécanisme de faute prévu par le projet.

La suite `run_jump_pipeline.sh` reconstruit plusieurs modèles correspondant aux
programmes historiques 36 à 47. Elle est donc relativement longue.

---

## 14. Reconstruire CSR, traps et MRET

### 14.1 CSR réellement présents

Le fichier `rtl/core/csr/csr_file.sv` contient notamment :

| CSR | Adresse |
|---|---:|
| `mstatus` | `0x300` |
| `mtvec` | `0x305` |
| `mepc` | `0x341` |
| `mcause` | `0x342` |
| `mtval` | `0x343` |

Le modèle est partiel. `mtvec` est utilisé en mode direct et aligné. Les accès
aux adresses inconnues ne constituent pas une implémentation complète des
règles de privilège ou d'instruction illégale. Les détails de masquage et de
priorité sont dans le RTL et les bancs CSR.

### 14.2 Traps précis

Un trap précis doit préserver l'ordre architectural : les effets d'instructions
plus anciennes doivent être traités correctement et les instructions plus
jeunes annulées. Les scénarios existants observent notamment le PC fautif,
la cause, la valeur associée et les éventuelles écritures qui doivent être
supprimées.

Le contrôleur distingue notamment les fautes de chargement et de stockage,
ainsi que les cibles de contrôle mal alignées. Le modèle ne fournit pas encore
une gestion générale complète des instructions illégales ou des interruptions.

### 14.3 MRET

MRET est qualifié à la retraite WB. Le pipeline arbitre cet événement avec les
fautes plus jeunes et les redirections. Les tests `run_mret_collision.sh`,
`run_mret_integration.sh` et `run_mret_store.sh` ciblent ces interactions.
Le modèle est machine-only : ne pas interpréter cette validation comme une
preuve de transitions complètes entre modes M/S/U.

---

## 15. Reconstruire la chaîne assembleur

### 15.1 Source, objet et ELF

Le smoke assembleur historique se trouve dans `software/baremetal/cf04-smoke/`.
Il comprend `start.S` et `link.ld`. Le script `scripts/build_baremetal.sh` :

1. résout les outils Binutils ;
2. assemble en RV64I/LP64 ;
3. lie à l'adresse de reset avec le script de lien ;
4. conserve les informations `readelf` et le désassemblage ;
5. valide l'ELF et les instructions avec `elf_to_hex.py` ;
6. compare les octets du HEX à une extraction `objcopy` indépendante.

### 15.2 Lancer uniquement ce smoke

```bash
BUILD_ROOT="$(mktemp -d /tmp/rv64-asm.XXXXXX)"
export BUILD_ROOT
bash verification/scripts/run_baremetal_program.sh
```

Le script utilise aussi Verilator et lance les tests du filtre ELF. Examiner les
journaux du répertoire de build si une étape échoue.

### 15.3 Contrat du filtre texte seul

`elf_to_hex.py` contrôle la structure ELF, l'entrée, les segments et les
instructions implémentées avant de produire l'image. Son contrat historique
refuse les sections de données allouées et BSS. Il ne faut pas lui envoyer un
ELF arbitraire en supposant qu'il peut charger toute application Linux ou C.

---

## 16. Reconstruire le premier programme C

### 16.1 Ce que démontre le smoke

Le programme `cf05-c-smoke` utilise des variables automatiques et une fonction
séparée. Le startup initialise `sp` à `0x1000`, appelle `main`, écrit le
résultat à l'adresse RAM 0 puis le recharge. Avec la toolchain utilisée, le
résultat attendu est `42`.

Le script compile en RV64I/LP64, sans libc, avec les options freestanding et
sans relaxation, puis lie et valide l'image avant simulation. Le test observe
la pile, le retour et la signature, sans trap pendant la fenêtre simulée.

### 16.2 Commande

```bash
BUILD_ROOT="$(mktemp -d /tmp/rv64-c-smoke.XXXXXX)"
export BUILD_ROOT
bash verification/scripts/run_c_smoke.sh
```

Le répertoire produit contient l'ELF, le HEX, le désassemblage et les journaux
de compilation. Il est temporaire ; le conserver ailleurs si nécessaire.

### 16.3 Limites

Ce test ne démontre ni l'initialisation des globales, ni une libc, ni toute
l'ABI, ni toutes les options de GCC. Le test des globales utilise un autre
contrat de lien décrit à la section suivante.

---

## 17. Reconstruire les globales C

### 17.1 Problème à résoudre

Dans beaucoup d'environnements, les valeurs initiales de `.data` résident en
ROM et le startup les copie vers la RAM. Ici, les chargements de données du
cœur n'accèdent pas à la ROM d'instructions. Il serait donc incorrect de
supposer qu'un startup ordinaire peut lire directement ces initialiseurs en ROM.

Le démonstrateur choisit un préchargement de simulation : l'hôte extrait les
segments ELF et prépare séparément ROM et RAM avant de lancer le modèle.

### 17.2 Disposition

```text
ROM instructions
  0x80000000  début .text et reset
  ...
  0x80000fff  fin de la fenêtre 4 Kio

RAM données
  0x000       signature (réservée par le test)
  0x100       début des sections de données du démonstrateur
              .rodata / .data / .bss selon le script de lien
  0xc00       début de la zone réservée à la pile
  0x1000      sommet initial de pile, juste au-delà de la RAM
```

Le pointeur `sp = 0x1000` désigne le sommet initial ; les frames utilisent des
adresses inférieures dans la RAM. Le linker vérifie que les données ne
chevauchent pas la zone de pile réservée. Cette configuration n'est pas un
système de protection mémoire : c'est une convention du démonstrateur.

### 17.3 Construction et simulation

```bash
BUILD_ROOT="$(mktemp -d /tmp/rv64-c-globals.XXXXXX)"
export BUILD_ROOT
bash verification/scripts/run_c_globals.sh
```

Le script :

1. compile `main.c` avec GCC bare-metal ;
2. assemble le startup ;
3. lie avec `software/baremetal/cf05-c-globals/link.ld` ;
4. exécute les tests du convertisseur ;
5. génère `program.hex` et `data.hex` ;
6. lance le programme normal et attend la signature 42 ;
7. neutralise l'effacement `.bss` et attend la signature d'erreur 1 ;
8. corrompt un initialiseur `.data` et attend aussi la signature d'erreur 1 ;
9. restaure les images utilisées par le test.

Les contrôles négatifs sont importants : ils montrent que le programme de test
ne réussit pas simplement sans lire ou initialiser les données attendues.

### 17.4 Convertisseur séparé

`scripts/elf_to_split_hex.py` a un contrat borné : un segment texte et un
segment RAM, sections attendues, adresses dans les fenêtres du démonstrateur et
instructions admises par le filtre. La RAM non initialisée est remplie de
`0xa5`, puis le startup met `.bss` à zéro. Ce programme ne prétend pas charger
les ELF arbitraires, le TLS, le chargement dynamique ou les initialiseurs C++.

Les constantes `.rodata` sont placées en RAM. Il n'existe pas ici de protection
matérielle empêchant leur écriture.

---

## 18. Reconstruire la comparaison de traces

### 18.1 État actuel

La suite CF-06 est non commitée à la date du bilan. Elle comprend :

```text
verification/integration/tb_retirement_trace.cpp
verification/reference/compare_retirement.py
verification/scripts/run_retirement_trace.sh
verification/unit/retirement_trace/test_compare.py
docs/verification/cf06-retirement-trace.md
```

Vérifier la présence de tous ces fichiers après restauration.

### 18.2 Observer la retraite

Le banc Verilator observe les sorties existantes du pipeline et certains
signaux internes rendus accessibles par `--public-flat-rw`. À WB, il enregistre
le PC, l'instruction et l'écriture de registre éventuelle. Les accès observés
en MEM sont mis en file, puis associés à leur instruction à WB dans les
scénarios sans trap du test.

La trace enregistrée contient neuf champs :

```text
PC instruction write_enable rd valeur_registre type_memoire taille adresse valeur_memoire
```

Les champs sont imprimés en hexadécimal. Le type mémoire est `0` pour aucun
accès, `1` pour une lecture et `2` pour une écriture. Les champs sans effet
sont mis à zéro. Le test s'arrête à la première retraite de l'instruction
située au symbole `done`.

### 18.3 État initial

Le banc initialise explicitement les 31 registres GPR modifiables à zéro dans
le modèle de simulation pour avoir le même état initial que l'interpréteur.
Cela **ne change pas le RTL** et ne signifie pas que le matériel remet ses
registres généraux à zéro. Les images RAM des programmes sont également
fournies explicitement.

### 18.4 Modèle Python limité

`compare_retirement.py` est un interpréteur séquentiel distinct du RTL. Il
lit les images, exécute les instructions dont ces deux programmes ont besoin,
puis compare chaque événement observé. Il rejette les instructions non prises
en charge, les fautes mémoire inattendues, les divergences et les traces
tronquées.

Il ne faut pas le décrire comme Spike ni comme un modèle de conformité complet.
Il ne couvre pas actuellement les traps, CSR, MRET, les interruptions ou les
contrôles externes stall/flush. Il peut partager des erreurs conceptuelles avec
le RTL ; c'est pourquoi une comparaison future à un modèle tiers reste utile.

### 18.5 Exécuter

```bash
BUILD_ROOT="$(mktemp -d /tmp/rv64-trace.XXXXXX)"
export BUILD_ROOT
bash verification/scripts/run_retirement_trace.sh
```

La suite prépare d'abord le programme C avec globales, lance la trace et la
comparaison, puis corrompt certains champs de trace pour vérifier que le
comparateur refuse les divergences. Elle génère ensuite un programme assembleur
et compare sa trace avec le même modèle.

Dans la dernière campagne relevée : 105 retraites C et 14 retraites assembleur
ont été comparées. Ces nombres sont des résultats pour ces fixtures et ces
outils, pas des garanties pour tout programme.

---

## 19. Exécuter les suites ciblées

Toutes les commandes ci-dessous supposent le répertoire racine et les outils
résolus. Un `BUILD_ROOT` temporaire distinct évite de mélanger les journaux.

### 19.1 Opérations immédiates

```bash
BUILD_ROOT="$(mktemp -d /tmp/rv64-immediate.XXXXXX)" \
  bash verification/scripts/run_immediate_alu.sh
```

### 19.2 LUI et AUIPC

```bash
BUILD_ROOT="$(mktemp -d /tmp/rv64-upper.XXXXXX)" \
  bash verification/scripts/run_upper_immediates.sh
```

### 19.3 Opérations W

```bash
BUILD_ROOT="$(mktemp -d /tmp/rv64-word.XXXXXX)" \
  bash verification/scripts/run_word_alu.sh
```

### 19.4 Mémoire 32 bits et tailles étroites

```bash
BUILD_ROOT="$(mktemp -d /tmp/rv64-word-mem.XXXXXX)" \
  bash verification/scripts/run_word_memory.sh

BUILD_ROOT="$(mktemp -d /tmp/rv64-narrow-mem.XXXXXX)" \
  bash verification/scripts/run_narrow_memory.sh
```

### 19.5 Traps mémoire et MRET

```bash
BUILD_ROOT="$(mktemp -d /tmp/rv64-traps.XXXXXX)" \
  bash verification/scripts/run_memory_traps.sh

BUILD_ROOT="$(mktemp -d /tmp/rv64-mret.XXXXXX)" \
  bash verification/scripts/run_mret_integration.sh
```

Les scripts n'emploient pas tous le même nom de variable de build interne :
consulter le script concerné avant d'automatiser la conservation des artefacts.
La régression complète passe `BUILD_ROOT`, `BUILD_DIR` et `BASE_BUILD_DIR` pour
couvrir les conventions existantes.

### 19.6 Inventaire GCC

```bash
BUILD_ROOT="$(mktemp -d /tmp/rv64-inventory.XXXXXX)" \
  bash verification/scripts/run_cf05_inventory.sh
```

Ce script étudie les instructions émises par GCC et produit des rapports. Il
ne signifie pas que les sondes C de l'inventaire ont toutes été exécutées sur
le RTL. Les essais de lien refusés et les helpers non liés font partie des
résultats de l'étude, pas de la preuve d'un runtime complet.

### 19.7 Traces et programmes C

```bash
BUILD_ROOT="$(mktemp -d /tmp/rv64-c-test.XXXXXX)" \
  bash verification/scripts/run_c_smoke.sh

BUILD_ROOT="$(mktemp -d /tmp/rv64-globals-test.XXXXXX)" \
  bash verification/scripts/run_c_globals.sh

BUILD_ROOT="$(mktemp -d /tmp/rv64-reference-test.XXXXXX)" \
  bash verification/scripts/run_retirement_trace.sh
```

La dernière commande exige les fichiers CF-06 non commités au moment du bilan.

---

## 20. Comprendre la CI

Le workflow `.github/workflows/rtl-ci.yml` prévoit :

1. un checkout du dépôt ;
2. l'installation des dépendances sur le runner Ubuntu ;
3. la construction de Verilator 5.040 ;
4. l'enregistrement des versions ;
5. l'exécution du runner de régression depuis un snapshot ;
6. la vérification que le checkout CI est resté propre ;
7. la conservation des journaux, manifestes, résumé et rapports d'inventaire.

Les déclencheurs déclarés sont les pushes de `main` et de
`feat/rv64-program-loader`, les pull requests vers `main` et le lancement
manuel. La présence de ce workflow ne prouve pas qu'il a été lancé ni qu'il a
réussi pour un commit donné. Vérifier le SHA exact et le résultat de l'exécution
sur le serveur. Les fichiers locaux non commités ne sont pas présents dans le
checkout CI d'un commit publié.

Une validation locale et une CI distante sont deux observations distinctes.
Une CI verte sur un commit antérieur ne valide pas automatiquement des
modifications ajoutées après ce commit.

---

## 21. Diagnostic des erreurs fréquentes

### 21.1 `Full regression requires Verilator >=5`

Cause possible : le shell trouve Verilator 4.038 en premier dans `PATH`.

Vérifier :

```bash
command -v verilator
verilator --version
printf 'VERILATOR=%s\n' "${VERILATOR:-<non defini>}"
```

Sélectionner une installation Verilator 5 valide via `VERILATOR`, puis
relancer dans un nouveau répertoire de validation. Ne pas déclarer la
régression réussie si le lanceur s'est arrêté avant les suites.

### 21.2 `Missing ... riscv64-unknown-elf-as`

Cause possible : Binutils absent ou préfixe incorrect. Vérifier que
`${RISCV_PREFIX}as`, `${RISCV_PREFIX}ld`, `${RISCV_PREFIX}objcopy`,
`${RISCV_PREFIX}objdump` et `${RISCV_PREFIX}readelf` sont exécutables.

Si les outils vivent dans `.tools/`, se souvenir que le snapshot propre les
exclut ; utiliser un préfixe absolu vers la copie originale.

### 21.3 `GCC target/as/ld do not match`

Lire les chemins sélectionnés et rapportés par le diagnostic. GCC peut appeler
un autre assembleur ou linker que ceux demandés. Corriger `RISCV_GCC` et
`RISCV_PREFIX` ; ne pas supprimer le contrôle d'identité pour masquer l'erreur.

### 21.4 `unsupported instruction` pendant ELF → HEX

Le convertisseur vérifie les instructions réellement liées, pas seulement les
options données à GCC. Consulter le désassemblage produit par `objdump` et
l'instruction à l'adresse signalée. Elle peut être hors du sous-ensemble accepté,
être un encodage réservé ou résulter d'une configuration de toolchain différente.
Ne pas ajouter aveuglément l'instruction au filtre : vérifier d'abord que le RTL
l'implémente et que les tests couvrent son comportement.

### 21.5 Erreur de sections `.data`, `.rodata` ou `.bss`

Le convertisseur historique `elf_to_hex.py` accepte le contrat texte seul. Pour
le démonstrateur de globales, utiliser `elf_to_split_hex.py` et son linker
spécifique. Ce second convertisseur reste borné et ne prend pas tous les ELF.

### 21.6 Signature C différente de 42

Examiner dans cet ordre :

1. le code de retour et les journaux de compilation/lien ;
2. le désassemblage et les instructions acceptées ;
3. les fichiers ROM et RAM réellement passés à Verilator ;
4. la pile initiale et les adresses du linker ;
5. les initialiseurs `.data`/`.rodata` et le contenu initial de `.bss` ;
6. les signaux de trap, writeback et mémoire du banc ;
7. les contrôles négatifs attendus.

Une valeur de `1` est attendue pour les contrôles négatifs du démonstrateur de
globales, mais pas pour son exécution normale.

### 21.7 Divergence de trace

Le comparateur affiche le numéro de retraite, l'événement RTL et l'événement
attendu. Vérifier d'abord que les deux modèles utilisent le même ROM, la même
RAM et le même état initial des registres. Puis examiner le PC précédent,
l'instruction, les dépendances, le type d'accès, la taille et la valeur.

Le modèle est volontairement limité : une erreur `unsupported instruction`
peut signifier que le programme dépasse son périmètre, pas nécessairement que
le RTL est erroné. Les traps et CSR ne sont pas couverts par cette comparaison.

### 21.8 Compilation Verilator échouée

Lire le journal principal de la suite, puis le `*-build.log` indiqué par son
script. Distinguer : erreur SystemVerilog, erreur du banc C++, outil manquant,
disque plein, mémoire insuffisante ou incompatibilité de version. L'absence
d'un exécutable de simulation ne signifie pas qu'un test fonctionnel a échoué :
il peut ne jamais avoir démarré.

### 21.9 Ancien banc load-invalid en échec

Les deux bancs catalogués dans `verification/historical/README.md` expriment
l'ancienne attente de poursuite après une faute. Ils ne font pas partie de la
régression active ; ne pas les compter comme tests actuels réussis ni modifier
le cœur simplement pour restaurer cette ancienne attente sans décision
architecturale explicite.

### 21.10 SSH ou GitHub inaccessible

`Permission denied (publickey)` signifie que l'authentification SSH n'a pas
abouti. Vérifier sa clé, son agent et les droits du compte avec les procédures
de l'environnement. Un problème d'accès réseau ou de clé ne démontre ni succès
ni échec de la CI. Ne jamais forcer une branche distante pour contourner une
histoire divergente sans comprendre et autoriser explicitement l'opération.

---

## 22. Ordre proposé pour repartir de zéro

Cette section est un parcours pédagogique de reconstruction. Chaque étape doit
être accompagnée de sa propre validation avant de dépendre de la suivante.

### Étape A — Établir un socle reproductible

1. Choisir les versions d'outils et noter leurs sorties `--version`.
2. Préparer une arborescence séparant RTL, programmes et vérification.
3. Définir la convention de build et les répertoires d'artefacts temporaires.
4. Écrire un premier test Verilator minimal qui échoue correctement en cas
   de résultat inattendu.
5. Ajouter un runner qui conserve les codes de sortie et les journaux.

Livrable attendu : un environnement où un résultat est reproductible et où un
échec de compilation ne peut pas être confondu avec un test passé.

### Étape B — Construire les composants combinatoires

1. Définir les types ALU et les opérations de base.
2. Écrire l'ALU et comparer ses résultats à des oracles de test indépendants.
3. Écrire le décodeur avec des valeurs par défaut sans effet de bord.
4. Générer les immédiats et vérifier les extensions de signe.
5. Tester les encodages reconnus et des encodages réservés.

Livrable attendu : des modules séparés, testés sans pipeline.

### Étape C — Ajouter l'état architectural minimal

1. Créer le banc de 32 indices GPR, avec `x0` toujours nul.
2. Définir explicitement ce que reset initialise et ce qu'il n'initialise pas.
3. Tester lecture, écriture, priorité et bypass éventuel.
4. Assembler le petit datapath pédagogique et vérifier son contrat limité.

Livrable attendu : un sous-ensemble de calcul testable sans prétendre qu'il
s'agit déjà du processeur complet.

### Étape D — Construire les étages et registres de pipeline

1. Créer PC et fetch, puis IF/ID.
2. Ajouter ID, ID/EX et EX.
3. Ajouter EX/MEM, la mémoire et MEM/WB.
4. Ajouter le writeback et les signaux de validité.
5. Tester reset, stall et flush pour chaque registre d'étage.
6. Vérifier l'ordre des effets sur de courts programmes intégrés.

Livrable attendu : un cœur en ordre qui exécute les premières instructions sans
hazard non résolu.

### Étape E — Résoudre les dépendances

1. Détecter les vraies sources utilisées par chaque instruction.
2. Ajouter le forwarding et sa priorité par âge.
3. Interdire les dépendances artificielles sur `x0` ou des champs immédiats.
4. Ajouter la bulle load-use.
5. Tester les cas de collision, stall et annulation.

Livrable attendu : des programmes avec dépendances immédiates donnent les mêmes
résultats qu'un modèle séquentiel pour les cas couverts.

### Étape F — Ajouter mémoire et contrôle de flux

1. Commencer par LD/SD et une RAM octets avec alignement et bornes.
2. Ajouter branches, JAL et JALR, avec flush des mauvais chemins.
3. Ajouter les traps précis pour les fautes implémentées.
4. Tester les interactions entre fautes plus âgées et opérations plus jeunes.
5. Étendre ensuite les tailles mémoire et les extensions signées/non signées.

Livrable attendu : les effets mémoire observés et les traps dirigés
correspondent aux scénarios spécifiés.

### Étape G — Ajouter CSR et MRET

1. Définir le sous-ensemble machine effectivement implémenté.
2. Implémenter lecture, écriture et masques des CSR retenus.
3. Définir la priorité d'une écriture CSR plus âgée et d'un trap plus jeune.
4. Ajouter MRET et son arbitrage par âge.
5. Vérifier que les fonctions non implémentées ne sont pas revendiquées.

Livrable attendu : les scénarios CSR/MRET et collisions documentés passent.

### Étape H — Exécuter des programmes externes

1. Ajouter une ROM HEX paramétrable, sans supprimer les programmes historiques.
2. Construire un ELF assembleur simple et vérifier son placement.
3. Valider les instructions et produire une image HEX bornée.
4. Exécuter le programme et observer une signature mémoire.
5. Ajouter les tests négatifs d'ELF mal formés et d'instructions non admises.

Livrable attendu : la chaîne hôte → image → pipeline est reproductible.

### Étape I — Introduire C progressivement

1. Inspecter ce que le compilateur émet pour le sous-ensemble cible.
2. Ajouter les instructions manquantes par lots avec tests dédiés.
3. Initialiser une pile alignée et exécuter un petit C sans globales.
4. Définir explicitement le mapping des globales et l'origine des initialiseurs.
5. Vérifier `.data`, `.rodata`, `.bss` avec des contrôles négatifs.
6. Documenter séparément les limites du préchargement de simulation.

Livrable attendu : deux programmes C dirigés reproductibles, sans prétendre à
une libc ou à un démarrage autonome complet.

### Étape J — Comparer les retraites

1. Définir un format de trace et un état initial partagé.
2. Observer les instructions valides et leurs écritures de registre.
3. Associer les accès mémoire à la bonne instruction sans dupliquer les effets.
4. Comparer sur des programmes connus à un modèle séquentiel.
5. Vérifier que des traces corrompues ou tronquées sont rejetées.
6. Étendre ensuite à un modèle tiers et aux événements non couverts.

Livrable attendu : une comparaison dont le périmètre et les exclusions sont
explicites, et non une revendication prématurée de conformité.

### Étape K — Évoluer vers le SoC cible

La suite dépendra de décisions d'architecture non encore validées : interface
mémoire arbitrable, synchronisation entre cœurs, caches ou mémoire partagée,
interconnexion, périphériques, accélération, FPGA et environnement logiciel.
Un multicœur à mémoire partagée sans caches ne nécessite pas automatiquement un
protocole MESI, mais il nécessite des règles de visibilité et de synchronisation.

---

## 23. Limites et critères de reprise

### 23.1 Ce qui est localement démontré

- Des simulations dirigées de modules et du pipeline passent dans les limites
  des bancs actifs et de leurs fixtures.
- Les programmes assembleur et C documentés produisent leurs signatures.
- Le démonstrateur C avec globales fonctionne avec préchargement RAM de
  simulation et effacement `.bss`.
- Deux programmes donnent des traces cohérentes avec un interpréteur Python
  limité, sur les champs comparés.
- Une campagne locale de 36 suites a été enregistrée avec 0 échec pour le
  snapshot identifié dans le bilan.

### 23.2 Ce qui n'est pas démontré

- La conformité complète RV64I ou RV64GC.
- Les extensions M, A, F, D ou C, les modes S/U ou Sv39.
- Un trap général d'instruction illégale, des interruptions ou une MMU.
- Une trace complète de traps/CSR/MRET ou une comparaison Spike.
- Une libc, un système d'exploitation ou Linux SMP.
- Un chargement autonome des données après reset matériel.
- La synthèse, le placement-routage, le timing ou le fonctionnement FPGA.
- Un SoC multicœur, des caches, la cohérence, un DMA ou un accélérateur intégré.
- La réussite CI distante de changements qui n'ont pas été publiés.

### 23.3 Critères avant un nouveau jalon

Avant de présenter un lot comme terminé :

1. identifier les fichiers sources et l'état Git exact ;
2. expliquer le contrat matériel ou logiciel modifié ;
3. ajouter des tests qui peuvent détecter les erreurs pertinentes ;
4. exécuter les tests ciblés et la régression adaptée ;
5. conserver code de retour, versions, manifeste et journaux ;
6. documenter les limites ;
7. distinguer clairement validation locale, commit, push et CI distante.

Une suite passée démontre les propriétés que ses stimuli et assertions
observent, dans la configuration utilisée. Elle ne démontre pas toutes les
exécutions possibles.

---

## 24. Glossaire et références internes

### 24.1 Glossaire

- **ABI** : convention d'interface binaire ; elle précise par exemple l'usage
  des registres, la pile et les conventions d'appel.
- **BSS** : zone de données statiques qui doit être initialisée à zéro avant
  l'exécution du programme C.
- **CSR** : registre de contrôle et d'état de l'architecture RISC-V.
- **ELF** : format de fichier objet/exécutable utilisé par la chaîne d'outils.
- **Fixture** : entrée ou programme préparé pour un test.
- **Forwarding** : transmission d'un résultat d'un étage vers un consommateur
  sans attendre l'écriture normale dans le banc de registres.
- **Freestanding** : environnement C sans supposer une bibliothèque et un
  système d'exploitation hébergés complets.
- **GPR** : registre entier général.
- **Hazard** : dépendance ou conflit qui nécessite un traitement particulier
  pour conserver le comportement architectural.
- **HEX** : ici, fichier texte d'initialisation de mémoire pour la simulation.
- **ISA** : ensemble d'instructions et règles architecturales du processeur.
- **LD/SD** : chargement/stockage d'un double mot de 64 bits.
- **LW/SW** : chargement/stockage d'un mot de 32 bits ; LW signe son résultat.
- **MEM/WB** : registre entre l'étage mémoire et l'étage writeback.
- **RTL** : description matérielle au niveau des registres et transferts.
- **Snapshot** : copie figée des sources utilisées pour une validation.
- **Trap** : transfert de contrôle vers un gestionnaire à la suite d'un événement
  architectural pris en charge.
- **WB** : writeback, étape où un résultat peut être écrit dans un registre.

### 24.2 Documents du dépôt à lire avec leur contexte historique

- [Bilan local](BILAN_LOCAL_2026-11-18.md).
- [Journal d'avancement](PROJECT_PROGRESS.md).
- [Spécification cible du SoC](architecture/system-spec-v0.1.md).
- [Architecture du cœur](architecture/core-microarchitecture-v0.1.md).
- [Vue d'architecture](architecture/ARCHITECTURE_OVERVIEW.md) : certaines
  tables décrivent des jalons plus anciens ; comparer avec le RTL actuel.
- [Chargeur de programmes CF-04](architecture/cf04-program-loader.md).
- [Étude historique GCC et ISA](architecture/cf05-c-toolchain.md).
- [Opérations W](architecture/cf05-word-alu.md).
- [Mémoire LW/SW](architecture/cf05-word-memory.md).
- [Tailles mémoire restantes](architecture/cf05-narrow-memory.md).
- [Démarrage C avec globales](architecture/cf05-c-globals.md).
- [Vérification du smoke C](verification/cf05-c-smoke.md).
- [Vérification des globales](verification/cf05-c-globals.md).
- [Trace de retraite](verification/cf06-retirement-trace.md), non commitée à
  la date du bilan.
- [Bancs historiques exclus](../verification/historical/README.md).

### 24.3 Comment actualiser ce guide

Après un jalon, relever l'état Git et les outils, identifier le manifeste de
validation, puis modifier les sections concernées. Conserver les résultats
historiques avec leur date et leur contexte plutôt que remplacer une ancienne
preuve par un résultat plus récent sans explication. Vérifier tous les liens
et les commandes contre les fichiers existants avant de committer le guide.
