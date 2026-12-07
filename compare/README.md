# Booth multiplier comparison

`rtl/module/mac.v` infers its multiplier from `a * b`. Defining `USE_BOOTH` replaces it with `booth_mult8`, a radix-4 Booth multiplier. This folder measures the effect on the whole `tpu_core`.

## Results

Sky130 `sky130_fd_sc_hd`, typical corner, cell area after synthesis and before layout:

| Version | Yosys 0.33 | Yosys 0.71 |
|---|---|---|
| Baseline (`a * b`) | 83,091 um^2 | 76,867 um^2 |
| `USE_BOOTH` | 70,088 um^2 (-15.6%) | 68,660 um^2 (-10.7%) |
| Yosys built-in (`synth -booth`) | not available | 64,837 um^2 (-15.6%) |

ABC's estimate of the longest logic path, Yosys 0.33: 5.09 ns baseline, 5.47 ns with `USE_BOOTH` (+7.5%). It ignores wires, clock skew and flip-flop timing.

## What this shows

- The hand-written Booth multiplier is smaller than the default inferred one, but slightly slower.
- Yosys's own Booth mapping is smaller still. One likely reason is that `booth_mult8` sign-extends every partial product to 16 bits and negates with a full adder.
- The size of the saving depends on the tool version, so quote the version with the number.

Place and route has not been rerun. The files in `gds/`, `signoff/`, `routing/` and `reports/` are from the original baseline design.

## Verification

With `USE_BOOTH`, `tb_mac`, `tb_systolic_array` (352 checks) and `tb_tpu_core` (768 checks) all pass. `tb_booth_mult8` covers all 65,536 operand pairs. The Yosys 0.33 Booth netlist also passes `tb_tpu_core` in zero-delay simulation.

## Run it

```
bash compare/compare.sh
YOSYS=yowasp-yosys bash compare/compare.sh    # pip install yowasp-yosys

iverilog -g2005 -DUSE_BOOTH -o tpu.out rtl/module/*.v rtl/topmodule/tpu_core.v \
    verif/functionalVerification/topmodule/tb_tpu_core.v && vvp tpu.out
```
