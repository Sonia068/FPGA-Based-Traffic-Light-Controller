// =====================================================================
// timer.v — Tick-driven down counter
//
// Loads `ticks_to_run` on `start` and counts down by one on every
// `tick` while busy. `busy` deasserts the tick AFTER the count that
// brings it to zero, i.e. the timer is "busy" for exactly
// (ticks_to_run + 1) ticks including the load cycle, giving the FSM a
// clean busy->idle edge to key off of.
// =====================================================================
module timer (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        tick,
    input  wire        start,
    input  wire [15:0] ticks_to_run,
    output reg         busy
);

    reg [15:0] count;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            count <= 16'd0;
            busy  <= 1'b0;
        end else if (start) begin
            count <= ticks_to_run;
            busy  <= 1'b1;
        end else if (busy && tick) begin
            if (count == 16'd0)
                busy <= 1'b0;
            else
                count <= count - 1'b1;
        end
    end

endmodule
