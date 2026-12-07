// Minimal design used only to check that Vivado can target a given FPGA part.
// It is not part of the processor and has no pin assignment.
module toolcheck_counter (
    input  wire clk,
    input  wire reset,
    output wire msb
);

    reg [23:0] count_q;

    always @(posedge clk) begin
        if (reset)
            count_q <= 24'd0;
        else
            count_q <= count_q + 24'd1;
    end

    assign msb = count_q[23];

endmodule
