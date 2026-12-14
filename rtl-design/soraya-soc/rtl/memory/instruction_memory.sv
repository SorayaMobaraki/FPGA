`timescale 1ns/1ps

// 256-byte instruction ROM.
// 64 instructions, each 32 bits wide.
// Asynchronous read supports the current single-cycle CPU.

module instruction_memory #(
    parameter string INIT_FILE = ""
) (
    input  logic [31:0] address,
    output logic [31:0] instruction
);

    logic [31:0] rom [0:63];

    initial begin
        // Initialize unused locations to NOP.
        for (int i = 0; i < 64; i++)
            rom[i] = 32'h00000013;

        // Load RISC-V machine code from a hex file.
        if (INIT_FILE != "")
            $readmemh(INIT_FILE, rom);
    end

    always_comb begin
        // Default instruction is NOP.
        instruction = 32'h00000013;

        // ROM address must be in range and word aligned.
        if ((address < 32'd256) &&
            (address[1:0] == 2'b00))
            instruction = rom[address[7:2]];
    end

endmodule

