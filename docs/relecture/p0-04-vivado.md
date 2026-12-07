# Relecture — p0-04-vivado

## En une phrase

Ce lot n'ajoute rien au processeur : il vérifie ce que le Vivado installé sait
cibler, et fixe la Nexys Video pour le monocœur et la VC707 pour le multicœur.

## Ordre de lecture conseillé

1. `docs/decisions/fpga-monocoeur-nexys-video.md` : la décision et ses
   conséquences. C'est le cœur du lot.
2. `docs/verification/preuves/2026-12-07-vivado-composants.md` : les résultats.
3. `fpga/toolcheck/check_part.tcl` (commit `4cfb7dd`), puis le compteur
   `toolcheck_counter.v`.
4. `docs/FEUILLE_DE_ROUTE.md`, phases 0, 6 et 7 (commit `8ccf541`).

## Ce qui a changé dans le pipeline

Rien. Aucun fichier de `rtl/`, `verification/`, `scripts/` ou `.github/`
n'est modifié. Le dossier `fpga/` est nouveau.

## Points délicats

- **Le critère de sortie de la phase 0 change.** Il demande Vivado confirmé pour
  la Nexys Video, plus pour la VC707. La vérification du XC7VX485T devient la
  première case de la phase 7.
- **Le bitstream produit ne doit jamais être chargé.** Sans contrainte de
  broche, Vivado choisit lui-même broches et tensions. Le script abaisse les
  contrôles `NSTD-1` et `UCIO-1`, qui bloquent normalement ce cas, uniquement
  pour tester l'outil et la licence. Ne pas reprendre cette ligne dans un vrai
  projet.
- **Arrêt à la première erreur.** `run_step` affiche l'étape fautive et sort
  avec le code 1. L'échec a été observé pour un composant absent, pas pour une
  étape de synthèse ou de routage.

## Choix faits dans ce lot

- [Nexys Video pour le monocœur](../decisions/fpga-monocoeur-nexys-video.md),
  décidé par Donald le 2026-12-07.

## Tests

- Vérifié le 2026-12-07 : PASS jusqu'au bitstream sur `xc7a200tsbg484-1`, FAIL
  attendu sur `xc7vx485tffg1761-2`.
- Non testé : synthèse du cœur RV64, chargement sur carte.
- Régression RTL : non relancée en local (aucun fichier concerné) ; faite par
  la CI de la PR, à constater.

## Questions de compréhension

1. Pourquoi « le composant est absent » et « la licence est refusée » sont-ils
   deux échecs différents ? Lequel a-t-on observé ?
2. Pourquoi ne peut-on pas reprendre tel quel sur la VC707 le fmax mesuré sur
   la Nexys Video ?
3. Que faut-il garder hors du RTL du cœur pour que le portage vers la VC707
   reste simple ?
4. À quoi servent `NSTD-1` et `UCIO-1`, et pourquoi ne faut-il pas les
   abaisser dans un vrai projet ?

## Hors périmètre

- Synthétiser le cœur dès maintenant sur la Nexys Video donnerait une première
  idée des LUT et de fmax. La RAM à lecture combinatoire et la ROM de test
  fausseraient en partie la mesure ; à décider plus tard.
- Le PC actuel a 8 Go de RAM : les synthèses de la phase 6 risquent d'y être
  lentes.
