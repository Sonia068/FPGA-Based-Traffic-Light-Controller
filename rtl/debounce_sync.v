// =====================================================================
// debounce_sync.v — 2-FF synchronizer + tick-based debouncer
//
// Takes an asynchronous input (pushbutton, loop sensor), synchronizes
// it into the clk domain with a 2-FF chain, then requires the signal
// to be stable for TICKS consecutive `tick` pulses before accepting
// the new level. Produces:
//   level - debounced, glitch-free level
//   pulse - single-tick pulse on the rising edge of `level`
// =====================================================================
module debounce_sync #(
    parameter integer TICKS = 3   // stability window, in tick periods
)(
    input  wire clk,
    input  wire rst_n,
    input  wire tick,         // shared sample enable from clk_en
    input  wire async_in,
    output reg  pulse,
    output reg  level
);

    // 2-flip-flop synchronizer
    reg s1, s2;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            s1 <= 1'b0;
            s2 <= 1'b0;
        end else begin
            s1 <= async_in;
            s2 <= s1;
        end
    end

    localparam integer CW = (TICKS <= 1) ? 1 : $clog2(TICKS+1);
    reg [CW-1:0] db_cnt;
    reg          candidate;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            db_cnt    <= {CW{1'b0}};
            candidate <= 1'b0;
            level     <= 1'b0;
            pulse     <= 1'b0;
        end else begin
            pulse <= 1'b0;
            if (tick) begin
                if (s2 == candidate) begin
                    // input agrees with the candidate value -> count up
                    if (db_cnt == TICKS) begin
                        if (level != candidate) begin
                            level <= candidate;
                            pulse <= candidate; // pulse only on 0->1 transition
                        end
                    end else begin
                        db_cnt <= db_cnt + 1'b1;
                    end
                end else begin
                    // input disagrees -> restart the count on the new value
                    candidate <= s2;
                    db_cnt    <= {CW{1'b0}};
                end
            end
        end
    end

endmodule
