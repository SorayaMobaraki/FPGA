
`timescale 1ns/1ps

module control_unit (
    /* verilator lint_off UNUSEDSIGNAL */
    input logic [31:0] instruction,
    /* verilator lint_on UNUSEDSIGNAL */

    output logic [3:0] alu_op,
    output logic [2:0] imm_sel,
    output logic       alu_src,
    output logic       alu_a_sel,
    output logic       reg_write,
    output logic       mem_read,
    output logic       mem_write,
    output logic [2:0] mem_funct3,
    output logic [1:0] wb_sel,
    output logic       branch,
    output logic [2:0] branch_funct3,
    output logic       jump,
    output logic       illegal_instr
);

    logic [6:0] opcode;
    logic [2:0] funct3;
    logic [6:0] funct7;

    assign opcode = instruction[6:0];
    assign funct3 = instruction[14:12];
    assign funct7 = instruction[31:25];

    // ALU operations:
    // 0 ADD, 1 SUB, 2 AND, 3 OR, 4 XOR
    // 5 SLL, 6 SRL, 7 SRA, 8 SLT, 9 SLTU
    //
    // Immediate selections:
    // 0 I, 1 S, 2 B, 3 U, 4 J
    //
    // Writeback selections:
    // 0 ALU, 1 memory, 2 PC+4, 3 immediate
    //
    // ALU A selection:
    // 0 rs1, 1 PC
    //
    // Memory funct3:
    // 000 LB/SB
    // 001 LH/SH
    // 010 LW/SW
    // 100 LBU
    // 101 LHU

    always_comb begin
        // Default control values
        alu_op        = 4'd0;
        imm_sel       = 3'd0;
        alu_src       = 1'b0;
        alu_a_sel     = 1'b0;
        reg_write     = 1'b0;
        mem_read      = 1'b0;
        mem_write     = 1'b0;
        mem_funct3    = 3'd0;
        wb_sel        = 2'd0;
        branch        = 1'b0;
        branch_funct3 = 3'd0;
        jump          = 1'b0;
        illegal_instr = 1'b0;

        case (opcode)

            // R-type arithmetic instructions
            7'b0110011: begin
                reg_write = 1'b1;

                case ({funct7, funct3})
                    {7'b0000000, 3'b000}: alu_op = 4'd0; // ADD
                    {7'b0100000, 3'b000}: alu_op = 4'd1; // SUB
                    {7'b0000000, 3'b111}: alu_op = 4'd2; // AND
                    {7'b0000000, 3'b110}: alu_op = 4'd3; // OR
                    {7'b0000000, 3'b100}: alu_op = 4'd4; // XOR
                    {7'b0000000, 3'b001}: alu_op = 4'd5; // SLL
                    {7'b0000000, 3'b101}: alu_op = 4'd6; // SRL
                    {7'b0100000, 3'b101}: alu_op = 4'd7; // SRA
                    {7'b0000000, 3'b010}: alu_op = 4'd8; // SLT
                    {7'b0000000, 3'b011}: alu_op = 4'd9; // SLTU
                    default: illegal_instr = 1'b1;
                endcase
            end

            // I-type arithmetic instructions
            7'b0010011: begin
                reg_write = 1'b1;
                alu_src   = 1'b1;

                case (funct3)
                    3'b000: alu_op = 4'd0; // ADDI
                    3'b111: alu_op = 4'd2; // ANDI
                    3'b110: alu_op = 4'd3; // ORI
                    3'b100: alu_op = 4'd4; // XORI
                    3'b010: alu_op = 4'd8; // SLTI
                    3'b011: alu_op = 4'd9; // SLTIU

                    3'b001: begin
                        alu_op = 4'd5; // SLLI
                        if (funct7 != 7'b0000000)
                            illegal_instr = 1'b1;
                    end

                    3'b101: begin
                        if (funct7 == 7'b0000000)
                            alu_op = 4'd6; // SRLI
                        else if (funct7 == 7'b0100000)
                            alu_op = 4'd7; // SRAI
                        else
                            illegal_instr = 1'b1;
                    end

                    default: illegal_instr = 1'b1;
                endcase
            end

            // Load instructions: LB, LH, LW, LBU, LHU
            7'b0000011: begin
                alu_op     = 4'd0;
                alu_src    = 1'b1;
                imm_sel    = 3'd0;
                reg_write  = 1'b1;
                mem_read   = 1'b1;
                mem_funct3 = funct3;
                wb_sel     = 2'd1;

                case (funct3)
                    3'b000, // LB
                    3'b001, // LH
                    3'b010, // LW
                    3'b100, // LBU
                    3'b101: begin end // LHU
                    default: illegal_instr = 1'b1;
                endcase
            end

            // Store instructions: SB, SH, SW
            7'b0100011: begin
                alu_op     = 4'd0;
                alu_src    = 1'b1;
                imm_sel    = 3'd1;
                mem_write  = 1'b1;
                mem_funct3 = funct3;

                case (funct3)
                    3'b000, // SB
                    3'b001, // SH
                    3'b010: begin end // SW
                    default: illegal_instr = 1'b1;
                endcase
            end

            // Conditional branches
            7'b1100011: begin
                imm_sel       = 3'd2;
                branch        = 1'b1;
                branch_funct3 = funct3;

                case (funct3)
                    3'b000: alu_op = 4'd1; // BEQ
                    3'b001: alu_op = 4'd1; // BNE
                    3'b100: alu_op = 4'd8; // BLT
                    3'b101: alu_op = 4'd8; // BGE
                    3'b110: alu_op = 4'd9; // BLTU
                    3'b111: alu_op = 4'd9; // BGEU
                    default: illegal_instr = 1'b1;
                endcase
            end

            // JAL
            7'b1101111: begin
                imm_sel   = 3'd4;
                jump      = 1'b1;
                reg_write = 1'b1;
                wb_sel    = 2'd2;
            end

            // JALR
            7'b1100111: begin
                alu_op    = 4'd0;
                alu_src   = 1'b1;
                imm_sel   = 3'd0;
                jump      = 1'b1;
                reg_write = 1'b1;
                wb_sel    = 2'd2;

                if (funct3 != 3'b000)
                    illegal_instr = 1'b1;
            end

            // LUI: write upper immediate directly
            7'b0110111: begin
                imm_sel   = 3'd3;
                reg_write = 1'b1;
                wb_sel    = 2'd3;
            end

            // AUIPC: PC + upper immediate
            7'b0010111: begin
                alu_op    = 4'd0;
                imm_sel   = 3'd3;
                alu_src   = 1'b1;
                alu_a_sel = 1'b1;
                reg_write = 1'b1;
                wb_sel    = 2'd0;
            end

            default: illegal_instr = 1'b1;

        endcase

        // Illegal instructions cannot update CPU state.
        if (illegal_instr) begin
            reg_write = 1'b0;
            mem_read  = 1'b0;
            mem_write = 1'b0;
            branch    = 1'b0;
            jump      = 1'b0;
        end
    end

endmodule
