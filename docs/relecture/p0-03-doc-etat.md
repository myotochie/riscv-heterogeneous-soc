# Relecture — p0-03-doc-etat

## En une phrase

Ce lot n'ajoute rien au processeur : il fait dire à la documentation l'état
réel du cœur (49 formes RV64I sur 52) et la vraie carte cible (VC707, DDR3).

## Ordre de lecture conseillé

Un commit par sujet, à lire dans l'ordre (`git show <hash>`) :

1. `a3ca293` : clôture de `p0-02`. Tableau « Blocage constaté » dans
   `docs/verification/preuves/2026-12-02-hygiene-github.md`.
2. `728910d` : carte cible. Table « Target Architecture » du `README.md`, puis
   sections 1.5, 2.11 et 2.15 de `docs/architecture/system-spec-v0.1.md`.
3. `75fb3d3` : état du cœur, le commit le plus important.
   - `docs/PROJECT_PROGRESS.md`, « Limitations et dette technique connues » ;
   - `docs/architecture/ARCHITECTURE_OVERVIEW.md`, « Sous-ensemble ISA présent » ;
   - `README.md`, « Project Status ».

## Ce qui a changé dans le pipeline

Rien. Aucun fichier de `rtl/`, `verification/`, `scripts/` ou `.github/` n'est
modifié.

## Points délicats

Le risque est de remplacer une phrase périmée par une phrase fausse. Chaque
affirmation peut être contrôlée dans le RTL :

| Affirmation | Où la vérifier |
|---|---|
| 49 formes ; FENCE, ECALL, EBREAK absents | `rtl/core/decoder/decoder.sv` : `illegal_instr` vaut 1 par défaut et aucune branche ne le remet à 0 pour ces trois formes |
| Loads et stores de toutes tailles | `rtl/core/memory/data_memory.sv` : `access_bytes` et `address_aligned` |
| Cinq CSR ; CSR inconnu lu à zéro | `rtl/core/csr/csr_file.sv` : `case (csr_raddr)` et son `default` |
| Causes de trap 0, 4, 5, 6, 7 | `rtl/core/exception/exception_controller.sv` |
| Registres non remis à zéro | `rtl/core/regfile/regfile.sv` : pas de port `reset` |

## Choix faits dans ce lot

Validés par Donald à l'étape A, sans nouvel ADR :

- spécification v0.1 corrigée sur place, avec des notes « Revised 2026-12-07 »,
  plutôt qu'une v0.2 ; la carte elle-même relève de
  [l'ADR VC707](../decisions/fpga-cible-vc707.md) ;
- récits datés de `PROJECT_PROGRESS.md` laissés intacts ;
- DDR4 → DDR3 et `ARCHITECTURE_OVERVIEW.md` ajoutés au périmètre.

Les « Prochains jalons » de `PROJECT_PROGRESS.md` renvoient maintenant à la
feuille de route, pour n'avoir qu'une seule liste à tenir à jour.

## Tests

- Inventaire ISA relancé le 2026-12-07 : 11 tests réussis, dont celui qui
  exige 49 formes présentes sur 52
  (`bash verification/scripts/run_cf05_inventory.sh`).
- Liens relatifs des documents modifiés : aucun lien cassé.
- `grep -rniE "zynq|ddr4" README.md docs` : il ne reste que des mentions
  historiques et la case de la feuille de route, cochée à la clôture.
- Régression complète : non relancée en local (dérogation accordée pour ce lot
  sans code) ; elle est faite par la CI de la PR, à constater.

## Questions de compréhension

1. Que fait aujourd'hui le cœur quand il rencontre un `ECALL` ? Que devrait-il
   faire selon la spec privilégiée ?
2. Pourquoi « 49 formes sur 52 » ne veut-il pas dire « conforme à 94 % » ?
3. Quelle différence y a-t-il entre les causes 4 et 5 ? Laquelle l'emporte si
   un load est à la fois désaligné et hors plage ?
4. Pourquoi le choix de la VC707 impose-t-il la DDR3, alors que l'interface
   mémoire du cœur reste ouverte ?

## Hors périmètre

- Le README raconte encore chaque jalon CF dans sa propre section, et la
  section « License » se trouve au milieu ; une réorganisation serait utile.
- `PROJECT_PROGRESS.md` mélange état courant et récits datés (choix 2B écarté).
