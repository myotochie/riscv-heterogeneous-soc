# Programme C avec données globales

Ce démonstrateur utilise la mémoire Harvard existante sans modifier le RTL.
La ROM d'instructions occupe 0x80000000–0x80000fff. La RAM de données couvre
0–0xfff ; l'adresse 0 sert à la signature, les sections `.rodata`, `.data` et
`.bss` sont placées à partir de 0x100, et 0xc00–0xfff sont réservés à la pile.
Le pointeur de pile initial est 0x1000 et reste aligné sur 16 octets. Le linker
refuse une collision des sections de données avec la pile réservée.

Comme la ROM d'instructions n'est pas lisible par les chargements du cœur, le
simulateur précharge en RAM les octets initialisés `.rodata` et `.data` depuis
l'ELF. Le reste de la RAM commence à 0xa5 pour ce test. Le startup efface
`.bss` octet par octet avant l'appel de `main`. Ceci est un contrat de simulation,
pas un mécanisme matériel autonome de chargement au démarrage. `.rodata` est
placée dans la RAM et n'a pas de protection matérielle en écriture.

`scripts/elf_to_split_hex.py` est un convertisseur distinct du filtre historique
texte seul : il accepte un ELF de ce contrat, contrôle les segments, sections,
bornes et instructions, puis produit séparément des fichiers HEX ROM et RAM.
Le contrat est volontairement limité à une section de chaque type et à un seul
segment texte et un seul segment RAM. Ni libc, chargement dynamique, TLS,
initialiseurs C++ ni protection mémoire ne sont pris en charge.
