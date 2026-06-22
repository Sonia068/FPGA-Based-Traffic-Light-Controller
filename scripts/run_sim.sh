#!/usr/bin/env bash
# =====================================================================
# run_sim.sh — Compile and run the testbench with Icarus Verilog
#
# Usage:  bash scripts/run_sim.sh
# Requires: iverilog, vvp  (install: sudo apt install iverilog)
# Optional: gtkwave waveforms/traffic.vcd   (to view the dump)
# =====================================================================
set -e
cd "$(dirname "$0")/.."
mkdir -p waveforms simulation

iverilog -g2005 -I rtl -o simulation/traffic_sim.out \
    rtl/clk_en.v rtl/debounce_sync.v rtl/timer.v rtl/traffic_fsm.v rtl/top.v \
    tb/traffic_tb.v

vvp simulation/traffic_sim.out | tee simulation/sim_log.txt

echo
echo "Waveform written to waveforms/traffic.vcd"
echo "Log written to simulation/sim_log.txt"
echo "Open the waveform with: gtkwave waveforms/traffic.vcd"
