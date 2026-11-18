# Bilan du dépôt local — 18 novembre 2026

Ce bilan décrit les fichiers observés dans le dépôt local
`/home/myodo/projects/riscv-heterogeneous-soc` lors de sa rédaction. Il ne
certifie pas l'état actuel du serveur GitHub. Les sources RTL et scripts sont
la référence pour le comportement ; les anciens documents constituent aussi un
historique et peuvent décrire des étapes précédentes.

Pour reconstruire l'environnement et relancer les validations, lire
[GUIDE_RECONSTRUCTION.md](GUIDE_RECONSTRUCTION.md).

## 1. Résumé pour décider de la suite

Le projet contient un **cœur RV64 expérimental monocœur, en ordre et à cinq
étages**, simulable avec Verilator. Il peut exécuter des programmes assembleur
externes et de petits programmes C freestanding. La RAM, les instructions
entières, les branches, les sauts, une partie des CSR machine et des traps
mémoire sont intégrés. Les tests locaux couvrent ces fonctions par des cas
dirigés et, pour deux programmes, par une comparaison à un petit interpréteur
séquentiel Python.

Ce n'est pas encore le SoC multicœur RV64GC cible : il n'y a pas de caches,
cohérence, MMU, Linux SMP, périphériques ou validation FPGA démontrés. La
comparaison de trace actuelle n'utilise pas Spike et ne couvre pas l'ensemble
ISA, les CSR, MRET, les traps ou les contrôles externes.

## 2. Git : ce qui est versionné et ce qui ne l'est pas

- Répertoire : `/home/myodo/projects/riscv-heterogeneous-soc`.
- Branche active : `feat/rv64-program-loader`.
- Dernier commit local : `a9224af`, programme C avec globales en simulation.
- La référence locale `origin/main` pointe sur `1723b25`. L'utilisateur a
  indiqué que la CI de `main` avait réussi après publication de ce lot ; l'état
  du serveur n'a pas été reconsulté dans ce bilan.
- `origin/feat/rv64-program-loader` est une référence locale plus ancienne ;
  l'indication `[ahead 4]` compare uniquement avec cette référence et ne
  prouve rien sur l'état actuel de GitHub.
- La suite de trace CF-06 est **non commitée** : elle comprend des fichiers
  non suivis dans `verification/reference`, `verification/unit/retirement_trace`,
  le banc d'intégration, son script et sa documentation. `README.md` et
  `docs/PROJECT_PROGRESS.md` contiennent aussi des modifications non commitées.
- Les documents de bilan et de reconstruction ajoutés à cette occasion sont
  eux aussi locaux tant qu'ils ne sont pas commités.
- `.tools/` est ignoré par Git. Il contient les outils croisés locaux ; un clone
  ne le récupère pas. Les sorties `.hex`, `.elf`, `.bin`, les builds et `/tmp`
  ne font pas partie d'un clone ordinaire.

**Conséquence pour la sauvegarde :** recopier seulement le commit `a9224af` ne
reconstruit pas la suite CF-06 non suivie. Sauvegarder aussi les fichiers non
suivis et les différences locales, comme indiqué dans le guide.

## 3. Architecture effectivement présente

| Élément | État observé | Limite importante |
|---|---|---|
| Pipeline | IF, ID, EX, MEM, WB ; mono-issue, en ordre | Pas une preuve de timing ou de synthèse |
| PC et fetch | PC 64 bits, reset à `0x80000000`, ROM intégrée ou HEX | Pas de trap architectural général de fetch |
| Registres | 32 indices, `x0` câblé à zéro | `x1`–`x31` ne sont pas remis à zéro globalement |
| ALU | Arithmétique/logique 64 bits et opérations W 32 bits | Pas d'extension M |
| Données | RAM 4 096 octets, little-endian ; tailles 1/2/4/8 | Lecture combinatoire, mémoire de simulation, pas de MMIO général |
| Hazards | Forwarding et bulle load-use | Les cas dirigés ne sont pas une preuve exhaustive |
| Contrôle | Six branches, JAL, JALR ; résolution EX | Pas de prédiction ; couverture dirigée |
| CSR | `mstatus`, `mtvec`, `mepc`, `mcause`, `mtval` | Implémentation machine partielle ; pas d'interruptions |
| Exceptions | Traps précis dirigés pour fautes mémoire et cibles désalignées | Pas de trap général pour instruction illégale |
| MRET | Retour et arbitrage avec événements plus jeunes | Le projet reste machine-only |
| Logiciel | Assembleur, C freestanding avec pile et globales simulées | Pas de libc ni chargeur matériel autonome |
| Trace | PC, instruction, GPR et mémoire pour deux programmes | Banc de vérification limité ; pas de modèle tiers |

