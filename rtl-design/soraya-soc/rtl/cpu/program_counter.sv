
`timescale 1ns/1ps

module program_counter (
    input  logic        clk,
    input  logic        reset,
    input  logic        pc_write,
    input  logic        pc_src,
    input  logic [31:0] pc_target,
    output logic [31:0] pc
);

    logic [31:0] pc_next;

    // Select the next instruction address.
    always_comb begin
        if (pc_src)
            pc_next = pc_target;
        else
            pc_next = pc + 32'd4;
    end

    // Update PC on the rising clock edge.
    always_ff @(posedge clk) begin
        if (reset)
            pc <= 32'b0;
        else if (pc_write)
            pc <= pc_next;
    end

endmodule


