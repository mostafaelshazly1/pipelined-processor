// gen.js: builds the simcheck fixtures from the reference simulator.
//   node tools/simcheck/gen.js <Pipeline_simulator.html> <out_dir> <suite>
// Suites: quick (default), sweep, reset, all.
// For every run it writes <name>.mem (4096 hex words, assembled by the simulator),
// <name>.cfg (IN.PORT, cycles to run, INTR cycles) and <name>.exp (the simulator state
// after every cycle: cycle PC R0..R7 SP ZNC Halt OUT.PORT), plus list.txt
// ("<name> <dyn 0/1> <mid-run reset cycle, 0 = none>").
'use strict';
const fs = require('fs'), path = require('path');
const [html, out, suite = 'quick'] = process.argv.slice(2);
const src = fs.readFileSync(html, 'utf8');
const a0 = src.indexOf('/* ===== CORE START'), s0 = src.indexOf('const S = ['), s1 = src.indexOf('\n];', s0) + 3;
if (a0 < 0 || s0 < 0) throw new Error('simulator markers not found in ' + html);
const api = new Function(src.slice(a0, s1) + '\nreturn {assemble, initState, step, S};')();
const hx = (v, n) => (v >>> 0).toString(16).toUpperCase().padStart(n || 8, '0');

const VEC = '.org 0\n.word main\n.word isr\n.word int0\n.word int1\n.org 0x10\n';
const TAIL = 'isr: INC R7\nRTI\nint0: RTI\nint1: RTI\n';
const prog = (key, code, intAt, inPort) => ({key, code, intAt: intAt || [], inPort: inPort === undefined ? 0x1234 : inPort});
const builtin = api.S.map(p => prog(p.key, p.code, p.intAt, p.inPort));
const byKey = k => builtin.find(p => p.key === k);

function directed() {
  const L = [];
  const ib = byKey('intbranch'), hw = byKey('hwint');
  // Astra round 2: wrong-path HLT + INTR in the flush cycle; INTR held high for 8 cycles
  L.push(prog('reg_wronghlt', ib.code.replace(/INC R2/, 'HLT'), [10], ib.inPort));
  L.push(prog('reg_held', ib.code, [8, 9, 10, 11, 12, 13, 14, 15], ib.inPort));
  for (let c = 2; c <= 26; c++) L.push(prog('hwint_at' + c, hw.code, [c], hw.inPort));
  for (let c = 2; c <= 30; c++) L.push(prog('intbranch_at' + c, ib.code, [c], ib.inPort));
  // Astra round 4: a store takes the port on CALL's word-2 fetch (retry), with INTR anywhere
  const call = VEC + 'main: STD R0, 100(R0)\nNOP\nNOP\nCALL sub\nINC R1\nOUT R1\nHLT\nsub: IADD R1, R1, 10\nRET\n' + TAIL;
  L.push(prog('callretry', call));
  for (let c = 1; c <= 30; c++) L.push(prog('callretry_at' + c, call, [c]));
  // Stores into code: STD overwrites a later INC R2 (header) or LDM's word 2, k NOPs in between
  for (let k = 0; k <= 4; k++) {
    const nops = 'NOP\n'.repeat(k);
    L.push(prog('smc_hdr_k' + k, VEC + `main: LDD R1, 100(R0)\nSTD R1, ${0x14 + k}(R0)\n${nops}INC R2\nOUT R2\nHLT\n` + TAIL));
    L.push(prog('smc_w2_k' + k, VEC + `main: LDD R1, 100(R0)\nSTD R1, ${0x15 + k}(R0)\n${nops}LDM R3, 5\nOUT R3\nHLT\n` + TAIL));
  }
  // Astra rounds 9-10: unused opcodes 10110/10111 decode as a NOP (#24), issued and on a wrong path
  // (taken JZ; static prediction falls through into them). A wrong decode would move SP or write memory.
  const RES = '.word 0xB0000000\n.word 0xB8000000\n';
  L.push(prog('reserved_issued', VEC + 'main: INC R1\n' + RES + 'INC R1\nOUT R1\nHLT\n' + TAIL));
  L.push(prog('reserved_wrongpath', VEC + 'main: AND R1, R1, R0\nJZ skip\n' + RES + RES + 'skip: INC R2\nOUT R2\nHLT\n' + TAIL));
  return L;
}
function sweep() {
  const L = [];
  for (const p of builtin) {
    for (let c = 1; c <= 40; c++) L.push(prog('sw_' + p.key + '_' + c, p.code, [c], p.inPort));
    L.push(prog('sw_' + p.key + '_burst', p.code, [5, 9, 14, 20], p.inPort));
  }
  return L;
}

// Reset suite extra: a 1-cycle reset exactly when a store is in MEM must NOT write memory.
// The program reads M[100] (0) before it stores 7 there, so a leaked write changes the replay.
const RSTSTORE = prog('rststore', VEC + 'main: LDD R1, 100(R0)\nOUT R1\nLDM R2, 7\nSTD R2, 100(R0)\nLDD R3, 100(R0)\nOUT R3\nHLT\n' + TAIL);

const runs = [], list = [];
if (suite === 'quick' || suite === 'all') runs.push(...builtin, ...directed());
if (suite === 'sweep' || suite === 'all') runs.push(...sweep());
const resetBase = (suite === 'reset' || suite === 'all') ? builtin : [];
if (suite === 'reset') runs.push(...builtin);
if (suite === 'reset' || suite === 'all') runs.push(RSTSTORE);
if (!runs.length) throw new Error('unknown suite ' + suite);