Le top principal est `rtl/core/pipeline/rv64_pipeline.sv`. Le module
`rtl/core/rv64_datapath.sv` est un datapath pédagogique séparé : son contrat
est limité aux opérations registre et à ADDI ; il ne faut pas le confondre
avec le cœur pipeline complet.

## 4. Instructions : ce que signifie « 49 sur 52 »

L'inventaire `scripts/riscv_isa_inventory.py` déclare 49 formes présentes sur
52 formes de base qu'il énumère. Il s'agit d'un inventaire de formes, **pas
d'un pourcentage de conformité ou de tests**. Les formes recensées comme non
implémentées sont `FENCE`, `ECALL` et `EBREAK`. Les CSR et instructions
privilégiées sont traités séparément de ces 52 lignes.

Les familles présentes comprennent :

- registre : ADD, SUB, SLL, SLT, SLTU, XOR, SRL, SRA, OR, AND ;
- immédiats : ADDI, SLTI, SLTIU, XORI, ORI, ANDI, SLLI, SRLI, SRAI ;
- immédiats hauts : LUI, AUIPC ;
- formes 32 bits : ADDIW, SLLIW, SRLIW, SRAIW, ADDW, SUBW, SLLW, SRLW, SRAW ;
- chargements : LB, LH, LW, LD, LBU, LHU, LWU ;
- stockages : SB, SH, SW, SD ;
- branches : BEQ, BNE, BLT, BGE, BLTU, BGEU ;
- sauts : JAL, JALR.

Les encodages illégaux sont neutralisés par le décodeur dans les cas couverts,
mais le cœur ne déclenche pas encore un trap général d'instruction illégale.
Les extensions M/A/F/D/C ne sont pas revendiquées. Le chiffre 49/52 ne signifie
pas que les tests ont démontré tous les comportements de chaque instruction.

## 5. Mémoire et démarrage C

Le cœur sépare la ROM d'instructions et la RAM de données. Le PC de reset est
`0x80000000`. La RAM occupe les adresses basses sur 4 Kio et ne peut pas lire
la ROM d'instructions comme une mémoire de données. Le démonstrateur C avec
globales utilise :

| Zone | Usage dans le démonstrateur |
|---|---|
| ROM `0x80000000`–`0x80000fff` | Instructions |
| RAM `0x000` | Signature du programme |
| RAM à partir de `0x100` | `.rodata`, `.data`, `.bss` |
| RAM `0xc00`–`0xfff` | Zone réservée à la pile |
| `sp = 0x1000` | Sommet initial, aligné sur 16 octets |

Le simulateur précharge les initialiseurs `.data` et `.rodata` dans la RAM et
remplit le reste avec `0xa5`. Le startup efface `.bss`, appelle `main`, puis
stocke et relit la signature `42`. Les contrôles négatifs détectent un
initialiseur corrompu et l'absence d'effacement. `.rodata` est en RAM sans
protection matérielle d'écriture. Cette solution est un **contrat de
simulation**, pas un mécanisme de boot matériel autonome.

Deux convertisseurs ont des contrats différents : `scripts/elf_to_hex.py`
accepte le contrat historique texte seul ; `scripts/elf_to_split_hex.py` valide
le contrat du démonstrateur avec un segment texte et un segment RAM. Aucun ne
constitue un chargeur ELF général.

## 6. Vérification : preuves disponibles

La dernière campagne locale consignée pour CF-06 utilise Verilator 5.040 :
**36 suites PASS, 0 FAIL**, dont le groupe `scripts/run_unit_tests.sh` et les
35 scripts `verification/scripts/run_*.sh`. Cette campagne a été exécutée
sur un snapshot propre en parallèle avec des répertoires de build séparés.
Le lanceur officiel `scripts/run_clean_regression.sh` exécute les mêmes suites
séquentiellement ; ce n'est pas le lanceur parallèle temporaire qui a été
utilisé pour ce résultat historique.

- Manifeste : `/tmp/rv64-trace-regression/results/manifest.json`.
- Résumé : `/tmp/rv64-trace-regression/results/summary.tsv`.
- Journal de trace : `/tmp/rv64-trace-regression/results/run_retirement_trace.log`.
- Empreinte du manifeste :
  `c099d765eb3cf76db16391629598c068b36f8ef1cb15214f7d700b237d88470e`.
- Le 18 novembre 2026, les 189 fichiers de sources couverts par ce manifeste
  correspondaient aux fichiers courants. Le manifeste couvre les répertoires
  de sources sélectionnés par le lanceur ; il ne couvre pas tous les documents
  du dépôt, notamment ces nouveaux documents de bilan.
