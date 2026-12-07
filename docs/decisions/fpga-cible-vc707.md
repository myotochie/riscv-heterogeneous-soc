# Carte FPGA cible : AMD VC707 (Virtex-7 XC7VX485T)

- Date : 2026-12-02
- Lot : avant découpage en lots (mise au format ADR dans `p0-01`)
- Statut : accepté (par Donald, 2026-12-02) ; précisé le 2026-12-07 : la VC707
  est la cible du **multicœur**, le monocœur se fait sur la
  [Nexys Video](fpga-monocoeur-nexys-video.md)

## Problème

Il faut fixer la carte FPGA cible avant de concevoir les caches, la MMU et le
multicœur : elle fixe le budget de ressources (LUT, BRAM, DSP) et les
périphériques disponibles pour démarrer Linux. La
[spécification v0.1](../architecture/system-spec-v0.1.md) et le
[README](../../README.md) visaient « une plateforme de classe Zynq-7000 ».

## Contraintes

- Cible finale du projet : 4 cœurs RV64GC avec MMU Sv39, FPU, caches L1
  privés, L2 partagé cohérent (MESI), DMA et un accélérateur
  ([feuille de route](../FEUILLE_DE_ROUTE.md), phases 6, 7 et 9).
- Linux demande au moins quelques centaines de Mo de DRAM, une console série
  et un support de stockage ou un accès réseau.
- Cartes disponibles pour Donald : VC707 et Nexys Video.

## Options envisagées

| Option | Avantages | Inconvénients | Ressources |
|---|---|---|---|
| Zynq-7020 (cible de la spec v0.1) | Cœurs ARM pour le support, carte courante | Probablement trop petite pour 4 cœurs RV64GC complets ; carte non disponible | ~53 200 LUT (fiche AMD, de mémoire) |
| Nexys Video, Artix-7 XC7A200T | Disponible ; 512 Mio DDR3, Ethernet, microSD, USB-UART ; synthèse plus rapide | 4 cœurs complets + L2 + accélérateur serrés : sans doute 2 cœurs, ou cœurs sans FPU | ~134 600 LUT (33 650 slices × 4, manuel Digilent), 740 DSP, ~13 Mbit BRAM |
| **VC707, Virtex-7 XC7VX485T** | Disponible ; 1 Go DDR3 SODIMM, SD, 2 UART, Ethernet, BPI 128 Mo ; marge pour la cible complète | Licence Vivado à confirmer pour Virtex-7 ; synthèses plus longues | ~303 600 LUT, ~2 800 DSP, ~37 Mbit BRAM (fiche AMD, de mémoire, estimation) |

Les chiffres marqués « de mémoire » sont des estimations à remplacer par le
rapport d'utilisation de Vivado.

## Décision

La carte cible est la **VC707** (XC7VX485T-2FFG1761C). C'est la seule carte
disponible dont le budget (~303 600 LUT, estimation) laisse une marge
raisonnable pour la cible complète : quatre cœurs RV64GC, L2 cohérent et un
accélérateur. Ses 1 Go de DDR3, sa carte SD et son UART suffisent pour la
chaîne OpenSBI → U-Boot → Linux. La Nexys Video reste une carte secondaire
pour les essais monocœur.

## Conséquences

- Le budget par cœur sera **mesuré** en phase 6 (LUT, BRAM, DSP par cœur)
  avant de dimensionner la phase 7.
- Contrôleur DDR3 via MIG (SODIMM 1 Go) ; horloge de carte à 200 MHz.
- Comparaison possible avec d'autres cœurs RISC-V sur la même carte : la VC707
  semble prise en charge par l'écosystème Rocket Chip (« fpga-shells »),
  **non vérifié**.
- À réévaluer si la licence Vivado ne couvre pas le XC7VX485T, ou si la
  mesure de phase 6 montre un budget par cœur incompatible avec 4 cœurs.
