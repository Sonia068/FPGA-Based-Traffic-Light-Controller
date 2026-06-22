# Project report — FPGA-Based Traffic Light Controller

## 1. Objective

Design and verify a parameterizable traffic light controller for a
4-way intersection using a Verilog finite-state machine, supporting
vehicle demand, a pedestrian WALK request, emergency vehicle
pre-emption, a night flashing mode, debounced inputs, and a
clock-enable divider for timing.

## 2. FSM design

The controller is implemented as a 10-state Moore machine
(`rtl/traffic_fsm.v`). Outputs depend only on the current state, which
keeps the design glitch-free on output transitions and easy to reason
about for safety.

```
        ┌────────────┐ extend on demand  ┌────────────┐
   ┌───▶│   S_NS_G   │──────────────────▶│   S_NS_Y   │
   │    └────────────┘                   └─────┬──────┘
   │                                            ▼
   │                                     ┌────────────┐
   │                                     │ S_ALL_RED1 │
   │                                     └─────┬──────┘
   │                          ped req? ───┐     │ no ped req
   │                                      ▼     ▼
   │                              ┌────────────┐ ┌────────────┐
   │                              │ S_PED_WALK │ │   S_EW_G   │
   │                              └─────┬──────┘ └─────┬──────┘
   │                                    ▼               ▼
   │                              ┌────────────┐ ┌────────────┐
   │                              │S_PED_CLEAR │ │   S_EW_Y   │
   │                              └─────┬──────┘ └─────┬──────┘
   │                                    │               ▼
   │                                    │        ┌────────────┐
   │                                    │        │ S_ALL_RED2 │
   │                                    │        └─────┬──────┘
   └────────────────────────────────────┴───────────────┘
                     (resumes at S_NS_G)

   any state ──emergency──▶ S_EMERG_ALL_RED ──(emergency low)──▶ S_NS_G
   any state ──night_mode─▶ S_NIGHT_FLASH   ──(night_mode low)─▶ S_NS_G
```

### State table

| # | State | NS | EW | Ped | Default duration | Exit condition |
|---|---|---|---|---|---|---|
| 0 | S_NS_G | G | R | Don't walk | 12 s (min) | ped request or EW demand, after min green |
| 1 | S_NS_Y | Y | R | Don't walk | 3 s | timer expiry |
| 2 | S_ALL_RED1 | R | R | Don't walk | 1 s | timer expiry |
| 3 | S_EW_G | R | G | Don't walk | 12 s (min) | ped request or NS demand, after min green |
| 4 | S_EW_Y | R | Y | Don't walk | 3 s | timer expiry |
| 5 | S_ALL_RED2 | R | R | Don't walk | 1 s | timer expiry |
| 6 | S_PED_WALK | R | R | Walk | 8 s | timer expiry |
| 7 | S_PED_CLEAR | R | R | Flashing don't walk | 3 s | timer expiry, clears ped latch |
| 8 | S_EMERG_ALL_RED | R | R | Don't walk | held | `emergency` deasserted |
| 9 | S_NIGHT_FLASH | flash | flash | Don't walk | held | `night_mode` deasserted |

### Output encoding

Each lamp is an independent active-high signal (`ns_g, ns_y, ns_r, ew_g,
ew_y, ew_r, ped_walk, ped_dontwalk`) rather than a packed code, so the
"never both directions green" property can be checked directly as
`!((ns_g||ns_y) && (ew_g||ew_y))` — exactly what the testbench's safety
monitor asserts on every clock edge.

## 3. RTL structure

| Module | Responsibility |
|---|---|
| `clk_en.v` | Generates a 10 Hz tick from the board clock, single clock domain |
| `debounce_sync.v` | 2-FF synchronizer + tick-counted debounce for each async input |
| `timer.v` | Generic tick-driven down counter used by the FSM for all phase timing |
| `traffic_fsm.v` | The state register, next-state logic, and output decode |
| `top.v` | Wires everything together and exposes board-level ports |

## 4. Testbench

`tb/traffic_tb.v` drives `top` with an accelerated clock, releases
reset, then exercises vehicle demand, a pedestrian press, an emergency
pulse, and night mode in sequence. A continuously-running monitor halts
simulation with a `FATAL` message the instant NS and EW are both
green/yellow, which is the core safety property of the design. Every
state transition is printed with a timestamp and lamp values so the
console log doubles as a readable transcript for the project report.

## 5. Waveform results

Run `bash scripts/run_sim.sh` to produce `waveforms/traffic.vcd`, then
open it in GTKWave. Expected to observe, in order: reset release at
`S_NS_G`, a full NS→all-red→EW→all-red cycle, insertion of
`S_PED_WALK`/`S_PED_CLEAR` after a pedestrian press, a jump to
`S_EMERG_ALL_RED` during the emergency pulse with automatic resumption
at `S_NS_G`, and flashing behavior in `S_NIGHT_FLASH` while
`night_mode` is held high.

*(Insert your captured waveform screenshot here once you've run the simulation.)*

## 6. FPGA implementation summary

The same RTL synthesizes unchanged for either a Xilinx Artix-7 board
(`constraints/nexys_a7.xdc`, Vivado or `synth_xilinx` in Yosys) or a
Lattice iCE40 board (`constraints/icebreaker.pcf`, `synth_ice40` +
nextpnr). Board LEDs are mapped directly to the 8 lamp outputs plus an
optional 4-bit `STATE_ID` debug bus.

## 7. Conclusion

The controller demonstrates a complete, safety-checked digital design
flow: a formally-stated FSM, modular sequential/combinational RTL,
input conditioning for real-world signals, self-checking verification
with waveform evidence, and a synthesizable path to real FPGA hardware
— while remaining fully demonstrable through simulation and the
included dashboard for anyone without a physical board.
