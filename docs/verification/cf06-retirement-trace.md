# CF-06 — Trace dirigée et comparaison séquentielle

La suite `verification/scripts/run_retirement_trace.sh` observe le pipeline
existant avec Verilator, sans modifier son interface RTL. Elle collecte à WB
le PC, l'instruction et l'écriture éventuelle de registre ; les accès mémoire
observés en MEM sont associés à leur instruction à WB par une file. La trace
comprend leur type, taille, adresse et valeur. Les 31 registres GPR sont
initialisés à zéro dans le banc de test pour fournir un état initial commun ;
le RTL ne garantit pas cette initialisation au reset.

Un interpréteur Python séquentiel indépendant exécute les instructions des
images ROM avec la même RAM initiale et compare chaque événement. La campagne
couvre le programme C avec globales et le programme assembleur LW/SW. Elle
s'arrête à la première retraite du symbole `done` et rejette une trace
tronquée. Des contrôles négatifs modifient PC, résultat de registre, adresse
et valeur mémoire et vérifient que la comparaison échoue.

Le modèle est limité aux instructions utilisées par ces deux programmes ; il
échoue sur les autres. Cette comparaison ne couvre pas les traps, CSR, MRET,
interruptions, contrôles externes stall/flush ou la conformité ISA complète.
Le modèle n'est pas Spike ni un modèle tiers : il peut partager des erreurs
conceptuelles avec le RTL. Les magasins sont observés à leur effet en MEM puis
rattachés à leur instruction WB dans ces scénarios sans trap. Les instructions
invalides et les fautes provoquent un échec du banc plutôt qu'une trace de trap.
Les résultats ne constituent pas une preuve générale de retraite précise.

```sh
VERILATOR=/path/to/verilator-5.040/bin/verilator \
  bash verification/scripts/run_retirement_trace.sh
```
