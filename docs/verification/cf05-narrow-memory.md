# Vérification CF-05.2e — accès mémoire étroits

La suite `verification/scripts/run_narrow_memory.sh` vérifie les extensions
signées et non signées, la préservation des octets voisins par SB/SH,
l'alignement, les dernières adresses valides et les fautes. Neuf programmes
pipeline dirigés couvrent les nouvelles instructions, une dépendance load-use
et huit fautes avec contrôle de cause, PC et adresse.

Les tests existants LD/SD et LW/SW restent actifs. Le filtre ELF teste les
sept formes de chargement et les quatre formes de stockage ainsi que les
encodages réservés. Ces scénarios dirigés ne sont pas une preuve exhaustive.

```sh
VERILATOR=/path/to/verilator-5.040/bin/verilator \
  bash verification/scripts/run_narrow_memory.sh
```
