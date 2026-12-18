# Chaîne de compilation RISC-V : remplacer GCC 10.2 / Binutils 2.35

- Date : 2026-12-16
- Lot : p0-07-gcc
- Statut : accepté (par Donald, 2026-12-16)

## Problème

Le projet compile ses programmes de test avec GCC 10.2.0 et Binutils 2.35.1
(paquets Ubuntu 22.04, `-0ubuntu1`), en local (extraits dans `.tools/`) comme
en CI. Cette chaîne date de 2020. Elle ne connaît ni Zicond, ni Zfa, ni les
extensions de chiffrement vectoriel, ni les noms de profil `rva23*`. Les
phases 3 (RV64GC) et suivantes en auront besoin.

La phase 0 demande seulement de **prévoir** la mise à jour. Ce lot choisit
d'où viendra la nouvelle chaîne et mesure ce qu'elle casse. Il ne change pas
la chaîne utilisée par les scripts ni par la CI.

## Contraintes

- Cible `riscv64-unknown-elf` : `scripts/riscv_c_toolchain_env.sh` refuse
  toute autre cible (`gcc -dumpmachine`).
- Même chaîne, à l'octet près, en local (WSL Ubuntu 22.04) et en CI
  (`ubuntu-22.04`), pour que les preuves soient reproductibles.
- Version figée et vérifiable : somme SHA-256 notée dans les preuves.
- Bibliothèque C nécessaire en phase 4 (newlib ou picolibc, choix ouvert).
- Pas de compilation de plusieurs heures dans chaque CI.

## Options envisagées

| Option | Avantages | Inconvénients | Coût estimé |
|---|---|---|---|
| A. Paquets Ubuntu 24.04 | Même méthode qu'aujourd'hui, même cible | GCC 13 (*non vérifié*) : pas de profil `rva23` ; CI à passer sur `ubuntu-24.04` | faible |
| **B. Archive précompilée `riscv-collab/riscv-gnu-toolchain`** | GCC 16.1 et Binutils 2.47 (mesuré), même cible, newlib 4.6.0 incluse, archive identique en local et en CI | ~540 Mo à télécharger (cache CI) ; versions « nightly » datées ; **pas de multilib** (voir Conséquences) | moyen |
| C. Compilation de `riscv-gnu-toolchain` depuis un tag | Contrôle total, multilib au choix | 1 à 2 h de compilation (*estimation*) ; cache CI obligatoire | élevé |
| D. xPack `riscv-none-elf-gcc` | Versions publiées avec sommes de contrôle | Cible `riscv-none-elf`, refusée par nos scripts | moyen |

## Décision

Option B, validée par Donald à l'étape A du lot : archive
`riscv64-elf-ubuntu-22.04-gcc.tar.xz` de la version `2026.12.08`
(SHA-256 `77d7f48fdabeb47cde906da9effaa79567e92fafcea0c6e1839b98eb6802728f`).
C'est la seule option qui donne à la fois un GCC assez récent pour RVA23, la
cible attendue par nos scripts et une bibliothèque C, avec un fichier
identique en local et en CI. Ce lot ne fait que la mesurer ; le changement
effectif est un lot séparé.

## Conséquences

- **Pas de multilib.** L'archive est construite pour `rv64gc` / `lp64d`
  seulement (`gcc -print-multi-lib` ne donne que `.;`). Sans conséquence
  aujourd'hui : nos programmes C sont compilés avec `-c` et liés directement
  par `ld`, sans libgcc ni libc. En phase 4, une libc liée à un cœur sans F/D
  ou sans C exigera une chaîne multilib : il faudra alors soit l'option C,
  soit une libc compilée par nos soins. À réévaluer à l'ouverture de la phase 4.
- **Zicsr et Zifencei séparés de I.** Depuis Binutils 2.38, `-march=rv64i`
  n'accepte plus les instructions CSR ni `fence.i`. Les sources doivent écrire
  `rv64i_zicsr` (déjà le cas là où c'est nécessaire : aucune erreur
  d'assemblage dans la régression GCC 16) et, pour le lot p1-01, `_zifencei`.
- **Mesure (2026-12-16)** : 35 suites sur 36 passent avec GCC 16.1. Le seul
  échec vient de `tb_elf_to_hex.py`, qui suppose que le premier en-tête de
  programme de l'ELF est le segment de code ; Binutils 2.47 place d'abord un
  segment `RISCV_ATTRIBUTES`. Le test devra chercher le premier `PT_LOAD`,
  avec l'accord de Donald, dans le lot du changement effectif. Voir
  [la preuve](../verification/preuves/2026-12-16-essai-gcc16.md).
- **Taille.** 2,5 Go une fois extraite. Le cache de la CI devra la garder.
- **Changement effectif** : lot à ouvrir au plus tard au début de la phase 3,
  avec la modification de `rtl-ci.yml` et du guide de reconstruction.

## Références

- ISA non privilégiée 20191213 : Zicsr et Zifencei deviennent des extensions
  distinctes de I (chapitres « Zicsr » et « Zifencei », numéros à vérifier).
- RVA23 Profiles v1.0 (RISC-V International).
- Notes de version de Binutils 2.38 : `-misa-spec=20191213` par défaut.
- https://github.com/riscv-collab/riscv-gnu-toolchain, version `2026.12.08`.
  Aucun code copié : on utilise uniquement les binaires.

## Pour la soutenance

1. *Pourquoi ne pas avoir gardé GCC 10, puisque le cœur est RV64I ?* Il
   suffit pour la phase 1, mais pas pour Zicond, Zfa ou RVA23. La mesure faite
   dès la phase 0 montre ce que le changement coûtera, avant qu'il devienne
   urgent.
2. *Comment garantir que vos résultats ne dépendent pas d'une archive qui
   peut disparaître ?* Version figée, SHA-256 dans la preuve ; une copie de
   l'archive peut être archivée avec les preuves.
3. *Une archive nightly est-elle fiable ?* Elle n'est pas une version
   officielle de GCC. On la valide par la régression complète, et la
   co-simulation de la phase 2 détectera toute erreur de génération de code.
