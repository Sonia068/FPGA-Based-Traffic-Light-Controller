# Interview preparation — FPGA-Based Traffic Light Controller

**1. Explain your project.**
I designed a 4-way intersection traffic light controller as a Verilog
finite-state machine. It cycles North-South and East-West green,
yellow, and red phases, inserts a pedestrian WALK phase on request,
pre-empts to all-red for emergency vehicles, and switches to a
flashing mode at night. I verified it with a self-checking testbench
that asserts the two directions are never both green, and the same RTL
synthesizes for either a Xilinx or Lattice FPGA board.

**2. Which VLSI/digital design concepts does this project use?**
Finite state machine design, sequential and combinational logic, a
clock-enable divider for timing instead of a gated clock, input
synchronization and debouncing, asynchronous reset, parameterized
RTL, self-checking testbenches, and waveform-based verification.

**3. Why use an FSM instead of a simple counter-based sequencer?**
A counter only encodes "how long," not "what's safe to do now." The
FSM explicitly enumerates every legal combination of lights and the
conditions that move between them, which makes illegal states (like
both directions green) structurally impossible to reach rather than
something you have to avoid by careful timing.

**4. Walk me through the main states.**
S_NS_G and S_EW_G are the two green phases, each followed by its own
yellow and an all-red clearance interval. A latched pedestrian request
inserts S_PED_WALK and S_PED_CLEAR after the next all-red. Emergency
and night mode are top-level pre-emptions that hold the controller at
S_EMERG_ALL_RED or S_NIGHT_FLASH until they deassert.

**5. What's the role of the clock and the clock-enable divider?**
The FPGA clock (e.g. 50 MHz) is far too fast for human-visible timing,
so a `clk_en` module produces a single-cycle "tick" pulse at 10 Hz that
the rest of the design uses as a synchronous enable. This keeps
everything in one clock domain, which avoids clock-domain-crossing
issues and simplifies timing closure compared to actually dividing the
clock.

**6. Why debounce and synchronize the inputs?**
Buttons and sensors are asynchronous to the FPGA clock and physically
bounce when pressed. A 2-flip-flop synchronizer removes metastability
risk, and a tick-counted debounce filter requires the input to be
stable for several ticks before it's accepted, so one button press
produces exactly one clean pulse.

**7. What does reset do, and why is it asynchronous?**
`rst_n` is active-low and asynchronous so the controller can be forced
to a known-safe state (`S_NS_G`, all-red transition included)
immediately, without waiting for a clock edge — important for a
safety-relevant system at power-up or after a fault.

**8. How did you verify the design?**
With a Verilog testbench that drives a sped-up clock, releases reset,
then exercises vehicle demand, a pedestrian press, an emergency pulse,
and night mode. A monitor process runs on every clock edge and
immediately halts simulation with an error if NS and EW are ever both
green or yellow — the core safety property — and every state
transition is logged with a timestamp for the waveform/report.

**9. What outputs does the design produce, and how would they map to hardware?**
Eight independent lamp signals (NS red/yellow/green, EW red/yellow/
green, pedestrian WALK/DON'T WALK) plus an optional 4-bit state ID for
debugging. On an FPGA these map directly to LEDs via the board's
constraints file; in simulation they're inspected as waveform traces.

**10. How would you extend this project?**
Add sensor-based adaptive green extension using real queue-length
data, coordinate multiple intersections for a "green wave," drive
night-mode automatically from a real-time clock, wrap the FSM with an
AXI-Lite interface so a soft-core CPU can monitor/override it, and use
formal verification (e.g. SymbiYosys) to prove the no-conflicting-
greens property instead of only checking it in simulation.
