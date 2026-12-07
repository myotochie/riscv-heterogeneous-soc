# Preuve — composants FPGA pris en charge par Vivado (lot p0-04-vivado)

- Date : 2026-12-07, de 22:01 à 22:13 (heure de Paris)
- Script : `fpga/toolcheck/check_part.tcl`, commit `4cfb7dd` (exécuté juste avant
  d'être commité ; mêmes empreintes SHA-256 que les fichiers du commit)
- Outil : Vivado 2023.1 (build 3865809), sous Windows
- Graines aléatoires : sans objet

## Résultats

| Carte | Composant | Code de retour | Résultat |
|---|---|---|---|
| Nexys Video | `xc7a200tsbg484-1` | 0 | **PASS**, de la synthèse au bitstream, en 6 min 06 s |
| VC707 | `xc7vx485tffg1761-2` | 1 | **FAIL**, composant absent de l'installation |

Mémoire maximale annoncée par Vivado sur la Nexys Video : 2 744 Mo, pour un
simple compteur.

## Commandes

Copier `fpga/toolcheck/` dans un dossier Windows accessible en écriture, puis,
depuis ce dossier :

```bat
C:\Xilinx\Vivado\2023.1\bin\vivado.bat -mode batch -nojournal -source check_part.tcl -tclargs xc7a200tsbg484-1
C:\Xilinx\Vivado\2023.1\bin\vivado.bat -mode batch -nojournal -source check_part.tcl -tclargs xc7vx485tffg1761-2
```

## Extraits de sortie

```text
TOOLCHECK vivado 2023.1
TOOLCHECK part xc7a200tsbg484-1 OK
TOOLCHECK project OK
TOOLCHECK read OK
TOOLCHECK synth OK
TOOLCHECK opt OK
TOOLCHECK place OK
TOOLCHECK route OK
TOOLCHECK drc OK
TOOLCHECK bitstream OK
TOOLCHECK result PASS xc7a200tsbg484-1
```

```text
TOOLCHECK vivado 2023.1
TOOLCHECK part xc7vx485tffg1761-2 FAIL: not available in this installation
```

Un premier essai sur la Nexys Video a été interrompu pendant le routage par une
limite de temps de 280 s imposée par Claude Code, puis relancé sans limite.

## Journaux archivés

Hors du dépôt, dans
`~/projects/riscv-heterogeneous-soc-preuves/2026-12-07_vivado_toolcheck/` :

```text
4a71445c722d3f39357a8d54890f87c896273a64888a1c986d022b15269441d9  xc7a200tsbg484-1.out
96e69ba2efb0b78122b54b25765741050e3c05c512c1e54a5a1630ef18181547  xc7vx485tffg1761-2.out
```

## Ce que cette preuve ne montre pas

- Le bitstream n'a pas été chargé sur la carte, et **ne doit pas l'être** : le
  circuit n'a aucune contrainte de broche.
- Le cœur RV64 n'a pas été synthétisé.
- La licence Virtex-7 n'a pas été testée, puisque le composant manque.
