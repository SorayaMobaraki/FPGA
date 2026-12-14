`timescale 1ns/1ps

// SORAYA SoC integration.
// Connects the RV32I CPU, instruction ROM, and data RAM.

module soraya_soc_top #(
    parameter string PROGRAM_FILE = ""
) (
    input  logic        clk,
    input  logic        reset,

    output logic [31:0] debug_pc,
    output logic        illegal_instr,
    output logic        misaligned,
    output logic        access_invalid
);

    logic [31:0] instruction;

    logic [31:0] memory_address;
    logic [31:0] memory_write_data;
    logic [31:0] memory_read_data;
    logic [3:0]  memory_byte_enable;

    // Instruction ROM.
    instruction_memory #(
        .INIT_FILE(PROGRAM_FILE)
    ) u_imem (
        .address(debug_pc),
        .instruction(instruction)
    );

    // SORAYA RV32I CPU.
    soraya_cpu u_cpu (
        .clk(clk),
        .reset(reset),

        .instruction_address(debug_pc),
        .instruction(instruction),

        .memory_address(memory_address),
        .memory_write_data(memory_write_data),
        .memory_byte_enable(memory_byte_enable),
        .memory_read_data(memory_read_data),

        .illegal_instr(illegal_instr),
        .misaligned(misaligned),
        .access_invalid(access_invalid)
    );

    // Data RAM.
    data_memory u_dmem (
        .clk(clk),
        .reset(reset),

        .address(memory_address),
        .write_data(memory_write_data),

        // Prevent invalid instructions from writing memory.
        .byte_enable(
            (!illegal_instr && !misaligned && !access_invalid)
                ? memory_byte_enable
                : 4'b0000
        ),

        .read_data(memory_read_data)
    );

endmodule

