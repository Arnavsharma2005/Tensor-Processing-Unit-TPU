#!/usr/bin/env bash
# Synthesise tpu_core to Sky130 three ways and report cell area.
# Set YOSYS to choose a binary, e.g. YOSYS=yowasp-yosys. The "yosys-booth" row
# needs a Yosys version with "synth -booth" and is skipped otherwise.
set -eu
cd "$(dirname "$0")/.."
YOSYS=${YOSYS:-yosys}
URL=https://raw.githubusercontent.com/The-OpenROAD-Project/OpenROAD-flow-scripts/master/flow/platforms/sky130hd/lib/sky130_fd_sc_hd__tt_025C_1v80.lib
B=build/compare
mkdir -p $B
[ -f $B/full.lib ] || curl -fL -o $B/full.lib "$URL"
[ -f $B/sky130.lib ] || python3 compare/prune_lib.py $B/full.lib $B/sky130.lib
RTL="$(ls rtl/module/*.v | tr '\n' ' ') rtl/topmodule/tpu_core.v"

run() { # name, read_verilog options, synth options
    cat > $B/$1.ys <<EOF
read_liberty -lib $B/sky130.lib
read_verilog $2 $RTL
synth -top tpu_core -flatten $3
dfflibmap -liberty $B/sky130.lib
abc -liberty $B/sky130.lib -D 10000 -script compare/abc.scr
opt_clean -purge
check -assert
tee -o $B/$1.stat stat -liberty $B/sky130.lib
write_verilog -noattr -noexpr $B/$1.v
EOF
    if $YOSYS -l $B/$1.log -s $B/$1.ys > $B/$1.out 2>&1; then
        area=$(grep 'Chip area' $B/$1.stat | tail -1 | awk '{print $NF}')
        delay=$(grep -ohE 'Delay = *[0-9.]+ ps' $B/$1.log $B/$1.out | tail -1 | grep -oE '[0-9.]+' || true)
        printf '%-12s area %10.0f um^2   logic delay %s ps\n' "$1" "$area" "${delay:-n/a}"
    else
        printf '%-12s skipped (see %s)\n' "$1" "$B/$1.log"
    fi
}
$YOSYS -V | tail -1
run baseline    ""           ""
run booth       "-DUSE_BOOTH" ""
run yosys-booth ""           "-booth"
