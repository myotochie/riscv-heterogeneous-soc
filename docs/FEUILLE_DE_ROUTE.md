# Feuille de route — du cœur RV64 actuel à un processeur de premier plan

Rédigée le 2026-12-02, sur `main` à `82d1d31`. À mettre à jour à chaque phase
franchie ; l'historique des interventions est dans
[JOURNAL_MODIFICATIONS](JOURNAL_MODIFICATIONS.md).

## Où on en est

Le cœur est un **pipeline RV64 monocœur en ordre à cinq étages**, simulé avec
Verilator. Il exécute 49 des 52 formes de base de RV64I (sans `FENCE`,
`ECALL`, `EBREAK`), des CSR machine partiels, MRET, des traps mémoire précis et
de petits programmes C freestanding. 36 suites de tests passent. Il n'a ni
caches, ni MMU, ni interruptions, ni extensions M/A/F/D/C, ni FPGA, ni Linux.

La cible du projet ([README](../README.md),
[spécification](architecture/system-spec-v0.1.md)) est un **SoC RV64GC à
quatre cœurs**, avec MMU Sv39, caches L1 privés, L2 partagé cohérent (MESI),
DMA, accélérateur, FPGA et Linux SMP.

## Ce que « l'un des meilleurs au monde » peut vouloir dire

Les meilleurs cœurs RISC-V actuels (XiangShan, Tenstorrent Ascalon, SiFive P
series, Ventana Veyron) sont des cœurs **hors ordre**, larges, conçus par des
équipes de dizaines à centaines d'ingénieurs. Les égaler en performance brute
n'est pas un objectif réaliste pour un projet personnel. Il faut choisir les
axes sur lesquels viser le premier rang, et les mesurer :

| Axe | Mesure | Référence de comparaison |
|---|---|---|
| Rigueur de vérification | arch-test, co-simulation, formel, couverture | CVA6, Rocket, Ibex (référence en vérification) |
| Efficacité sur FPGA | CoreMark/MHz, fmax, LUT et BRAM par cœur | CVA6, Rocket, NaxRiscv sur la même carte |
| Complétude système | Linux SMP stable, OpenSBI, profil RVA | CVA6, Rocket Chip |
| Reproductibilité et documentation | Chaque résultat refaisable depuis un clone | Peu de projets le font bien : c'est un avantage atteignable |
| Performance brute (long terme) | SPEC CPU2017, IPC | BOOM, XiangShan |

Recommandation : viser d'abord **le meilleur cœur open source en ordre sur
FPGA pour sa vérification et sa reproductibilité** (phases 0 à 7), puis
monter en performance (phases 8 à 10).

Chaque phase ci-dessous a un **critère de sortie mesurable**. Une phase n'est
franchie que lorsque sa preuve est consignée dans `docs/verification/preuves/`.

---

## Phase 0 — Hygiène du dépôt (immédiat)

- [x] Protéger `main` : CI verte obligatoire avant fusion, plus de push direct,
      y compris pour l'administrateur (2026-12-02, PR obligatoire depuis le
      2026-12-07, lot `p0-02`,
      [preuve](verification/preuves/2026-12-02-hygiene-github.md)).
- [x] Traiter la PR #1 (`feat/rv64-memory-validation`) : fermée, son correctif
      était déjà dans `main` (même preuve).
- [x] Décider du sort de `stash@{0}` (WIP CSR) : supprimé après sauvegarde du
      patch hors du dépôt ; son contenu était déjà dans `main` (même preuve).
- [x] Mettre à jour la section « Limitations » de
      [PROJECT_PROGRESS](PROJECT_PROGRESS.md), qui datait de CF-03
      (2026-12-07, lot `p0-03`,
      [preuve](verification/preuves/2026-12-07-doc-etat.md)).
- [x] Lanceur de régression parallèle officiel : `JOBS=4` (2026-12-09, lot
      `p0-05`, [preuve](verification/preuves/2026-12-09-regression-parallele.md)).
- [x] Choisir la **carte FPGA cible** : **AMD VC707**, Virtex-7 XC7VX485T
      (~303 600 LUT, 1 Go DDR3), décidé le 2026-12-02. Voir
      [la décision](decisions/fpga-cible-vc707.md).
- [x] Confirmer que le Vivado installé va jusqu'au bitstream pour la carte de
      travail monocœur, la **Nexys Video** (XC7A200T) (2026-12-07, lot `p0-04`,
      [preuve](verification/preuves/2026-12-07-vivado-composants.md)). La
      vérification du XC7VX485T est reportée en phase 7 : voir
      [la décision](decisions/fpga-monocoeur-nexys-video.md).
- [x] Mettre à jour la spécification v0.1 et le README, qui visaient encore
      une plateforme Zynq-7000 (2026-12-07, lot `p0-03`, même preuve).
