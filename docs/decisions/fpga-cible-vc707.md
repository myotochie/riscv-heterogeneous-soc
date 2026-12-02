# Décision — carte FPGA cible : AMD VC707 (Virtex-7 XC7VX485T)

Décidé le 2026-12-02 par l'utilisateur. Remplace la cible « plateforme de
classe Zynq-7000 » de la [spécification v0.1](../architecture/system-spec-v0.1.md)
et du [README](../../README.md).

## Décision

La cible FPGA du projet est la carte d'évaluation **AMD VC707**, avec un FPGA
**Virtex-7 XC7VX485T-2FFG1761C**. Elle sert pour Linux monocœur (phase 6), le
multicœur cohérent (phase 7) et le SoC hétérogène (phase 9) de la
[feuille de route](../FEUILLE_DE_ROUTE.md).

## Ressources de la carte

Source : manuel de la carte AMD UG885, chapitre 1 (copie consultée :
[manualslib, p. 7](https://www.manualslib.com/manual/2184311/Xilinx-Vc707.html?page=7)),
et [page produit AMD](https://www.amd.com/en/products/adaptive-socs-and-fpgas/evaluation-boards/ek-v7-vc707-g.html).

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

## Budget logique du FPGA

Chiffres de la fiche AMD de la famille 7-series pour le XC7VX485T, donnés de
mémoire et non revérifiés en ligne. Le rapport d'utilisation de Vivado fera foi.

| Ressource | XC7VX485T | Pour comparaison : Nexys Video XC7A200T |
|---|---|---|
| LUT | ~303 600 | ~134 600 |
| Bascules | ~607 200 | ~269 200 |
| Block RAM 36 Kb | ~1 030 (~37 Mbit) | ~365 (~13 Mbit) |
| DSP | ~2 800 | 740 |

## Conséquences

- **La cible complète devient réaliste** : 4 cœurs RV64GC avec MMU Sv39, FPU,
  caches L1 privés, L2 partagé cohérent, plus un accélérateur. La FPU et les
  caches restent les plus gros consommateurs : le budget par cœur sera mesuré
  dès la phase 6, avant de dimensionner la phase 7.
- **Linux** : 1 Go de DDR3, la carte SD et l'UART suffisent pour la chaîne
  OpenSBI → U-Boot → Linux.
- **Comparaison** : la VC707 a été utilisée par d'autres projets RISC-V open
  source (par exemple les « fpga-shells » de l'écosystème Rocket Chip). C'est à
  vérifier, mais cela permettrait de comparer CoreMark/MHz et ressources sur la
  même carte (critère de la phase 8).
- **Nexys Video XC7A200T** (également disponible) : carte secondaire possible
  pour les essais monocœur, plus rapides à synthétiser.

## Points ouverts

- **Licence Vivado.** Jusqu'à Vivado 2025.2, les Virtex-7 n'étaient pas couverts
  par l'édition gratuite (Standard). AMD annonce un nouveau modèle par niveaux à
  partir de 2026.1, dont une liste de composants qui inclurait les 7-series au
  niveau gratuit, mais ce n'a pas pu être confirmé dans la documentation
  détaillée ([options de licence AMD](https://www.amd.com/en/products/software/adaptive-socs-and-fpgas/vivado/vivado-licensing-options.html),
  [UG973](https://docs.amd.com/r/en-US/ug973-vivado-release-notes-install-license/Supported-Devices-and-Features)).
  À confirmer à l'installation de Vivado : une synthèse d'essai sur
  `xc7vx485tffg1761-2` suffit à le savoir.
- **Mettre à jour** la spécification v0.1 et le README (cible Zynq-7000).
