# CF-05.2e — Accès mémoire de tailles restantes

LB, LBU, LH, LHU, LWU, SB et SH complètent les chargements et stockages
entiers de base. La RAM reste organisée en octets little-endian. Les tailles
1, 2, 4 et 8 octets déterminent l'alignement naturel et la vérification des
bornes ; les chargements signés ou non signés choisissent leur extension à
64 bits. Les stores ne modifient que les octets couverts. Les fautes gardent
la priorité d'alignement puis de bornes utilisée auparavant.

L'inventaire compte 49 des 52 formes de base : FENCE, ECALL et EBREAK
restent absents. Ce décompte ne constitue pas une preuve de conformité RV64I.
Le support des exceptions générales, le startup et le chargement de données C
restent à définir séparément.
