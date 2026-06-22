// =====================================================================
// traffic_tb.v — Self-checking testbench
//
// Drives the top module with a sped-up clock so a full normal cycle,
// a pedestrian request, an emergency pre-emption, and night-flash mode
// all complete in well under a second of wall-clock simulation time.
// Asserts the core safety invariant: NS and EW are never both
// green/yellow at the same time.
// =====================================================================
`timescale 1ns/1ps

module traffic_tb;

    // Use a small simulated clock so default 12s/3s/1s timings (at the
    // DUT's internal 10 Hz tick) finish quickly in simulation time.
    // clk_50m here is *not* actually 50 MHz — see CLK_HZ override below.
    localparam integer SIM_CLK_HZ = 1000;     // 1 kHz "clock" for the DUT
    localparam real    CLK_PERIOD_NS = 1.0e9 / SIM_CLK_HZ;

    reg clk = 0;
    reg rst_btn = 1;
    reg veh_ns = 0, veh_ew = 0, ped = 0, emer = 0, night = 0;

    wire NS_G, NS_Y, NS_R, EW_G, EW_Y, EW_R, PW, PD;
    wire [3:0] STATE_ID;

    top #(.CLK_HZ(SIM_CLK_HZ)) DUT (
        .clk_50m      (clk),
        .rst_btn      (rst_btn),
        .veh_ns_raw   (veh_ns),
        .veh_ew_raw   (veh_ew),
        .ped_btn_raw  (ped),
        .emergency_raw(emer),
        .night_raw    (night),
        .NS_G(NS_G), .NS_Y(NS_Y), .NS_R(NS_R),
        .EW_G(EW_G), .EW_Y(EW_Y), .EW_R(EW_R),
        .PED_WALK(PW), .PED_DONT(PD),
        .STATE_ID(STATE_ID)
    );

    always #(CLK_PERIOD_NS/2) clk = ~clk;

    // ---- Safety monitor: never both directions green/yellow ----
    always @(posedge clk) begin
        if ((NS_G || NS_Y) && (EW_G || EW_Y)) begin
            $display("FATAL @ %0t: conflicting right-of-way! NS_G=%b NS_Y=%b EW_G=%b EW_Y=%b",
                      $time, NS_G, NS_Y, EW_G, EW_Y);
            $finish;
        end
    end

    integer state_changes = 0;
    reg [3:0] prev_state;
    always @(posedge clk) begin
        if (STATE_ID !== prev_state) begin
            state_changes = state_changes + 1;
            $display("t=%0t  state=%0d  NS=%b%b%b EW=%b%b%b  PED walk=%b dont=%b",
                      $time, STATE_ID, NS_G, NS_Y, NS_R, EW_G, EW_Y, EW_R, PW, PD);
        end
        prev_state <= STATE_ID;
    end

    initial begin
        $dumpfile("waveforms/traffic.vcd");
        $dumpvars(0, traffic_tb);

        // Release reset
        #(CLK_PERIOD_NS*10) rst_btn = 0;

        // Let one full NS/EW cycle run on minimum timers
        #(CLK_PERIOD_NS*2000);

        // Vehicle + pedestrian demand
        veh_ew = 1;
        #(CLK_PERIOD_NS*500) veh_ew = 0;
        #(CLK_PERIOD_NS*300) ped = 1;
        #(CLK_PERIOD_NS*200) ped = 0;
        #(CLK_PERIOD_NS*3000);

        // Emergency pre-emption
        emer = 1;
        #(CLK_PERIOD_NS*1000) emer = 0;
        #(CLK_PERIOD_NS*2000);

        // Night flashing mode
        night = 1;
        #(CLK_PERIOD_NS*3000) night = 0;
        #(CLK_PERIOD_NS*2000);

        $display("Simulation complete. Observed %0d state transitions.", state_changes);
        $finish;
    end

endmodule
