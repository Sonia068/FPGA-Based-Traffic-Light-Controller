# FPGA-Based Traffic Light Controller

![Verilog HDL](https://img.shields.io/badge/HDL-Verilog-blue)
![VLSI](https://img.shields.io/badge/Domain-VLSI-green)
![RTL Design](https://img.shields.io/badge/Design-RTL-orange)
![FSM](https://img.shields.io/badge/Architecture-FSM-red)
![Verification](https://img.shields.io/badge/Verification-Testbench-purple)
![GTKWave](https://img.shields.io/badge/Waveform-GTKWave-blueviolet)
![Status](https://img.shields.io/badge/Status-Complete-brightgreen)
![License](https://img.shields.io/badge/License-MIT-yellow)

---

A parameterizable 4-way intersection traffic light controller built as a
Verilog finite-state machine, with vehicle sensors, a pedestrian WALK
request, emergency pre-emption, night flashing mode, debounced inputs,
and a clock-enable divider for low-power timing.

This repository includes everything needed to run the project two ways:
as an **RTL simulation / FPGA bitstream**, and as a **standalone browser
dashboard** for anyone without FPGA hardware.

## Overview

|              |                                                                                      |
| ------------ | ------------------------------------------------------------------------------------ |
| Language     | Verilog-2001 (Icarus Verilog / Verilator / Vivado / Yosys compatible)                |
| Core block   | `traffic_fsm.v` — a 10-state Moore FSM                                               |
| Inputs       | `veh_ns`, `veh_ew`, `ped_btn`, `emergency`, `night_mode`, `rst_n`                    |
| Outputs      | NS/EW red-yellow-green, pedestrian WALK / DON'T WALK                                 |
| Verified by  | self-checking testbench (`tb/traffic_tb.v`) with a "never both green" safety monitor |
| No hardware? | open `dashboard/index.html` in any browser                                           |

## Problem statement

Real intersections must sequence lights so that conflicting directions
are never simultaneously given right-of-way, while also serving
pedestrian requests, yielding to emergency vehicles, and dimming to a
flashing mode overnight. This project demonstrates how that safety-
critical sequencing is implemented entirely in digital logic, without a
microcontroller or software scheduler.

## VLSI / digital design concepts used

- **Finite state machine (FSM)** — Moore machine, one state per traffic phase
- **Sequential logic** — state register, timers, debounce counters
- **Combinational logic** — next-state and output decode
- **Clock-enable divider** — single clock domain, no gated clocks, easy timing closure
- **Synchronizer + debouncer** — 2-FF synchronization for async board inputs
- **Reset strategy** — asynchronous active-low reset to a known safe state
- **Testbench / self-checking verification** — clocked stimulus + safety assertion
- **Waveform-based verification** — VCD dump inspected in GTKWave

## Architecture

```
clk_50m ──► clk_en (10 Hz tick) ──┐
                                   ▼
rst_btn ──► debounce_sync ×5 ──► traffic_fsm ──► NS_G/Y/R, EW_G/Y/R
 (veh_ns, veh_ew,                    │            PED_WALK / PED_DONT
  ped_btn, emergency,                ▼
  night_mode)                      timer (tick-driven down counter)
```

## FSM design

| State             | NS lamp          | EW lamp        | Pedestrian          | Duration                         |
| ----------------- | ---------------- | -------------- | ------------------- | -------------------------------- |
| `S_NS_G`          | Green            | Red            | Don't walk          | 12 s min, extends on demand      |
| `S_NS_Y`          | Yellow           | Red            | Don't walk          | 3 s                              |
| `S_ALL_RED1`      | Red              | Red            | Don't walk          | 1 s                              |
| `S_EW_G`          | Red              | Green          | Don't walk          | 12 s min, extends on demand      |
| `S_EW_Y`          | Red              | Yellow         | Don't walk          | 3 s                              |
| `S_ALL_RED2`      | Red              | Red            | Don't walk          | 1 s                              |
| `S_PED_WALK`      | Red              | Red            | Walk                | 8 s                              |
| `S_PED_CLEAR`     | Red              | Red            | Flashing don't walk | 3 s                              |
| `S_EMERG_ALL_RED` | Red              | Red            | Don't walk          | held while `emergency` asserted  |
| `S_NIGHT_FLASH`   | Flashing amber\* | Flashing red\* | Don't walk          | held while `night_mode` asserted |

\* main road flashes amber, side road flashes red (configurable via `MAIN_IS_NS`).

A pedestrian press latches a request that is served at the next all-red
clearance interval; emergency and night mode pre-empt the cycle at the
state register and resume normal operation automatically once
deasserted. Full transition logic is in `rtl/traffic_fsm.v`.

## Tools used

- Icarus Verilog / Verilator — simulation
- GTKWave — waveform viewing
- Yosys (+ optionally Vivado / nextpnr) — synthesis
- Any modern web browser — the no-hardware dashboard

## Folder structure

```
FPGA-Traffic-Light-Controller/
├── rtl/            Synthesizable Verilog source
├── tb/             Testbench
├── constraints/    XDC (Xilinx) and PCF (iCE40) pin constraints
├── scripts/        Synthesis and simulation run scripts
├── simulation/     Simulation build output / logs (generated)
├── waveforms/      VCD waveform dumps (generated)
├── dashboard/       Browser-based FSM simulator (no hardware needed)
├── images/         Screenshots for proof-of-work (see checklist below)
├── reports/        Synthesis/implementation reports (generated)
├── docs/           Project report and FSM notes
├── README.md
└── .gitignore
```

## How to simulate

```bash
# Requires iverilog + vvp (sudo apt install iverilog)
bash scripts/run_sim.sh
gtkwave waveforms/traffic.vcd
```

Or paste `rtl/*.v` and `tb/traffic_tb.v` into [EDA Playground](https://www.edaplayground.com/)
with the Icarus Verilog 12.0 toolchain if you don't want to install anything locally.

The testbench prints a transcript of every state transition and halts
immediately with a `FATAL` message if NS and EW are ever both
green/yellow at once — that's the core safety property being checked.

## No FPGA board? Use the dashboard

Open `dashboard/index.html` directly in a browser (no server or build
step required). It re-implements the same FSM in JavaScript with:

- a live top-down intersection view with lit signal heads
- a controller-cabinet style status readout (state, phase timer)
- switches for `veh_ns`, `veh_ew`, `emergency`, `night_mode`, a `ped_btn` press, and reset
- an event log mirroring the testbench transcript
- an adjustable simulation speed

This is intended as your **proof of correct behavior when hardware is
unavailable** — record a short screen capture of it running through a
normal cycle, a pedestrian request, an emergency pre-emption, and night
mode for your README/demo.

## FPGA implementation (if you do have a board)

1. Create a Vivado (or other vendor) project targeting your board.
2. Add all files under `rtl/` as design sources.
3. Add `constraints/nexys_a7.xdc` (or write your own) and edit pin
   numbers to match your board's reference manual.
4. Run synthesis, then implementation, then generate a bitstream.
5. Program the board and exercise the buttons/switches mapped to
   `veh_ns_raw`, `veh_ew_raw`, `ped_btn_raw`, `emergency_raw`, `night_raw`.
6. LEDs mapped to `NS_G/Y/R`, `EW_G/Y/R`, `PED_WALK`, `PED_DONT` show the
   live traffic light state.

For a Lattice iCE40 board, use `constraints/icebreaker.pcf` with
`scripts/synth.ys` swapped to `synth_ice40`, then `nextpnr-ice40` and
`icepack` to generate the bitstream.

## Screenshots / proof-of-work checklist

- [ ] RTL code (e.g. `traffic_fsm.v`) open in an editor
- [ ] Testbench code open in an editor
- [ ] Simulation run / console log
- [ ] Waveform view in GTKWave showing a full NS→EW cycle
- [ ] Dashboard screenshot / short screen capture mid-cycle
- [ ] FSM state diagram (see `docs/report.md`)
- [ ] Synthesis report (Yosys `stat` output or Vivado synthesis summary)
- [ ] Implementation/timing report, if synthesized for a real board
- [ ] FPGA LED photo or video, if hardware is available
- [ ] GitHub repository front page

## Future improvements

- Sensor-based adaptive green extension using measured queue length
- Multi-intersection coordination ("green wave") over UART/SPI
- Real-time-clock-based automatic night-mode scheduling
- AXI-Lite wrapper for control from a soft-core CPU (MicroBlaze/RISC-V)
- Formal verification of the "no conflicting greens" property with SymbiYosys


## 📊 Screenshots

### Controller
![Controller](images/controller.png)

### Dashboard
![Dashboard](images/dashboard.png)

### Waveform initial
![ Waveform initial](images/waveform_initial.png)

### Waveform result
![ Waveform result](images/waveform_result.png)



## Learning outcomes

- Designing and verifying a safety-critical Moore FSM in Verilog
- Managing timing with a tick-based clock-enable scheme instead of
  multiple clock domains
- Synchronizing and debouncing asynchronous real-world inputs
- Writing a self-checking testbench with a continuously running assertion
- Taking a design from RTL through synthesis to FPGA pin constraints


## 🎥 Demo Video

[▶️ Watch Demo Video](https://youtu.be/686576N-2tk)

👉 **Traffic Light Controller using Verilog HDL | FPGA & FSM Based Design**

---

## 👨‍💻 Author

**Sonia Thakur**
- GitHub: [@Sonia068](https://github.com/Sonia068/FPGA-Based-Traffic-Light-Controller.git)
- LinkedIn: https://www.linkedin.com/in/sonia-thakur-6ab93b349/

---

## 📄 License

This project is licensed under the MIT License.

---

⭐ **If you found this project helpful, please give it a star!**

## License

Provided as a learning/course-project template — use and adapt freely.