- [x] Prévoir la mise à jour de la chaîne GCC 10.2 / Binutils 2.35 : elle ne
      connaît pas les extensions récentes (Zicond, Zfa, V crypto, RVA23).
      Chaîne choisie et mesurée : GCC 16.1 / Binutils 2.47, 35/36 suites
      (2026-12-16, lot `p0-07`, [décision](decisions/chaine-gcc.md),
      [preuve](verification/preuves/2026-12-16-essai-gcc16.md)). Le
      changement effectif est un lot à ouvrir au plus tard en phase 3.

**Critère de sortie :** `main` protégée, aucune branche ni stash en suspens,
Vivado confirmé pour la Nexys Video.

## Phase 1 — RV64I complet et mode machine conforme

- [ ] `FENCE`, `ECALL`, `EBREAK`, `FENCE.I` (Zifencei).
- [ ] Trap général d'instruction illégale (aujourd'hui les encodages illégaux
      sont seulement neutralisés).
- [ ] Faute d'accès au fetch, avec trap architectural.
- [ ] CSR machine complets : `misa`, `mhartid`, `mvendorid`, `marchid`,
      `mimpid`, `mscratch`, `mie`/`mip`, `mcycle`/`minstret` (Zicntr).
- [ ] Interruptions : timer et logicielles via un CLINT, `WFI`.
- [ ] Remise à zéro définie des registres au reset.

**Critère de sortie :** les tests officiels
[riscv-arch-test](https://github.com/riscv-non-isa/riscv-arch-test) (via
RISCOF) RV64I et privilégié M passent à 100 %.

## Phase 2 — Vérification de niveau industriel

À faire tôt : chaque phase suivante en profitera.

- [ ] Interface **RVFI** sur le pipeline : elle étend la trace CF-06 à toutes
      les instructions, aux traps et aux CSR.
- [ ] **Co-simulation en lockstep** contre un modèle de référence (Spike ou le
      modèle Sail officiel). Elle remplace le petit interpréteur Python de CF-06.
