# Carte de travail monocœur : Nexys Video, VC707 reportée au multicœur

- Date : 2026-12-07
- Lot : `p0-04-vivado`
- Statut : accepté (par Donald, 2026-12-07) ; précise la
  [décision VC707](fpga-cible-vc707.md) sans la remplacer

## Problème

La carte cible est la VC707, mais le Vivado installé (2023.1, sous Windows) ne
propose pas son composant. Il faut décider sur quelle carte travailler d'ici
au multicœur, sans bloquer la feuille de route.

## Contraintes

- Vivado 2023.1 : aucune famille Virtex-7 disponible, essai du 2026-12-07
  ([preuve](../verification/preuves/2026-12-07-vivado-composants.md)).
- PC actuel : 8 Go de RAM, 17 Go libres sur le disque (mesurés le 2026-12-07).
- Donald prévoit de changer de PC avant la phase multicœur.
- Les phases 1 à 5 se font en simulation ; le premier besoin réel de FPGA est
  la phase 6, monocœur.

## Options envisagées

| Option | Avantages | Inconvénients | Coût estimé |
|---|---|---|---|
| A. Vivado 2026.x, niveau gratuit BASIC | Tous les Virtex-7 listés par AMD (UG973, édition 2026.2) | Licence obligatoire au lancement, télémétrie non désactivable, bitstream à confirmer pour ce composant ; PC actuel trop juste | Nouvelle installation, espace disque à libérer |
| B. Licence de l'IMS ou bon du kit VC707 | Le kit comprenait une licence liée au XC7VX485T (UG848) | Disponibilité inconnue | Démarches |
| **C. Nexys Video pour le monocœur** | Carte disponible, composant pris en charge par l'installation actuelle | Budget sans doute insuffisant pour 4 cœurs complets ; portage vers la VC707 à prévoir | Aucun aujourd'hui |
| D. Outils libres (openXC7) | Gratuits, reproductibles | Virtex-7 absent des familles annoncées | Nouvelle dépendance |

## Décision

Le travail monocœur sur FPGA (phase 6) se fait sur la **Nexys Video**
(XC7A200T), avec le Vivado déjà installé. La **VC707 reste la cible du
multicœur** (phase 7), sur le futur PC de Donald. Le besoin de Virtex-7
n'apparaît qu'avec le multicœur : le résoudre maintenant coûterait du temps
sans faire avancer les phases 1 à 5.

## Conséquences

- Le critère de sortie de la phase 0 n'exige plus la licence Virtex-7. Cette
  vérification devient la **première case de la phase 7**.
- Le RTL du cœur ne doit dépendre d'aucune carte : horloges, DDR3 et broches
  restent dans des fichiers propres à chaque carte.
- Les mesures de la phase 6 (fmax, LUT, BRAM) sont celles d'un Artix-7. Elles
  ne se transposent pas telles quelles au Virtex-7 : fmax est à remesurer, et
  la comparaison à CVA6 ou Rocket doit se faire sur la même carte.
- La Nexys Video a 512 Mio de DDR3, contre 1 Go sur la VC707.
- À réévaluer dès que le nouveau PC est disponible : lancer
  `fpga/toolcheck/check_part.tcl` sur `xc7vx485tffg1761-2`. En cas d'échec,
  reprendre les options A et B.

## Références

- AMD, UG973 :
  [composants par niveau](https://docs.amd.com/r/en-US/ug973-vivado-release-notes-install-license/Device-Availability-by-Subscription-Tier),
  [fonctions par niveau](https://docs.amd.com/r/en-US/ug973-vivado-release-notes-install-license/Feature-Availability-by-Subscription-Tier).
- AMD, [UG848, guide du kit VC707](https://www.mouser.com/datasheet/2/903/ug848-VC707-getting-started-guide-1596377.pdf)
  (contenu lu par un résumé de recherche, pas dans le document).
- [openXC7](https://github.com/openxc7), familles prises en charge (idem).

## Pour la soutenance

- *Pourquoi deux cartes ?* Éléments : le monocœur tient sur une carte plus
  petite et déjà utilisable ; la grande carte n'est nécessaire qu'au multicœur.
- *Vos mesures monocœur sont-elles valables pour la cible finale ?* Éléments :
  le CPI ne change que si la latence mémoire en cycles change ; fmax et
  ressources sont à remesurer sur la VC707.
- *Que se passe-t-il si la VC707 reste inutilisable ?* Éléments : options A
  et B, puis configuration réduite à 2 cœurs sur la Nexys Video.