- La spécification v0.1 et le README doivent être mis à jour (lot `p0-03`).

### Ressources de la carte

Source : manuel AMD UG885, chapitre 1 (copie consultée :
[manualslib, p. 7](https://www.manualslib.com/manual/2184311/Xilinx-Vc707.html?page=7)).

| Élément | VC707 | Usage dans le projet |
|---|---|---|
| FPGA | XC7VX485T-2FFG1761C | Cœurs, caches, interconnexion, accélérateur |
| Mémoire vive | 1 Go DDR3 SODIMM | DRAM principale de Linux (contrôleur MIG) |
| Flash | 128 Mo BPI linéaire | Bitstream et boot ROM persistants |
| Stockage | Lecteur de carte SD | Noyau et système de fichiers Linux |
| Série | 2 interfaces UART (USB-UART) | Console OpenSBI, U-Boot et Linux |
| Réseau | Ethernet 10/100/1000, cage SFP/SFP+ | Chargement réseau, tests Linux |
| Horloge | Oscillateur fixe 200 MHz, oscillateur programmable I²C | Horloges du SoC |
| Extension | 2 connecteurs FMC HPC, PCIe 8 lignes | Accélérateurs et E/S futurs |
| Programmation | USB-JTAG (module Digilent) | Chargement du bitstream, débogage |

### Point ouvert : licence Vivado

Jusqu'à Vivado 2025.2, les Virtex-7 n'étaient pas couverts par l'édition
gratuite (Standard). AMD annonce un modèle par niveaux à partir de 2026.1, qui
inclurait les 7-series au niveau gratuit, mais ce n'a pas pu être confirmé dans
la documentation détaillée. À confirmer par une synthèse d'essai sur
`xc7vx485tffg1761-2` (lot `p0-04`).

Résultat du 2026-12-07 : Vivado 2023.1, seul installé, ne propose pas ce
composant. La vérification est reportée au début de la phase 7, sur un autre PC
([preuve](../verification/preuves/2026-12-07-vivado-composants.md)).

## Références

- AMD, *VC707 Evaluation Board for the Virtex-7 FPGA*, UG885 :
  [docs.amd.com](https://docs.amd.com/v/u/en-US/ug885_VC707_Eval_Bd) ;
  [page produit](https://www.amd.com/en/products/adaptive-socs-and-fpgas/evaluation-boards/ek-v7-vc707-g.html).
- Digilent, *Nexys Video Reference Manual* :
  [copie consultée](https://hwlab.fit.cvut.cz/_media/pripravky/fpga/nexysvideo/nexys-video_rm.pdf).
- AMD, *7 Series FPGAs Data Sheet: Overview* (DS180) : budgets LUT, BRAM et DSP
  par composant (chiffres cités de mémoire, à vérifier).
- Licences Vivado : [options de licence AMD](https://www.amd.com/en/products/software/adaptive-socs-and-fpgas/vivado/vivado-licensing-options.html),
  [UG973](https://docs.amd.com/r/en-US/ug973-vivado-release-notes-install-license/Supported-Devices-and-Features).

## Pour la soutenance

- *Pourquoi un Virtex-7 de 2012 plutôt qu'une carte UltraScale+ récente ?*
  Éléments : carte disponible, budget suffisant pour la cible complète ; le
  projet porte sur l'architecture, pas sur la fréquence maximale ; les mesures
  sont relatives à d'autres cœurs sur la même carte.
- *Le budget de 303 600 LUT est-il vraiment suffisant pour 4 cœurs ?*
  Éléments : la mesure par cœur de la phase 6, avec le repli prévu (2 cœurs,
  ou FPU partagée) si elle ne l'est pas.
- *Vos résultats de performance dépendent-ils de la carte ?*
  Éléments : CPI et CoreMark/MHz sont indépendants de la carte ; fmax et
  ressources ne le sont pas, et sont donc comparés sur la même carte.