fs.mkdirSync(out, {recursive: true});
// Whole-suite INTR statistics (before any ONLY filter), counted per EMITTED run, so a trace that is
// replayed after several reset positions counts once per run. A "sample" is a cycle with INTR high,
// an "edge" a sample whose previous cycle was low (INTR is edge-triggered). Each is classified by the
// simulator state at that cycle: running, sustained halt (must be ignored), or halt cleared by a
// mispredict in that same cycle (a wrong-path HLT: the request is kept, Astra round 2).
// "cmp" = inside the compared trace. "pre" = driven before a mid-run reset (simcheck_tb runs
// cycles 1..RST_AT-1 of the same schedule first); those are not compared, only reset away.
const zero = () => ({run: 0, halt: 0, cleared: 0});
const stat = {cmp: {sample: zero(), edge: zero()}, pre: {sample: zero(), edge: zero()}};
const emit = (name, dyn, rst, pulses) => {
  list.push(`${name} ${dyn} ${rst}`);
  for (const q of pulses) {
    const t = rst > 0 && q.c < rst ? [stat.cmp, stat.pre] : [stat.cmp];   // the prefix replays the start of the trace
    for (const g of t) { g.sample[q.k]++; if (q.edge) g.edge[q.k]++; }
  }
};
for (const p of runs) for (const dyn of [0, 1]) {
  const a = api.assemble(p.code);
  if (a.errors.length) throw new Error(p.key + ': ' + a.errors[0]);
  let s = api.initState(a.mem, a.src, p.inPort, dyn), lines = [], tail = 0, done = false, storeAt = [], pulses = [];
  const ints = new Set(p.intAt), lastPulse = Math.max(0, ...p.intAt);
  // Run until the program has completed (halted, pipeline empty for 4 cycles) AND every
  // requested INTR pulse has been applied, so no pulse falls outside the trace.
  for (let c = 1; c <= 600; c++) {
    const wasHalted = s.halted;
    const r = api.step(s, ints.has(c)); s = r.s;
    if (ints.has(c)) {
      const k = !wasHalted ? 'run' : r.x.taken ? 'cleared' : 'halt';
      pulses.push({c, k, edge: !ints.has(c - 1)});
    }
    if (r.x.memWrite) storeAt.push(c);
    lines.push(`${c} ${hx(s.PC, 3)} ${s.R.map(v => hx(v)).join(' ')} ${hx(s.SP, 3)} ${s.Z}${s.N}${s.C} ${s.halted} ${hx(s.OUT)}`);
    if (s.halted && !s.p1 && !s.p2 && !s.p3 && !s.p4) tail++; else tail = 0;
    if (tail > 3) done = true;
    if (done && c > lastPulse) break;
  }
  if (!done) throw new Error(`${p.key} (dyn ${dyn}) never completes in the simulator: every fixture must end in HLT`);
  if (lines.length <= lastPulse) throw new Error(`${p.key} (dyn ${dyn}): the trace ends at cycle ${lines.length}, before the INTR pulse at cycle ${lastPulse}`);
  const name = `${p.key}_${dyn}`, b = path.join(out, name);
  fs.writeFileSync(b + '.mem', Array.from(a.mem, v => hx(v)).join('\n') + '\n');
  fs.writeFileSync(b + '.cfg', [hx(p.inPort), lines.length, ...p.intAt].join('\n') + '\n');
  fs.writeFileSync(b + '.exp', lines.join('\n') + '\n');
  if (suite !== 'reset') emit(name, dyn, 0, pulses);
  if (resetBase.includes(p)) for (const r of [3, 7, 12, 20]) emit(name, dyn, r, pulses);
  if (p === RSTSTORE) {
    if (storeAt.length !== 1) throw new Error('rststore: expected exactly one store cycle');
    for (const r of [storeAt[0] - 1, storeAt[0]]) emit(name, dyn, r, pulses);   // reset edge during EX2 / MEM of the STD
  }
}
fs.writeFileSync(path.join(out, 'list.txt'), list.join('\n') + '\n');
const f = o => `${o.run} while running, ${o.halt} during a sustained halt (must be ignored), ${o.cleared} while a mispredict clears a wrong-path halt (kept)`;
console.log(`simcheck: ${list.length} runs in suite "${suite}" (whole suite, before any ONLY filter)`);
const sum = o => o.run + o.halt + o.cleared;
console.log(`simcheck: INTR rising edges in compared traces: ${f(stat.cmp.edge)}`);
console.log(`simcheck: INTR high samples in compared traces: ${f(stat.cmp.sample)}`);
if (sum(stat.pre.sample)) console.log(`simcheck: also driven before a mid-run reset (not compared): ${sum(stat.pre.edge)} edges, ${sum(stat.pre.sample)} high samples`);
// Self-check of this accounting (Astra round 7): hwint (INTR 6) and intbranch (INTR 8), x2 builds,
// x4 reset positions -> 16 compared edges; 10 of them are also driven before the reset.
if (suite === 'reset' && (sum(stat.cmp.edge) !== 16 || sum(stat.pre.edge) !== 10))
  throw new Error(`reset suite INTR accounting: ${sum(stat.cmp.edge)} compared / ${sum(stat.pre.edge)} prefix edges, expected 16 / 10`);
