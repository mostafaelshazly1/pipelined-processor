#!/bin/sh
# tools/simcheck/run.sh: compare the RTL with the reference simulator, cycle by cycle.
#   sh tools/simcheck/run.sh [quick|sweep|reset|all]        (from the repo root; default quick)
#   ONLY='^callretry' sh tools/simcheck/run.sh             (only the runs whose NAME matches the regex, e.g. '^basic_0$')
# Needs node and GHDL (VHDL-2008) on PATH. Each suite writes tools/simcheck/out/<suite>/
# (git-ignored), guarded by a lock, so different suites can run at the same time.
# Exit code 0 only if at least one run was compared and every run matched; the first differing
# cycle of each failing run is printed, and its RTL trace (.got) and GHDL log (.ghdl.log) are kept. An assertion from our own sources also fails a run.
set -u
SUITE="${1:-quick}"
case "$SUITE" in quick|sweep|reset|all) ;; *) echo "simcheck: unknown suite '$SUITE' (quick|sweep|reset|all)"; exit 2;; esac
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
OUT="$ROOT/tools/simcheck/out/$SUITE"
mkdir -p "$ROOT/tools/simcheck/out"
if ! mkdir "$OUT.lock" 2>/dev/null; then
  echo "simcheck: another '$SUITE' run holds $OUT.lock (delete it if no run is active)"; exit 2
fi
# One EXIT handler releases the lock; INT/TERM exit first, so a resumed loop can never keep
# writing after the lock is gone.
trap 'rm -rf "$OUT.lock"' EXIT
trap 'echo "simcheck: interrupted"; exit 130' INT
trap 'echo "simcheck: terminated"; exit 143' TERM
rm -rf "$OUT"; mkdir -p "$OUT/work"
cd "$ROOT" || exit 2

echo "simcheck: $(node --version 2>&1 | head -1), $(ghdl --version 2>&1 | head -1)"
node tools/simcheck/gen.js docs/phase2/Pipeline_simulator.html "$OUT" "$SUITE" || exit 2
if [ -n "${ONLY:-}" ]; then
  grep -E -- "$ONLY" /dev/null; if [ $? -eq 2 ]; then echo "simcheck: ONLY='$ONLY' is not a valid regex"; exit 2; fi
  # match the run NAME (first field of "name dyn rst"), so '^basic_0$' works as expected
  awk -v re="$ONLY" '$1 ~ re' "$OUT/list.txt" > "$OUT/list.f"; mv "$OUT/list.f" "$OUT/list.txt"
  echo "simcheck: ONLY='$ONLY' keeps $(wc -l < "$OUT/list.txt" | tr -d ' ') runs"
fi
if [ ! -s "$OUT/list.txt" ]; then echo "simcheck: no runs selected: FAIL"; exit 1; fi

# Snapshot the sources: GHDL re-reads them at every elaboration, so editing the RTL while a long
# suite runs would otherwise change (or break) the runs that are still to come.
mkdir -p "$OUT/src"; SRC=""
for f in $(grep -o 'rtl/[^ ]*\.vhd' sim/compile.do) tools/simcheck/mem_file.vhd tools/simcheck/simcheck_tb.vhd; do
  cp "$f" "$OUT/src/" || exit 2; SRC="$SRC src/$(basename "$f")"
done
# RTL in compile order, then the file-loaded memory architecture (becomes the default binding)
(cd "$OUT" && ghdl -a --std=08 --workdir=work $SRC) || exit 2

cd "$OUT" || exit 2
pass=0; fail=0
while read -r name dyn rst; do
  rm -f prog.mem prog.cfg prog.out prog.cmp
  if ! cp "$name.mem" prog.mem || ! cp "$name.cfg" prog.cfg; then
    echo "simcheck: cannot stage the inputs of $name: stopping"; exit 2
  fi
  g="-gDYN_PRED=false"; [ "$dyn" = 1 ] && g="-gDYN_PRED=true"
  ghdl --elab-run --std=08 --workdir=work simcheck_tb "$g" "-gRST_AT=$rst" >ghdl.log 2>&1
  rc=$?
  [ -f prog.out ] && tr -d '\r' < prog.out > prog.cmp
  tag="$name"; [ "$rst" != 0 ] && tag="$name (1-cycle reset at cycle $rst)"
  # Any assertion fails the run even when the trace matches (e.g. sp_unit's invalid-sp_op check, or
  # a numeric_std metavalue warning in mid-run). Only the IEEE library's warnings up to and including
  # the first (reset) edge at 5 ns are expected and ignored: before it the registers are still 'U',
  # and at it the BHT read sees its counters reset one delta before the PC.
  own=$(grep "(assertion" ghdl.log | grep -v -E "/ieee[^:]*:[0-9]+:[0-9]+:@(0ms|5ns):" | head -3)
  if [ $rc -eq 0 ] && [ -z "$own" ] && [ -f prog.cmp ] && cmp -s prog.cmp "$name.exp"; then
    pass=$((pass + 1)); continue
  fi
  fail=$((fail + 1))
  keep="$name"; [ "$rst" != 0 ] && keep="${name}_rst$rst"
  cp ghdl.log "$keep.ghdl.log"; [ -f prog.cmp ] && cp prog.cmp "$keep.got"
  echo "MISMATCH $tag"
  if [ -n "$own" ]; then
    echo "  design assertion(s); log kept in out/$SUITE/$keep.ghdl.log:"; echo "$own" | sed 's/^/    /'
    if [ $rc -eq 0 ] && [ -f prog.cmp ] && cmp -s prog.cmp "$name.exp"; then echo "  (the trace itself is identical)"; continue; fi
  fi
  if [ $rc -ne 0 ] || [ ! -s prog.cmp ]; then
    echo "  GHDL exit code $rc; log kept in out/$SUITE/$keep.ghdl.log:"; head -5 ghdl.log | sed 's/^/    /'
    continue
  fi
  echo "  columns: cycle PC R0 R1 R2 R3 R4 R5 R6 R7 SP ZNC Halt OUT.PORT"
  ln=$(awk 'NR == FNR { a[FNR] = $0; n = FNR; next } { if (a[FNR] != $0) { print FNR; f = 1; exit } } END { if (!f) print n + 1 }' prog.cmp "$name.exp")
  echo "  RTL       $(sed -n "${ln}p" prog.cmp)"
  echo "  simulator $(sed -n "${ln}p" "$name.exp")"
done < list.txt

echo "simcheck $SUITE: $pass identical, $fail mismatched"
[ "$fail" -eq 0 ] && [ "$pass" -gt 0 ]
