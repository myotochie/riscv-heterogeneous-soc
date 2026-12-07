# Architecture réelle du processeur et trajectoire SoC

## État vérifié

Le dépôt contient un cœur RV64 expérimental cinq étages, mono-issue et en ordre.
Le top de simulation courant est `rv64_pipeline`. Il ne s'agit pas encore du
SoC RV64GC quatre cœurs de la spécification cible. Les documents v0.1 restent
des spécifications d'intention/historiques et ne remplacent pas cet inventaire.
Le journal [PROJECT_PROGRESS](../PROJECT_PROGRESS.md) associe travaux et preuves.

```mermaid
flowchart LR
    PC[PC 64 bits] --> ROM[ROM intégrée ou image HEX externe]
    ROM --> IFID[IF/ID]
    IFID --> ID[Décodeur + banc GPR + immédiats]
    ID --> IDEX[ID/EX]
    IDEX --> EX[ALU / branches / sauts / calcul CSR]
    EX --> EXMEM[EX/MEM]
    EXMEM --> MEM[RAM données et exceptions]
    MEM --> MEMWB[MEM/WB]
    MEMWB --> WB[Writeback GPR / commit CSR / MRET]
    WB --> ID
    WB --> EX
    EXMEM --> EX
    EX --> PC
    MEM --> PC
    WB --> PC
```

## Sous-ensemble ISA présent

49 des 52 formes de base de RV64I (inventaire relancé le 2026-12-07).

| Famille | Implémentation observée | Limites |
|---|---|---|
| Registre-registre | ADD, SUB, SLL, SLT, SLTU, XOR, SRL, SRA, OR, AND | Pas d'extension M |
| Immédiate 64 bits | ADDI, SLTI, SLTIU, XORI, ORI, ANDI, SLLI, SRLI, SRAI | Shifts 0–63, préfixes réservés neutralisés |
| Mots 32 bits (W) | ADDIW, SLLIW, SRLIW, SRAIW, ADDW, SUBW, SLLW, SRLW, SRAW | Résultat 32 bits étendu en signe à 64 bits |
| Hauts immédiats | LUI, AUIPC | Calcul EX, signe RV64, PC propre |
| Loads | LB, LBU, LH, LHU, LW, LWU, LD | Alignement naturel exigé, sinon trap |
| Stores | SB, SH, SW, SD | Alignement naturel exigé, sinon trap |
| Branches | BEQ, BNE, BLT, BGE, BLTU, BGEU | Résolution EX, pas de prédiction |
| Sauts | JAL, JALR funct3=000 | CF-03 intégré dans main, CI réussie |
| CSR | CSRRW/RS/RC et formes immédiates | Ensemble machine limité, contrôles de conformité incomplets |
| Retour | MRET | Machine-only, pas de changement effectif vers S/U |
| Autres | NOP = ADDI x0,x0,0 | FENCE, ECALL et EBREAK absents (neutralisés, sans trap) |

Cette table n'est pas une déclaration de conformité RV64I. Le compilateur ne
peut pas déduire ce sous-ensemble personnalisé du seul drapeau -march=rv64i.

## État et mémoire

- Reset PC : `0x0000000080000000`, puis pas séquentiel de quatre octets.
- 32 indices GPR ; x0 câblé à zéro, x1–x31 sans remise à zéro générale.
- Instruction fetch : ROM combinatoire choisie par PROGRAM_ID, NOP par défaut.
  CF-04.1/2 ajoutent IMEM_FILE pour une image externe dense de mots 32 bits ;
  contrôles de fichiers et d’adresses en simulation, sans trap de fetch.
  Le paramètre RAW_TEST_PROGRAM conserve la compatibilité des premiers tests.
- Données : 4 096 octets aux adresses basses, little-endian, accès de
  1, 2, 4 ou 8 octets alignés sur leur taille.
  Lecture combinatoire et écriture au front ; INIT_FILE est un paramètre de
  simulation optionnel. Reset empêche l'écriture, sans effacer toute la RAM.
- Pas de cache, TLB, MMU, bus externe, interruptions, DMA ou interface MMIO
  générale dans le top actuel. Chargement HEX d’instructions en simulation ; pas
  de chargement ELF/BIN par le processeur.

## Contrôle et précision

Les instructions emportent leur PC et leur validité. Les RAW sont résolus par
EX/MEM, MEM/WB ou le bypass WB/ID du banc. Une dépendance immédiate load→consommateur
insère une bulle. Le stall global et le load-use local ne sont pas synonymes.

Les branches/sauts pris en EX purgent les deux slots plus jeunes. Le lien d'un
saut est le PC de ce saut +4, transporté dans le résultat GPR ordinaire. Les
cibles finales désalignées sont mémorisées en EX/MEM et prises en faute MEM.
Les accès données fautifs distinguent désalignement et dépassement de plage.
Un MRET en WB prime sur les fautes MEM et sur les transferts EX plus jeunes.

