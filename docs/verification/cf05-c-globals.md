# Vérification du démarrage C avec variables globales

Le programme C utilise un entier initialisé, un entier `.bss` et une table
constante `.rodata`. Il vérifie leurs valeurs initiales, modifie et relit les
globales, puis retourne 42 ; le startup écrit et relit cette signature à
l'adresse RAM 0. La simulation contrôle la pile, le retour et la signature,
sans trap pendant 400 cycles.

Deux contrôles négatifs exécutent le même programme : avec l'écriture qui
efface `.bss` neutralisée, puis avec l'initialiseur `.data` corrompu. Dans
les deux cas le programme doit retourner la signature d'erreur 1. La RAM
initialement remplie de 0xa5 rend observable l'absence d'effacement `.bss`.
Des tests Python vérifient aussi l'extraction des segments, l'image RAM
empoisonnée, et des rejets d'en-têtes, segments et instructions invalides.
Les résultats ne démontrent pas le démarrage autonome sur FPGA, une libc,
une conformité ABI complète ou toutes les variantes d'ELF.

```sh
VERILATOR=/path/to/verilator-5.040/bin/verilator \
  bash verification/scripts/run_c_globals.sh
```
