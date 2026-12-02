# Preuve de régression — 1er décembre 2026, commit `2fe7d10`

Résultat : **36 suites PASS, 0 FAIL** sur `feat/rv64-program-loader` à
`2fe7d1087e229d878bf6e6fabccecfe72163a2e1`, worktree propre (aucune
modification ni fichier non suivi). Il s'agit d'une simulation Verilator
dirigée : aucune synthèse, aucun FPGA ni conformité ISA complète n'en est
déduit (voir la convention de preuve de [PROJECT_PROGRESS](../../PROJECT_PROGRESS.md)).

## Commande

```bash
VERILATOR=/opt/verilator-modern/bin/verilator bash scripts/run_clean_regression.sh
```

Snapshot propre : `/tmp/rv64-clean.jAYehJ` (temporaire, peut disparaître).

## Identité de la campagne (extrait de `manifest.json`)

| Champ | Valeur |
|---|---|
| Date (UTC) | 2026-12-01T21:34:51Z |
| `git_head` | `2fe7d1087e229d878bf6e6fabccecfe72163a2e1` |
| `source_sha256` (snapshot) | `c099d765eb3cf76db16391629598c068b36f8ef1cb15214f7d700b237d88470e` |
| Fichiers hachés | 189 |
| Verilator | 5.040 (2025-08-30), version de référence de la CI |
| C++ hôte | g++ 11.4.0 (Ubuntu 22.04) |
| Make / Python | GNU Make 4.3 / Python 3.10.12 |
| GCC RISC-V | riscv64-unknown-elf-gcc 10.2.0 |
| Binutils RISC-V | 2.35.1 (as, ld, objcopy, objdump, readelf) |

Cette empreinte de snapshot est identique à celle de la régression CF-06 du
18 novembre (`/tmp/rv64-trace-regression`, voir
[PROJECT_PROGRESS](../../PROJECT_PROGRESS.md)) : les sources testées n'ont
pas changé entre les deux campagnes, et le résultat 36/36 est reproduit.

## Résultats par suite

| Suite | Résultat |
|---|---|
| `scripts/run_unit_tests.sh` | PASS |
| `run_baremetal_program` | PASS |
| `run_branch_collisions` | PASS |
| `run_branch_decoder` | PASS |
| `run_branch_hazards` | PASS |
| `run_branch_matrix` | PASS |
| `run_branch_pipeline` | PASS |
| `run_c_globals` | PASS |
| `run_c_smoke` | PASS |
| `run_cf05_inventory` | PASS |
| `run_csr_commit_integration` | PASS |
| `run_csr_decoder` | PASS |
| `run_csr_execute` | PASS |
| `run_csr_forward_priority` | PASS |
| `run_csr_gpr_writeback` | PASS |
| `run_csr_mem_wb_forwarding` | PASS |
| `run_csr_mem_wb_observe` | PASS |
| `run_csr_pipeline` | PASS |
| `run_csr_precise_trap` | PASS |
| `run_csr_raw_hazard` | PASS |
| `run_csr_to_alu` | PASS |
| `run_csr_trap_priority` | PASS |
| `run_datapath_regression` | PASS |
| `run_immediate_alu` | PASS |
| `run_instruction_memory` | PASS |
| `run_jump_pipeline` | PASS |
| `run_jump_unit` | PASS |
| `run_memory_traps` | PASS |
| `run_mret_collision` | PASS |
| `run_mret_integration` | PASS |
| `run_mret_store` | PASS |
| `run_narrow_memory` | PASS |
| `run_retirement_trace` | PASS |
| `run_upper_immediates` | PASS |
| `run_word_alu` | PASS |
| `run_word_memory` | PASS |

Les suites `verification/scripts/` sont nommées sans chemin ni `.sh`.

## Archive durable des journaux

Les journaux bruts ne sont pas versionnés (`*.log` est ignoré par Git). Ils
sont archivés hors du dépôt, sans les répertoires de build (109 Mo,
régénérables) :

`/home/myodo/projects/riscv-heterogeneous-soc-preuves/2026-12-01_regression_2fe7d10/`

Contenu : 36 journaux de suite, `manifest.json`, `summary.tsv`, la sortie
console du lanceur (`run_clean_regression.console.log`) et `SHA256SUMS`.

| Fichier | SHA-256 |
|---|---|
| `manifest.json` | `624f618a77f98e137f398cd20537dd371bee7fc845b0455d6b372e74f827e23a` |
| `summary.tsv` | `d82a4aa8bbf08adae153e800523a2d0dc748d2dba47c0850faa3ba8956b34711` |

Vérifier l'intégrité de l'archive :

```bash
cd /home/myodo/projects/riscv-heterogeneous-soc-preuves/2026-12-01_regression_2fe7d10
sha256sum -c SHA256SUMS
```

Cette archive est locale à la machine : elle n'est ni sur GitHub ni dans un
clone. La copier vers un autre support si elle doit survivre à la machine.