- [ ] **Vérification formelle** avec
      [riscv-formal](https://github.com/YosysHQ/riscv-formal) et SymbiYosys.
- [ ] **Génération aléatoire d'instructions** (riscv-dv ou équivalent), avec
      graines enregistrées dans les preuves.
- [ ] Couverture fonctionnelle et assertions SVA sur les hazards, le forwarding
      et les traps.
- [ ] Régression nocturne en CI, avec archivage automatique des preuves.

**Critère de sortie :** des millions d'instructions aléatoires en lockstep sans
divergence, riscv-formal vert, couverture mesurée et publiée.

## Phase 3 — Extensions RV64GC

Dans cet ordre : chaque extension est utile au logiciel avant la suivante.

- [ ] **M** : multiplication et division (diviseur multi-cycle, gestion des stalls).
- [ ] **A** : LR/SC et AMO (indispensable au multicœur et à Linux SMP).
- [ ] **C** : instructions compressées (fetch désaligné, décompresseur).
- [ ] **F et D** : FPU IEEE 754 (arrondis, exceptions, `fcsr`). C'est le plus
      gros bloc de cette phase.
- [ ] Zicsr, Zifencei, Zicntr complets : on a alors RV64GC (= RV64IMAFDC + Zicsr + Zifencei).

**Critère de sortie :** riscv-arch-test passe pour chaque extension, la
co-simulation couvre M/A/F/D/C, et du code compilé `-march=rv64gc` tourne.

## Phase 4 — Hiérarchie mémoire et vrai système

- [ ] Remplacer la RAM 4 Kio à lecture combinatoire par une **interface de bus
      à latence variable** (AXI4). Le pipeline doit savoir attendre.
- [ ] **Caches L1** instructions et données (taille, associativité et
      politique décidées dans un document de microarchitecture).
- [ ] Carte mémoire : boot ROM, DRAM, UART, CLINT, PLIC.
- [ ] Vrai chargeur de programme, sans préchargement par le banc de test.
- [ ] Mini-libc (newlib ou picolibc) et `printf` sur UART.

**Critère de sortie :** CoreMark et Embench tournent depuis la DRAM à travers
les caches, sans aide du banc. Premières mesures de CPI publiées.

## Phase 5 — Modes S/U et mémoire virtuelle

- [ ] Modes superviseur et utilisateur, délégation (`medeleg`, `mideleg`).
- [ ] **MMU Sv39** : TLB instructions et données, page table walker, fautes de
      page, `SFENCE.VMA`.
- [ ] PMP (protection mémoire physique), requise par OpenSBI.
- [ ] Extension Sstc ou équivalent pour le timer superviseur.

**Critère de sortie :** riscv-arch-test privilégié S/U passe, OpenSBI démarre
et Linux monocœur démarre **en simulation**. C'est très lent sous Verilator ;
la phase 6 prend le relais.

## Phase 6 — FPGA et Linux monocœur

- [ ] Synthèse sur la Nexys Video, fermeture de timing, rapport de ressources
      (LUT, BRAM et DSP **par cœur**, pour dimensionner la phase 7).
- [ ] Contrôleur DDR3 (MIG, 512 Mio), UART, carte SD ou chargement réseau.
      Garder horloges, DDR3 et broches hors du RTL du cœur, pour le portage
      sur la VC707 en phase 7.
- [ ] Chaîne de boot : boot ROM → OpenSBI → U-Boot → Linux (Buildroot).
- [ ] Tests de stabilité de longue durée (nuit entière, stress-ng).

**Critère de sortie :** un shell Linux sur la carte, stable plusieurs heures,
avec fmax, LUT, BRAM et CoreMark/MHz mesurés et comparés à CVA6 ou Rocket sur
la même carte.

## Phase 7 — Multicœur cohérent et Linux SMP

- [ ] **Avant tout :** confirmer que Vivado va jusqu'au bitstream pour le
      XC7VX485T (`fpga/toolcheck/check_part.tcl`), sur le nouveau PC. Échec
      constaté avec Vivado 2023.1 le 2026-12-07.
- [ ] Porter le SoC monocœur de la Nexys Video vers la VC707 et y refaire les
      mesures de ressources et de fmax.
- [ ] Quatre cœurs configurables (1 à 4 pour les essais).
- [ ] **L2 partagé** et cohérence **MESI** (snooping ou répertoire simple).
- [ ] Interconnexion cohérente ; NoC plus tard, comme le prévoit la spécification.
- [ ] Modèle mémoire **RVWMO** vérifié par litmus tests (outils herd / litmus).
- [ ] PLIC multi-hart, IPI, `hartid`.

Le budget de la VC707 (~303 600 LUT) rend les 4 cœurs complets réalistes ;
la mesure par cœur de la phase 6 le confirmera avant de commencer.

**Critère de sortie :** Linux SMP sur 4 cœurs sur la VC707, litmus tests conformes,
aucune corruption sous stress multi-thread prolongé.

## Phase 8 — Performance du cœur

Chaque optimisation doit être mesurée avant et après (CPI, fmax, ressources).

- [ ] Prédiction de branchement : BTB, prédicteur de direction (gshare puis
      TAGE), pile de retour (RAS).
- [ ] Pipeline plus profond (environ 7 étages, prévu par la spécification) si
      le timing le demande.
- [ ] Caches non bloquants, prefetch.
- [ ] Exécution superscalaire en ordre (dual-issue).

**Critère de sortie :** meilleur CoreMark/MHz et meilleur rapport
performance/LUT que les cœurs open source en ordre de référence sur la même
carte, avec preuves publiées.

## Phase 9 — SoC hétérogène

C'est le cœur du nom du projet : voir le dossier
« RISC-V Heterogeneous Computing » pour l'état de l'art.

- [ ] DMA AXI4 / AXI4-Stream.
- [ ] Accélérateur matériel dédié, piloté par les cœurs et cohérent ou
      synchronisé avec eux.
- [ ] Extension vectorielle **V** (ou Zve64 pour commencer) : obligatoire dans
      le profil RVA23.
- [ ] Support Linux de l'accélérateur (pilote, hwprobe pour les extensions).

**Critère de sortie :** une application de flux de données (objectif initial
du projet) accélérée de façon mesurable sous Linux.

## Phase 10 — Premier plan mondial (long terme)

- [ ] Conformité au profil **RVA23** (V, H hyperviseur, extensions associées) :
      c'est la base commune des processeurs applicatifs modernes.
- [ ] Cœur **hors ordre** : c'est le seul chemin vers la performance des
      meilleurs cœurs.
- [ ] Tape-out sur une navette open source (PDK SkyWater 130, GF180 ou IHP
      SG13G2).
- [ ] Publication des résultats (article, comparaison chiffrée) et ouverture
      à des contributeurs.

---

## Ordre et dépendances

```mermaid
flowchart LR
  P0[0 Hygiène] --> P1[1 RV64I + mode M]
  P1 --> P2[2 Vérification industrielle]
  P2 --> P3[3 RV64GC]
  P3 --> P4[4 Caches et bus]
  P4 --> P5[5 S/U + MMU Sv39]
  P5 --> P6[6 FPGA + Linux]
  P6 --> P7[7 Multicœur SMP]
  P7 --> P8[8 Performance]
  P7 --> P9[9 Hétérogène]
  P8 --> P10[10 RVA23, hors ordre, silicium]
  P9 --> P10
```

Les phases 1 et 2 peuvent avancer ensemble. Les phases 8 et 9 sont
indépendantes l'une de l'autre. Les plus gros blocs de conception sont la FPU
(phase 3), la MMU (phase 5), la cohérence (phase 7) et le cœur hors ordre
(phase 10).
