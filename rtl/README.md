# RTL

Synthesizable VHDL-93, one entity per file, file name = entity name. Everything uses `pkg/cpu_pkg.vhd`.

| Folder | Units | Owner |
|---|---|---|
| `pkg/` | `cpu_pkg`: widths, opcodes, control records, select codes | all (team PR) |
| `memory/` | `memory`, `addr_sel` | A |
| `fetch/` | `pc_unit`, `pc_control`, `vector_addr`, `int_reset_halt`, `bht` | A |
| `decode/` | `instr_sel`, `control_unit`, `register_file`, `hazard_unit` | B |
| `execute/` | `alu`, `forwarding_unit`, `ccr_unit`, `branch_unit`, `sp_unit`, `addr_calc` | C |
| `mem_wb/` | `mem_stage`, `wb_stage` | D |
| `pipeline_regs/` | `if_id_reg` (A), `id_ex1_reg` (B), `ex1_ex2_reg`, `ex2_mem_reg` (C), `mem_wb_reg` (D) | |
| `top/` | `processor`: integration | D + all |

Each file starts with a header: owner, status (`SKELETON` / `DONE`), description and a TODO list taken from the design. **The entity ports are the contract between us.** If you must change a port, tell the person on the other side and fix both in the same PR.

Rules: see [CONTRIBUTING.md](../CONTRIBUTING.md) §2–3.
