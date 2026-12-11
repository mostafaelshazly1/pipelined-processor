# Contributing: the rules we all follow

Short version: **one entity per file, a testbench for every entity, no latches, never push to `main`, open a PR.**

---

## 1. Tools and versions (use exactly these)

| What | Tool | Version / note |
|---|---|---|
| HDL | **VHDL-93** (`vcom -93`) | Quartus 16.1 supports VHDL-2008 only partly, so stay on 93 |
| Simulation | **ModelSim** (Intel FPGA Starter Edition) | the one installed with Quartus 16.1 |
| Synthesis | **Quartus Prime Lite 16.1** (16.1.0.196) + Cyclone V support | device **5CSEMA5F31C6**, default settings |
| Assembler | **Python 3.8+** | standard library only, no `pip install` |
| Schematic | **draw.io** (diagrams.net) | `docs/phase2/Schematic.drawio` |
| Git | GitHub, any client | VS Code, GitHub Desktop or the command line |

## 2. Allowed and not allowed in RTL (`rtl/`)

**Allowed**
- `ieee.std_logic_1164` and `ieee.numeric_std` (`unsigned`, `signed`, `to_unsigned`, `resize`)
- `use work.cpu_pkg.all`: shared types, opcodes, control records
- `rising_edge(clk)`, synchronous reset (`rst` active high)
- `generic` (only `DYN_PRED` so far), `generate`, records, arrays, `case`, `when ... else`, `with ... select`
- Entity instantiation: `u_x : entity work.x port map (...)` (no component declarations)

**Not allowed**
- ❌ `std_logic_arith`, `std_logic_unsigned`, `std_logic_signed` (non-standard)
- ❌ Latches: every combinational process gives **every output a default** at its top, and every `if` has an `else`
- ❌ `falling_edge`, gated clocks, or a second clock
- ❌ `wait`, `after`, `report`, file I/O in RTL (they are for testbenches only)
- ❌ Variables used as registers across clock cycles
- ❌ Changing `cpu_pkg.vhd` without the whole team approving the PR
- ❌ Asynchronous memory reads or resetting the memory array (it stops M10K inference)
- ❌ Any IP core or generated module: we write everything ourselves

## 3. VHDL style

- **One entity per file.** The file name equals the entity name: `alu.vhd` holds `entity alu`. The architecture is `rtl` (in `tb/` it is `sim`).
- **Names:** `lower_snake_case` for everything. Constants are `UPPER_CASE`. Types end in `_t`.
- **Signal prefixes in the top level:** the pipeline register they come out of: `ifid_`, `idex1_`, `exex_`, `exmem_`, `memwb_`, `wb_`. Example: `exex_result`, `memwb_rdst`.
- **Registers** end in `_r` (`pc_r`, `sp_r`). Next values end in `_next`.
- **Instance names** start with `u_`. These names are **required** because the scripts use them: `u_memory`, `u_pc`, `u_regfile`, `u_ccr`, `u_sp`.
- Keep the header block at the top of each file. Update **Status** (`SKELETON` → `DONE`) and remove the TODO items you finished.
- 2-space indent. Comment *why*, not *what*.
- Ports: inputs first, then outputs, with one comment per port saying where it comes from or goes to.

Template for a clocked process:
```vhdl
process (clk)
begin
  if rising_edge(clk) then
    if rst = '1' then
      sp_r <= SP_RESET;
    elsif sp_op = SPOP_DEC then
      sp_r <= std_logic_vector(unsigned(sp_r) - 1);
    elsif sp_op = SPOP_INC then
      sp_r <= std_logic_vector(unsigned(sp_r) + 1);
    end if;
  end if;
end process;
```

## 4. Testbenches (`tb/`)

- **Every RTL entity has `tb/unit/<name>_tb.vhd` and `sim/unit/<name>.do`.** They already exist as skeletons, so fill them in.
- Self-checking: use the `check(condition, "message")` procedure that is already in each testbench. It prints `PASS:` or `FAIL:`, and the last line gives the counts.
- A unit is **done** only when its testbench ends with `0 errors`.
- Cover the normal case, the edge values (0, all ones, 4095, R7…) and every TODO item listed in the testbench header.
- Run it: `do sim/unit/<name>.do` from the repo root.
- New RTL file? Add it to **`sim/compile.do`** and **`quartus/processor.qsf`** in the same PR.

## 5. Git workflow

1. **Never commit to `main` directly.** `main` is protected and must always compile.
2. Take an issue from the board and assign yourself.
3. Create a branch from the latest `main`:
   ```bash
   git checkout main && git pull
   git checkout -b feature/alu            # feature/<unit>, fix/<what>, docs/<what>, test/<what>
   ```
4. Commit small and often. Message format is `<type>(<unit>): <what>`:
   ```
   feat(alu): add one-adder ADD/SUB/INC
   test(alu): carry and shift edge cases
   fix(hazard_unit): no stall in SWAP-B cycle
   docs(team): update status table
   ```
   Types: `feat`, `fix`, `test`, `docs`, `refactor`, `build`.
5. Push and open a **Pull Request** into `main`. Fill in the template and link the issue (`Closes #12`).
6. **One teammate reviews** (the owner of the unit you connect to, if any). Fix the comments, then **Squash and merge**.
7. Delete the branch after merging.

**Never commit:** `work/`, `transcript`, `*.wlf`, `db/`, `incremental_db/`, `output_files/`, `programs/build/`. The `.gitignore` handles these. Do not use `git add -f`.

## 6. Definition of done (for a unit)

- [ ] RTL compiles in ModelSim with `-93` and no warnings you did not read
- [ ] Unit testbench passes: `0 errors`
- [ ] The unit compiles in Quartus with **no inferred latches** (check the warnings)
- [ ] Header Status set to `DONE`, TODO list cleared
- [ ] `README.md` unit status table updated
- [ ] PR reviewed and merged

## 7. When the design changes

The updated report in `docs/phase2/` is our spec. If you need to change it (a new signal, a different bit width), do this:
1. Open an issue labelled `design-change` that says what and why.
2. Agree in the team, update `docs/CONTROL_SIGNALS.md` or `docs/PIPELINE.md` in the same PR.
3. Add one line to `docs/phase2/DESIGN_CHANGES.md`, because the Phase 2 report must list every change after Phase 1.