CSR implémentés : MSTATUS, MTVEC, MEPC, MCAUSE, MTVAL. MTVEC est direct, aligné
sur quatre ; MEPC conserve un PC aligné. MSCRATCH n'est pas implémenté. Les
adresses inconnues retournent zéro/ignorent l'écriture dans ce modèle partiel.
Les instructions illégales sont neutralisées ; elles ne provoquent pas encore
un trap général. Des flags MIE/MPIE existent, sans contrôleur d'interruptions.

## Frontière matériel / vérification

Le RTL ALU, mux et registres est structuré comme du matériel. La synthèse et
l'inférence des mémoires n'ont pas été validées dans ce livrable. Les programmes
codés dans fetch_path, les interfaces d'observation et les flags Verilator
publics sont des moyens de vérification ; ils ne constituent pas un SoC complet.

Le module `rv64_datapath` est un support pédagogique autonome sans PC/mémoire :
il accepte seulement R-type légaux et ADDI, même si le décodeur partagé connaît
d'autres instructions. Les tops fetch/decode isolés sont eux aussi des niveaux
de test, pas des alternatives architecturalement équivalentes au processeur.

`mem_wb_valid` observe un slot, pas tous les effets architecturaux au commit.
La trace de retraite CF-06 corrèle déjà les écritures GPR et les accès mémoire,
sur un sous-ensemble limité ([détails](../verification/cf06-retirement-trace.md)).
Les CSR, les exceptions et MRET restent à couvrir (phase 2 de la
[feuille de route](../FEUILLE_DE_ROUTE.md)).

## Évolution et portes de validation

Les jalons CF-03 à CF-06 sont fusionnés dans `main`. La suite est planifiée par
la [feuille de route](../FEUILLE_DE_ROUTE.md).

1. **CF-03, fait** : branches et sauts, défauts de cible
   ([architecture](cf03-jumps.md)).
2. **CF-04, fait** : image HEX externe, chaîne assembleur et conversion ELF
   effectuée sur l’hôte ([contrat et limites](cf04-program-loader.md)).
3. **CF-05, fait** : inventaire GCC ([audit](cf05-c-toolchain.md)), puis
   LUI/AUIPC, immédiats, opérations W, toutes les tailles mémoire, et petits
   programmes C freestanding ([globales C](cf05-c-globals.md)).
4. **CF-06, fait dans un périmètre limité** : trace de retraite comparée à un
   petit modèle séquentiel. La référence externe et les stimuli aléatoires
   relèvent de la phase 2.
5. **CF-07, futur** : interface mémoire arbitrable et deux cœurs simples, puis
   synchronisation définie et tests inter-cœurs avant trois/quatre cœurs.

Une mémoire partagée sans caches n'a pas besoin de MESI pour être partagée.
Elle exige néanmoins des règles d'ordre/visibilité et des primitives de
synchronisation adaptées. Une extension A ou un périphérique de synchronisation
sera une décision explicite, pas une hypothèse cachée dans les tests.

L'intégration gem5 devra définir les interfaces et le temps simulé. Un échange
fonctionnel C++ n'est pas une co-simulation cycle-précise. StreamPU pourra être
étudié sur hôte, Linux RISC-V ou environnement adapté ; son exécution bare-metal
native n'est pas démontrée. Les accélérateurs commenceront par une IP MMIO
simple et déterministe avant DMA, interruptions et algorithmes plus complexes.

## Liens d'étude

[Architecture CF-03](cf03-jumps.md) · [Implémentation](../implementation/cf03-jumps.md)
· [Vérification](../verification/cf03-jumps.md) · [Cours](../learning/cf03-jumps.md)
· [Décisions](../decisions/cf03-jumps.md).

## CF-05.2a : immédiats U

LUI/AUIPC réutilisent ADD avec zéro/PC comme opérande A et l'immédiat U signé
comme B. Le résultat passe par EX/MEM et MEM/WB pour WB et forwarding.
Aucune source registre ni redirection de contrôle n'est créée. Voir
[architecture détaillée](cf05-upper-immediates.md) et
[vérification](../verification/cf05-upper-immediates.md).
Le startup C et le placement de .data ont été traités ensuite, en simulation :
voir [globales C](cf05-c-globals.md).

## CF-05.2b : opérations immédiates

Le décodeur sélectionne les fonctions ALU déjà présentes pour les huit formes
OP-IMM restantes. Le contrôle des shifts utilise instr[31:26] pour préserver
shamt[5]. Le signe de l'immédiat I est conservé même pour SLTIU et les logiques.
Aucun changement d'ALU, d'EX ou de registres de pipeline. Le datapath pédagogique
R/ADDI conserve son contrat par un filtre explicite. À ce jalon, la matrice
comptait 31 formes présentes sur 52. Voir [architecture](cf05-immediate-alu.md) et
[vérification](../verification/cf05-immediate-alu.md). Le lot est fusionné dans
`main` (`fba48fa`).
