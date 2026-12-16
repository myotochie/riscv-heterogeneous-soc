# Relecture — p0-07-gcc

## En une phrase

Ce lot n'ajoute rien au processeur : il choisit la future chaîne de
compilation (GCC 16.1 / Binutils 2.47, archive riscv-collab) et mesure ce
qu'elle casse dans la régression, sans changer la chaîne utilisée.

## Ordre de lecture conseillé

1. `docs/decisions/chaine-gcc.md` : problème, options, décision, conséquences.
   C'est le cœur du lot ; le statut reste « proposé » jusqu'à ton accord.
2. `docs/verification/preuves/2026-12-16-essai-gcc16.md` : commandes,
   tableau des résultats, cause de l'unique échec.
3. `verification/unit/elf_to_hex/tb_elf_to_hex.py` lignes 23–35 : l'hypothèse
   « premier en-tête de programme = code » (ligne 27), non modifiée.
4. `docs/JOURNAL_MODIFICATIONS.md` : entrée p0-07.

## Ce qui a changé dans le pipeline

Rien. Seul `docs/` est modifié. Ce qui change pour la chaîne de compilation :

```text
aujourd'hui (local + CI) : GCC 10.2.0 / Binutils 2.35.1  (paquets Ubuntu 22.04)
mesurée dans ce lot      : GCC 16.1.0 / Binutils 2.47    (riscv-collab 2026.12.08)
                           via RISCV_PREFIX / RISCV_GCC, aucun script modifié
```

## Points délicats

- **L'échec ne vient pas du chargeur.** `scripts/elf_to_hex.py` ignore les
  segments qui ne sont pas `PT_LOAD`, ce qui est correct : le segment
  `RISCV_ATTRIBUTES` n'occupe pas de mémoire (`MemSiz` = 0). Le test modifie
  le mauvais segment et attend une erreur qui n'a pas lieu d'être.
- **Les deux exécutions portent sur la même source** (empreinte `3f01e504…`
  dans les deux `manifest.json`) : seule la chaîne diffère.
- **Pas de multilib.** Sans effet aujourd'hui (programmes compilés avec `-c`,
  liés par `ld` sans libgcc). À traiter en phase 4.
- **Verilator.** Le lanceur exige `VERILATOR=/opt/verilator-modern/bin/verilator` ;
  sans cette variable, il trouve la 4.038 du système et refuse de démarrer
  (constaté au premier lancement de ce lot).

## Choix faits dans ce lot

- [Chaîne GCC : option B, mesure seulement](../decisions/chaine-gcc.md),
  validé par Donald à l'étape A ; statut de l'ADR à passer en « accepté ».
- Variante newlib (et non picolibc) de l'archive : la libc n'est pas utilisée
  aujourd'hui ; le choix newlib/picolibc reste ouvert pour la phase 4.

## Tests

- Régression complète, vérifiée dans cette session, `JOBS=4`, deux fois :
  GCC 10 36/36 PASS (26 min 40 s) ; GCC 16 35/36 (22 min 36 s).
- Aucun test modifié. La correction de `tb_elf_to_hex.py` est reportée au lot
  du changement effectif, avec ton accord.
- Non testé : la chaîne en CI (lot du changement effectif).

## Questions de compréhension

1. Pourquoi le test `test_real_elf_golden_words` passe-t-il avec GCC 16 alors
   que les tests de corruption échouent ?
2. Pourquoi `-march=rv64i` suffisait-il pour `csrr` avec Binutils 2.35, et plus
   avec Binutils 2.38 et suivants ?
3. Dans quel cas précis l'absence de multilib produirait-elle un programme que
   notre cœur ne sait pas exécuter ?
4. Que faudrait-il noter dans une preuve pour qu'un tiers retrouve exactement
   cette archive dans deux ans ?

## Hors périmètre

- `tb_elf_to_hex.py` devrait chercher le premier `PT_LOAD` plutôt que le premier
  en-tête : fragile dès qu'un éditeur de liens ajoute un segment.
- `verilator_env.sh` prend `verilator` du `PATH` (4.038 ici) : la variable
  `VERILATOR` doit toujours être fixée à la main sur ce PC.
- Archiver une copie de l'archive (540 Mo) avec les preuves, au cas où la
  version `2026.12.08` disparaîtrait de GitHub : à décider.
