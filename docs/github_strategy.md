# GitHub strategy

## Suggested repository name
`fpga-traffic-light-controller`

## Suggested description
"4-way intersection traffic light controller in Verilog — FSM design,
self-checking testbench, FPGA-ready RTL, and a no-hardware-required
browser dashboard."

## Suggested topics/tags
`verilog` `fpga` `digital-design` `vlsi` `finite-state-machine`
`rtl` `verification` `icarus-verilog` `vivado` `yosys`

## Suggested commit plan

1. `chore: project scaffold and folder structure`
2. `feat: clock-enable divider and debounce/sync modules`
3. `feat: tick-driven timer module`
4. `feat: traffic light FSM (core controller)`
5. `feat: top-level integration for FPGA targets`
6. `test: self-checking testbench with safety monitor`
7. `build: Yosys synthesis script and FPGA pin constraints`
8. `feat: browser dashboard for hardware-free demonstration`
9. `docs: README, project report, interview prep`
10. `docs: add waveform/simulation screenshots` (after you run the sim locally)

## What to upload alongside the code

- `waveforms/traffic.vcd` (or a PNG screenshot of it from GTKWave)
- `simulation/sim_log.txt` (the testbench console transcript)
- A screen recording or screenshot of `dashboard/index.html` running
- Yosys `stat` output / Vivado synthesis & implementation summary, if you ran them
- A photo or short video of the FPGA board, if you have hardware

Keep generated build artifacts (`*.vcd`, `*.out`, `*.bit`, `*.json`,
vendor logs) out of version control per `.gitignore` — commit a
representative sample (one waveform, one log) for proof-of-work
instead of regenerating files on every run.
