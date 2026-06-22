// =====================================================================
// clk_en.v — Clock-enable (tick) generator
//
// Generates a single-cycle "tick" pulse at TICK_HZ, derived from the
// board clock CLK_HZ. We deliberately do NOT gate or divide the clock
// itself — everything in this design still runs on the same clock
// domain, and `tick` is just used as a synchronous enable. This keeps
// static timing analysis and CDC trivial.
// =====================================================================
module clk_en #(
    parameter integer CLK_HZ  = 50_000_000,
    parameter integer TICK_HZ = 10            // 10 Hz tick = 100 ms resolution
)(
    input  wire clk,
    input  wire rst_n,
    output reg  tick
);

    localparam integer DIV = CLK_HZ / TICK_HZ;
    localparam integer CW  = (DIV <= 1) ? 1 : $clog2(DIV);

    reg [CW-1:0] cnt;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            cnt  <= {CW{1'b0}};
            tick <= 1'b0;
        end else begin
            tick <= 1'b0;
            if (cnt == DIV-1) begin
                cnt  <= {CW{1'b0}};
                tick <= 1'b1;
            end else begin
                cnt <= cnt + 1'b1;
            end
        end
    end

endmodule
