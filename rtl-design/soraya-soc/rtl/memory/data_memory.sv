`timescale 1ns/1ps

// 256-byte data RAM.
// 64 words, each 32 bits wide.
// Supports byte-enabled writes and asynchronous reads.

module data_memory (
    input  logic        clk,
    input  logic        reset,
    input  logic [31:0] address,
    input  logic [31:0] write_data,
    input  logic [3:0]  byte_enable,
    output logic [31:0] read_data
);

    logic [31:0] ram [0:63];

    // Initialize RAM to zero for simulation.
    initial begin
        for (int i = 0; i < 64; i++)
            ram[i] = 32'd0;
    end

    // Asynchronous word read.
    always_comb begin
        read_data = 32'd0;

        if (address < 32'd256)
            read_data = ram[address[7:2]];
    end

    // Synchronous writes.
    always_ff @(posedge clk) begin
        // Reset disables writes but does not erase RAM.
        if (!reset && (address < 32'd256)) begin
            for (int lane = 0; lane < 4; lane++) begin
                if (byte_enable[lane])
                    ram[address[7:2]][8*lane +: 8]
                        <= write_data[8*lane +: 8];
            end
        end
    end

endmodule

