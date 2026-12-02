# Premier programme C exécuté sur le RTL

Ce test compile en RV64I/LP64 un programme C freestanding avec GCC, lie son
startup à 0x80000000, vérifie chaque instruction de l'ELF via le filtre
existant, puis charge les mots HEX dans le pipeline. Le startup initialise
sp à 0x1000 (sommet de la RAM, aligné sur 16 octets), appelle main, stocke
son résultat à l'adresse RAM 0 et le recharge. Le programme utilise des
variables automatiques volatile et une fonction séparée : avec GCC 10.2.0 à
-O0, le code lié utilise notamment LW/SW, ADDW/ADDIW et les appels/retours.

La simulation observe l'initialisation de la pile, le retour C et la signature
42 rechargée, sans trap pendant 400 cycles. Le désassemblage est conservé dans
le répertoire de build. Le linker réutilise le contrat texte seul : il refuse
les sections de données allouées, y compris .data, .rodata et .bss. Aucune
initialisation générale de ces sections, libc, interruption ou conformité ABI
complète n'est démontrée. La signature utilise l'adresse RAM 0, qui doit rester
réservée à cet usage dans ce test.

```sh
VERILATOR=/path/to/verilator-5.040/bin/verilator \
  bash verification/scripts/run_c_smoke.sh
```
