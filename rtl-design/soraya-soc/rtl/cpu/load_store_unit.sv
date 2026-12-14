
`timescale 1ns/1ps
// Simulation time unit = 1 nanosecond.
// Simulation precision = 1 picosecond.

// Define the Load/Store Unit module.
module load_store_unit (

    // 32-bit effective memory address calculated by the ALU.
    input logic [31:0] address,

    // 32-bit data from register rs2 for store instructions.
    input logic [31:0] store_data,

    // 32-bit word returned by data memory for load instructions.
    input logic [31:0] memory_read_data,

    // 1 means the CPU requests a memory read.
    input logic mem_read,

    // 1 means the CPU requests a memory write.
    input logic mem_write,

    // Three-bit instruction field identifying load/store size.
    input logic [2:0] mem_funct3,

    // Word-aligned address sent to memory.
    output logic [31:0] memory_address,

    // Data positioned into the correct memory byte lanes.
    output logic [31:0] memory_write_data,

    // Four bits controlling which memory bytes are written.
    output logic [3:0] memory_byte_enable,

    // Final 32-bit result returned to the CPU register file.
    output logic [31:0] load_data,

    // 1 means the address violates alignment requirements.
    output logic misaligned,

    // 1 means the memory operation itself is invalid.
    output logic access_invalid
);

    // Selects one of four bytes within a 32-bit word.
    logic [1:0] byte_offset;

    // Holds up to 16 selected bits for byte/halfword loads.
    logic [15:0] shifted_read_data;

    // [1:0] extracts the two least significant address bits.
    // These identify the byte position: 0, 1, 2, or 3.
    assign byte_offset = address[1:0];

    // Concatenation operator {} joins bit fields.
    // Keep address bits [31:2] and replace [1:0] with 00.
    // This rounds the address DOWN to a 4-byte boundary.
    assign memory_address = {address[31:2], 2'b00};

    // >> means logical shift right.
    // Multiplying byte_offset by 8 converts bytes into bits.
    // 16'(...) explicitly keeps a 16-bit result.
    // This moves the requested byte/halfword to bit position 0.
    assign shifted_read_data =
        16'(memory_read_data >> (8 * byte_offset));

    // always_comb describes combinational hardware logic.
    // Outputs respond to input changes without a clock.
    always_comb begin

        // Default: no write data.
        memory_write_data = 32'd0;

        // Default: all four byte write enables are disabled.
        memory_byte_enable = 4'b0000;

        // Default: no load result.
        load_data = 32'd0;

        // Default: assume address is aligned.
        misaligned = 1'b0;

        // Default: assume memory operation is valid.
        access_invalid = 1'b0;

        // && is logical AND.
        // Both signals must be 1 for this condition to be true.
        if (mem_read && mem_write) begin

            // A simultaneous read/write request is unsupported.
            access_invalid = 1'b1;
        end

        // || is logical OR.
        // Enter when either read OR write is requested.
        // else if means this runs only if the previous if is false.
        else if (mem_read || mem_write) begin

            // Select the operation based on funct3.
            case (mem_funct3)

                // =========================================
                // BYTE OPERATIONS: LB, LBU, SB
                // =========================================

                // 000 = signed byte load or byte store.
                // 100 = unsigned byte load.
                3'b000, 3'b100: begin

                    // [2] extracts the highest bit of funct3.
                    // mem_funct3[2] = 1 for unsigned loads.
                    // This encoding is invalid for stores.
                    if (mem_write && mem_funct3[2]) begin

                        // Reject invalid store format.
                        access_invalid = 1'b1;
                    end

                    else begin

                        // Prepare a byte store when requested.
                        if (mem_write) begin

                            // << means logical shift left.
                            // 0001 initially enables byte lane 0.
                            // Shifting moves the 1 to the requested lane.
                            //
                            // offset 0: 0001
                            // offset 1: 0010
                            // offset 2: 0100
                            // offset 3: 1000
                            memory_byte_enable =
                                4'b0001 << byte_offset;

                            // << shifts store data LEFT.
                            // Each byte position corresponds to 8 bits.
                            // (8 * byte_offset) gives the shift amount.
                            //
                            // Example:
                            // store_data = 0x000000AB
                            // byte_offset = 2
                            // shift amount = 8 * 2 = 16 bits
                            //
                            // Result = 0x00AB0000
                            //
                            // The byte enable ensures only byte 2
                            // is actually written to memory.
                            memory_write_data =
                                store_data << (8 * byte_offset);
                        end

                        // Prepare a byte load when requested.
                        if (mem_read) begin

                            // == compares values for equality.
                            // 000 identifies LB (signed byte load).
                            if (mem_funct3 == 3'b000)

                                // {} concatenates bit fields.
                                // shifted_read_data[7] is the sign bit.
                                // {24{...}} repeats that bit 24 times.
                                // [7:0] selects the lowest eight bits.
                                //
                                // Example: 0xAB has sign bit 1.
                                // Result = 0xFFFFFFAB.
                                load_data = {
                                    {24{shifted_read_data[7]}},
                                    shifted_read_data[7:0]
                                };

                            // Otherwise this is LBU.
                            else

                                // Prepend 24 zero bits.
                                // This is zero extension.
                                //
                                // Example: 0xAB becomes 0x000000AB.
                                load_data = {
                                    24'd0,
                                    shifted_read_data[7:0]
                                };
                        end
                    end
                end

                // =========================================
                // HALFWORD OPERATIONS: LH, LHU, SH
                // =========================================

                // A halfword contains 16 bits = 2 bytes.
                // 001 = signed halfword load or halfword store.
                // 101 = unsigned halfword load.
                3'b001, 3'b101: begin

                    // byte_offset[0] checks the lowest address bit.
                    // If it is 1, the address is odd.
                    // Halfword addresses must be even.
                    if (byte_offset[0]) begin

                        // Report an alignment error.
                        misaligned = 1'b1;
                    end

                    // Reject the unsigned-load encoding for stores.
                    else if (mem_write && mem_funct3[2]) begin

                        access_invalid = 1'b1;
                    end

                    else begin

                        // Prepare a halfword store.
                        if (mem_write) begin

                            // Start with 0011: enable two byte lanes.
                            // Shift by 0 or 2 byte positions.
                            //
                            // offset 0: 0011
                            // offset 2: 1100
                            memory_byte_enable =
                                4'b0011 << byte_offset;

                            // Shift the 16-bit halfword into
                            // the correct position of the 32-bit word.
                            //
                            // Example:
                            // store_data = 0x0000ABCD
                            // byte_offset = 2
                            // shift amount = 16 bits
                            //
                            // Result = 0xABCD0000
                            memory_write_data =
                                store_data << (8 * byte_offset);
                        end

                        // Prepare a halfword load.
                        if (mem_read) begin

                            // 001 means LH (signed halfword).
                            if (mem_funct3 == 3'b001)

                                // [15] is the halfword sign bit.
                                // Repeat it 16 times.
                                // Append the 16-bit halfword.
                                //
                                // Example:
                                // 0xABCD becomes 0xFFFFABCD.
                                load_data = {
                                    {16{shifted_read_data[15]}},
                                    shifted_read_data[15:0]
                                };

                            // Otherwise this is LHU.
                            else

                                // Add 16 leading zeros.
                                //
                                // Example:
                                // 0xABCD becomes 0x0000ABCD.
                                load_data = {
                                    16'd0,
                                    shifted_read_data[15:0]
                                };
                        end
                    end
                end

                // =========================================
                // WORD OPERATIONS: LW, SW
                // =========================================

                // A word contains 32 bits = 4 bytes.
                // 010 identifies LW or SW.
                3'b010: begin

                    // != means "not equal".
                    // Word addresses must be multiples of 4.
                    // Therefore the two lowest bits must be 00.
                    if (byte_offset != 2'b00) begin

                        misaligned = 1'b1;
                    end

                    else begin

                        // Prepare a full 32-bit word store.
                        if (mem_write) begin

                            // 1111 enables all four memory byte lanes.
                            memory_byte_enable = 4'b1111;

                            // No shift needed for an aligned word.
                            memory_write_data = store_data;
                        end

                        // Prepare a full 32-bit word load.
                        if (mem_read)

                            // Copy the entire word from memory.
                            load_data = memory_read_data;
                    end
                end

                // =========================================
                // INVALID MEMORY FORMAT
                // =========================================

                // default handles any funct3 not listed above.
                default: begin

                    // Report unsupported load/store format.
                    access_invalid = 1'b1;
                end

            endcase
        end
    end

endmodule
// End of the Load/Store Unit module.
