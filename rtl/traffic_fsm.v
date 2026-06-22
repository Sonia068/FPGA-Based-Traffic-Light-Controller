// =====================================================================
// traffic_fsm.v — Core traffic-light Moore FSM
//
// States (Step 5 of the design doc):
//   S_NS_G          North-South Green   / East-West Red
//   S_NS_Y          North-South Yellow  / East-West Red
//   S_ALL_RED1      All red (clearance after NS phase)
//   S_EW_G          East-West Green     / North-South Red
//   S_EW_Y          East-West Yellow    / North-South Red
//   S_ALL_RED2      All red (clearance after EW phase)
//   S_PED_WALK      All red for cars, WALK lit for pedestrians
//   S_PED_CLEAR     All red for cars, DON'T WALK flashing clearance
//   S_EMERG_ALL_RED All red, held while `emergency` is asserted
//   S_NIGHT_FLASH   Flashing amber on main road, flashing red on side road
//
// Safety invariant (also checked in the testbench): NS green/yellow and
// EW green/yellow are never asserted at the same time.
// =====================================================================
`include "params.vh"

module traffic_fsm #(
    parameter MAIN_IS_NS = 1,     // which road is "main" during night flash
    parameter TICK_HZ    = 10
)(
    input  wire clk,
    input  wire rst_n,
    input  wire tick,

    input  wire veh_ns,
    input  wire veh_ew,
    input  wire ped_pulse,
    input  wire emergency,
    input  wire night_mode,

    output reg  ns_g, ns_y, ns_r,
    output reg  ew_g, ew_y, ew_r,
    output reg  ped_walk, ped_dontwalk,

    output reg [3:0] state_id   // debug/dashboard export of current state
);

    // ---------------------------------------------------------------
    // State encoding (plain localparams -> works on any Verilog tool)
    // ---------------------------------------------------------------
    localparam S_NS_G          = 4'd0;
    localparam S_NS_Y          = 4'd1;
    localparam S_ALL_RED1      = 4'd2;
    localparam S_EW_G          = 4'd3;
    localparam S_EW_Y          = 4'd4;
    localparam S_ALL_RED2      = 4'd5;
    localparam S_PED_WALK      = 4'd6;
    localparam S_PED_CLEAR     = 4'd7;
    localparam S_EMERG_ALL_RED = 4'd8;
    localparam S_NIGHT_FLASH   = 4'd9;

    reg [3:0] state, state_n;

    // ---------------------------------------------------------------
    // Seconds -> ticks helper
    // ---------------------------------------------------------------
    function [15:0] SEC;
        input integer s;
        begin
            SEC = s * TICK_HZ;
        end
    endfunction

    // ---------------------------------------------------------------
    // Shared timer
    // ---------------------------------------------------------------
    reg  [15:0] wait_ticks;
    reg         start_t;
    wire        busy_t;

    timer u_timer (
        .clk          (clk),
        .rst_n        (rst_n),
        .tick         (tick),
        .start        (start_t),
        .ticks_to_run (wait_ticks),
        .busy         (busy_t)
    );

    // A timed wait is "done" the cycle after busy_t falls, but we only
    // ever sample busy_t==0 outside of the same cycle we asserted
    // start_t, so this simple level check is safe given the FSM below
    // always re-asserts start_t exactly once per state entry.
    reg started; // tracks whether start_t has been issued for this state

    // ---------------------------------------------------------------
    // Pedestrian request latch — set on button pulse, cleared once
    // the WALK phase has been fully served.
    // ---------------------------------------------------------------
    reg ped_req_latched;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            ped_req_latched <= 1'b0;
        else if (ped_pulse)
            ped_req_latched <= 1'b1;
        else if (state == S_PED_CLEAR && state_n != S_PED_CLEAR)
            ped_req_latched <= 1'b0;
    end

    // ---------------------------------------------------------------
    // Slow blink generator for night-flash mode (~1 Hz toggle from a
    // TICK_HZ tick, independent of the main state timer)
    // ---------------------------------------------------------------
    localparam integer BLINK_DIV = (TICK_HZ >= 2) ? (TICK_HZ / 2) : 1;
    reg [15:0] blink_cnt;
    reg        blink;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            blink_cnt <= 16'd0;
            blink     <= 1'b0;
        end else if (tick) begin
            if (blink_cnt == BLINK_DIV-1) begin
                blink_cnt <= 16'd0;
                blink     <= ~blink;
            end else begin
                blink_cnt <= blink_cnt + 1'b1;
            end
        end
    end

    // ---------------------------------------------------------------
    // State register — emergency and night-mode preempt at top level
    // ---------------------------------------------------------------
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            state <= S_NS_G;
        else if (emergency)
            state <= S_EMERG_ALL_RED;
        else if (night_mode)
            state <= S_NIGHT_FLASH;
        else
            state <= state_n;
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            started <= 1'b0;
        else if (state != state_n)
            started <= 1'b0;          // entering a new state: arm start_t
        else if (start_t)
            started <= 1'b1;
    end

    // ---------------------------------------------------------------
    // Next-state / output logic
    // ---------------------------------------------------------------
    always @(*) begin
        // Defaults every cycle
        state_n      = state;
        start_t      = 1'b0;
        wait_ticks   = 16'd0;
        ns_g = 1'b0; ns_y = 1'b0; ns_r = 1'b0;
        ew_g = 1'b0; ew_y = 1'b0; ew_r = 1'b0;
        ped_walk = 1'b0; ped_dontwalk = 1'b0;

        case (state)
            // ----------------------------------------------------------
            S_NS_G: begin
                ns_g = 1'b1; ew_r = 1'b1; ped_dontwalk = 1'b1;
                if (!started) begin
                    start_t    = 1'b1;
                    wait_ticks = SEC(`T_GREEN_MIN_S);
                end else if (!busy_t && (ped_req_latched || veh_ew)) begin
                    state_n = S_NS_Y;
                end
            end

            S_NS_Y: begin
                ns_y = 1'b1; ew_r = 1'b1; ped_dontwalk = 1'b1;
                if (!started) begin
                    start_t    = 1'b1;
                    wait_ticks = SEC(`T_YELLOW_S);
                end else if (!busy_t) begin
                    state_n = S_ALL_RED1;
                end
            end

            S_ALL_RED1: begin
                ns_r = 1'b1; ew_r = 1'b1; ped_dontwalk = 1'b1;
                if (!started) begin
                    start_t    = 1'b1;
                    wait_ticks = SEC(`T_ALLRED_S);
                end else if (!busy_t) begin
                    state_n = ped_req_latched ? S_PED_WALK : S_EW_G;
                end
            end

            // ----------------------------------------------------------
            S_EW_G: begin
                ew_g = 1'b1; ns_r = 1'b1; ped_dontwalk = 1'b1;
                if (!started) begin
                    start_t    = 1'b1;
                    wait_ticks = SEC(`T_GREEN_MIN_S);
                end else if (!busy_t && (ped_req_latched || veh_ns)) begin
                    state_n = S_EW_Y;
                end
            end

            S_EW_Y: begin
                ew_y = 1'b1; ns_r = 1'b1; ped_dontwalk = 1'b1;
                if (!started) begin
                    start_t    = 1'b1;
                    wait_ticks = SEC(`T_YELLOW_S);
                end else if (!busy_t) begin
                    state_n = S_ALL_RED2;
                end
            end

            S_ALL_RED2: begin
                ns_r = 1'b1; ew_r = 1'b1; ped_dontwalk = 1'b1;
                if (!started) begin
                    start_t    = 1'b1;
                    wait_ticks = SEC(`T_ALLRED_S);
                end else if (!busy_t) begin
                    state_n = ped_req_latched ? S_PED_WALK : S_NS_G;
                end
            end

            // ----------------------------------------------------------
            S_PED_WALK: begin
                ns_r = 1'b1; ew_r = 1'b1; ped_walk = 1'b1;
                if (!started) begin
                    start_t    = 1'b1;
                    wait_ticks = SEC(`T_WALK_S);
                end else if (!busy_t) begin
                    state_n = S_PED_CLEAR;
                end
            end

            S_PED_CLEAR: begin
                ns_r = 1'b1; ew_r = 1'b1;
                ped_dontwalk = blink;          // flashing DON'T WALK
                if (!started) begin
                    start_t    = 1'b1;
                    wait_ticks = SEC(`T_PED_CLEAR_S);
                end else if (!busy_t) begin
                    state_n = S_NS_G;           // resume the normal cycle
                end
            end

            // ----------------------------------------------------------
            S_EMERG_ALL_RED: begin
                ns_r = 1'b1; ew_r = 1'b1; ped_dontwalk = 1'b1;
                // Held here by the state register as long as `emergency`
                // is asserted; falls through to S_NS_G via state_n once
                // `emergency` deasserts (state register stops forcing it).
                state_n = S_NS_G;
            end

            // ----------------------------------------------------------
            S_NIGHT_FLASH: begin
                ped_dontwalk = 1'b1;
                if (MAIN_IS_NS) begin
                    ns_y = blink;  ns_r = 1'b0;    // main road: flashing amber
                    ew_r = blink;  ew_y = 1'b0;    // side road: flashing red
                end else begin
                    ew_y = blink;  ew_r = 1'b0;
                    ns_r = blink;  ns_y = 1'b0;
                end
                // Held here by the state register while night_mode==1;
                // falls through once it deasserts.
                state_n = S_NS_G;
            end

            default: state_n = S_NS_G;
        endcase
    end

    always @(*) state_id = state;

endmodule
