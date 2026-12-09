# Relecture — p0-05-regression-parallele

## En une phrase

Ce lot n'ajoute rien au processeur : il permet de lancer plusieurs suites de la
régression en même temps (`JOBS=4`), sans changer ni les tests ni leurs verdicts.

## Ordre de lecture conseillé

1. `docs/decisions/regression-parallele.md` : le choix et les mesures.
2. `scripts/run_full_regression.sh`, lignes 7–12 : lecture et contrôle de `JOBS`.
3. Même fichier, lignes 44–74 : verdicts par fichier, `run_suite`, appel à
   `xargs`. C'est le cœur du lot.
4. Même fichier, lignes 76–95 : construction du résumé et code de retour.
5. `scripts/test_regression_launcher.sh` : les 17 contrôles, surtout
   « lost verdict » et « suites really overlap ».
6. `docs/verification/preuves/2026-12-09-regression-parallele.md`.

## Ce qui a changé dans le pipeline

Rien. Aucun fichier de `rtl/`, `verification/` ou `.github/` n'est modifié.

Ce qui change dans le lanceur :

```text
avant : suite 1 ──> suite 2 ──> ... ──> suite 36 ──> résumé
après : xargs -P 4 ──> suites 1..4 en parallèle, la suivante dès qu'une se termine
        chaque suite ──> verdicts/<nom>  (PASS ou FAIL)
        fin ──> résumé reconstruit dans l'ordre fixe ; verdict absent = FAIL
```

## Points délicats

- **Un échec masqué.** C'est le risque principal. Le résumé ne compte une suite
  réussie que si son fichier contient exactement `PASS`. Un verdict absent (suite
  tuée, `xargs` interrompu) donne `FAIL`. Le code de retour exige aussi que
  `xargs` ait réussi.
- **Le code 255.** Si une commande lancée par `xargs` renvoie 255, `xargs`
  arrête de lancer les suivantes. `run_suite` renvoie donc toujours 0 et
  transmet le résultat par le fichier de verdict ; une suite qui renvoie 255
  est un échec ordinaire (contrôle « exit 255 »).
- **Les verdicts d'une exécution précédente.** Si `LOG_ROOT` est réutilisé, de
  vieux PASS pourraient être relus. Le dossier des verdicts est créé par
  `mktemp` à chaque exécution (contrôle « lost verdict », qui lance deux fois
  dans le même `LOG_ROOT`).
- **Les conflits entre suites.** Chaque suite reçoit déjà son propre dossier de
  build. Plusieurs suites ont un chemin fixe dans `/tmp` par défaut, mais le
  lanceur le remplace toujours par `BUILD_DIR`.
- **L'affichage change.** L'extrait du journal d'une suite en échec apparaît
  maintenant à la fin, même avec `JOBS=1`.

## Choix faits dans ce lot

- [`xargs -P` dans le lanceur Bash](../decisions/regression-parallele.md), avec
  `JOBS=1` par défaut et la CI inchangée : options 1A, 2A et 3A validées par
  Donald à l'étape A.

## Tests

- Test du lanceur : 17 PASS sur le nouveau, 5 FAIL sur l'ancien (preuve qu'il
  teste quelque chose).
- Régression complète, vérifiée dans cette session : 36/36 PASS avec `JOBS=1`
  et trois fois avec `JOBS=4` ; quatre résumés identiques.
- Durées sur le PC de Donald : 46 min 15 s contre 21 min 40 s (×2,1).
- Non testé : la CI en parallèle (lot séparé).
- `test_regression_launcher.sh` n'est lancé ni par la régression ni par la CI :
  à décider avec le lot CI.

## Questions de compréhension

1. Pourquoi `run_suite` renvoie-t-il toujours 0, même quand la suite échoue ?
2. Que se passerait-il si le résumé comptait les FAIL au lieu d'exiger un PASS
   explicite ?
3. Pourquoi le dossier des verdicts est-il créé par `mktemp` plutôt qu'avec un
   nom fixe ?
4. Pourquoi 4 suites en parallèle ne divisent-elles pas la durée par 4 ?
5. Qu'est-ce qu'une nouvelle suite doit respecter pour ne pas casser le mode
   parallèle ?

## Hors périmètre

- Plusieurs suites gardent un chemin fixe dans `/tmp` par défaut quand on les
  lance seules : deux lancements manuels simultanés se gêneraient.
- `run_unit_tests.sh` est la suite la plus longue (3 min 08 s sur la CI) et
  borne le gain ; la découper aiderait.
- Lot CI : `JOBS=4`, cache de Verilator, lancement du test du lanceur.