- Les chemins `/tmp` sont des preuves locales temporaires, non garanties après
  redémarrage ou nettoyage.

La trace dirigée compare 105 retraites pour le programme C avec globales et
14 pour un programme assembleur. Des mutations de PC, résultat de registre,
adresse et valeur mémoire, ainsi qu'une trace tronquée, sont rejetées. Le
modèle Python est volontairement limité aux instructions de ces programmes et
ne remplace pas un simulateur de référence tiers.

Deux anciens bancs load-invalid sont historiques et exclus des tests actifs :
ils attendent une poursuite après faute incompatible avec les traps précis
actuels. Voir [verification/historical/README.md](../verification/historical/README.md).
Ne pas compter ces deux bancs comme des tests réussis.

## 7. Environnement local relevé

| Outil | Version / emplacement observé | Rôle |
|---|---|---|
| Verilator par défaut | 4.038 | Trop ancien pour la régression complète actuelle |
| Verilator moderne | `/opt/verilator-modern/bin/verilator`, 5.040 | Version utilisée pour la régression |
| Python | 3.10.12 | Scripts, convertisseurs, modèle |
| Compilateur C++ hôte | GCC 11.4.0 | Bancs Verilator |
| GNU Make | 4.3 | Compilation des modèles |
| Binutils RISC-V | 2.35.1 dans `.tools/` | as, ld, objcopy, objdump, readelf |
| GCC RISC-V | 10.2.0 dans `.tools/` | Sondes et programmes C freestanding |

Les chemins `/opt` et `.tools` décrivent cette machine, pas une obligation
universelle. Les scripts acceptent des outils équivalents fournis explicitement.
Les runners résolvent les outils ; ils ne les installent pas automatiquement.

## 8. Points d'attention pour la reprise

1. **Sauvegarder le travail non commité** avant tout clone, changement de
   machine ou manipulation Git. Un simple `git diff` ne contient pas les
   fichiers non suivis.
2. Ne pas confondre référence Git distante locale et état actuel du serveur.
3. Certains textes de `docs/architecture/ARCHITECTURE_OVERVIEW.md` et de la
   matrice CF-05 sont historiques : ils mentionnent encore des instructions
   et tailles mémoire désormais implémentées. La matrice CF-05.1 se présente
   elle-même comme une photographie historique.
4. Le code de trace non commité dépend d'un accès interne Verilator
   `--public-flat-rw` et d'un modèle Python limité. Il n'est pas une interface
   architecturale générale stable et ne vérifie pas les événements de trap.
5. La RAM et les GPR n'ont pas de remise à zéro générale. Les tests fournissent
   explicitement l'état nécessaire ; la trace initialise ses GPR dans le banc.
6. L'environnement C globals dépend du préchargement de simulation ; la
   protection de `.rodata`, le chargement autonome, la libc et l'ABI complète
   restent à traiter.
7. Les outils dans `.tools/`, Verilator dans `/opt` et les journaux dans `/tmp`
   ne sont pas reproduits par Git.
8. La CI distante des changements non publiés n'est pas établie ici ; les
   résultats locaux ne doivent pas être présentés comme une CI GitHub.
9. Le contrôle négatif `.bss` du programme C neutralise une instruction à une
   position précise dans l'image et vérifie son encodage avant modification.
   Un changement du startup ou de l'assembleur peut nécessiter une adaptation
   du test ; un échec de cette assertion ne prouve pas à lui seul un défaut RTL.
10. Les programmes C de validation sont compilés avec les options du script,
    dont `-O0`. Ils ne constituent pas une campagne de validation de toutes
    les optimisations, conventions d'appel ou sorties possibles de GCC.

## 9. Suite technique raisonnable

Après sauvegarde et revue du travail non commité :

1. Stabiliser et committer la trace actuelle si elle convient.
2. Préparer une comparaison avec un modèle tiers tel que Spike, avec état
   initial, mapping mémoire et formats de trace explicitement identiques.
3. Ajouter progressivement les événements de traps, CSR, MRET et annulations,
   puis des scénarios dirigés et des tests différentiels plus variés.
4. Traiter séparément FENCE, ECALL, EBREAK, le trap d'instruction illégale et
   les limites du démarrage C, selon les priorités du projet.
5. Préparer ensuite une interface mémoire arbitrable et des tests multicœurs ;
   caches, cohérence, FPGA et Linux restent des jalons ultérieurs.

Cette liste est une proposition de progression, pas une affirmation que ces
éléments sont déjà validés.
