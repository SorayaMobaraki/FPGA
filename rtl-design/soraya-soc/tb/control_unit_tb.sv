
`timescale 1ns/1ps

module control_unit_tb;

    logic [31:0] instruction;

    logic [3:0] alu_op;
    logic [2:0] imm_sel;
    logic       alu_src;
    logic       alu_a_sel;
    logic       reg_write;
    logic       mem_read;
    logic       mem_write;
    logic [2:0] mem_funct3;
    logic [1:0] wb_sel;
    logic       branch;
    logic [2:0] branch_funct3;
    logic       jump;
    logic       illegal_instr;

    control_unit dut (
        .instruction(instruction),
        .alu_op(alu_op),
        .imm_sel(imm_sel),
        .alu_src(alu_src),
        .alu_a_sel(alu_a_sel),
        .reg_write(reg_write),
        .mem_read(mem_read),
        .mem_write(mem_write),
        .mem_funct3(mem_funct3),
        .wb_sel(wb_sel),
        .branch(branch),
        .branch_funct3(branch_funct3),
        .jump(jump),
        .illegal_instr(illegal_instr)
    );

    task automatic check_control(
        input string       test_name,
        input logic [31:0] instr,
        input logic [3:0]  expected_alu,
        input logic [2:0]  expected_imm,
        input logic        expected_alu_src,
        input logic        expected_alu_a_sel,
        input logic        expected_reg_write,
        input logic        expected_mem_read,
        input logic        expected_mem_write,
        input logic [2:0]  expected_mem_funct3,
        input logic [1:0]  expected_wb,
        input logic        expected_branch,
        input logic [2:0]  expected_branch_funct3,
        input logic        expected_jump,
        input logic        expected_illegal
    );

        instruction = instr;
        #1;

        assert (alu_op === expected_alu)
            else $fatal(1, "%s: ALU mismatch", test_name);

        assert (imm_sel === expected_imm)
            else $fatal(1, "%s: immediate mismatch", test_name);

        assert (alu_src === expected_alu_src)
            else $fatal(1, "%s: ALU source mismatch", test_name);

        assert (alu_a_sel === expected_alu_a_sel)
            else $fatal(1, "%s: ALU A source mismatch", test_name);

        assert (reg_write === expected_reg_write)
            else $fatal(1, "%s: register write mismatch", test_name);

        assert (mem_read === expected_mem_read)
            else $fatal(1, "%s: memory read mismatch", test_name);

        assert (mem_write === expected_mem_write)
            else $fatal(1, "%s: memory write mismatch", test_name);

        assert (mem_funct3 === expected_mem_funct3)
            else $fatal(1, "%s: memory funct3 mismatch", test_name);

        assert (wb_sel === expected_wb)
            else $fatal(1, "%s: writeback mismatch", test_name);

        assert (branch === expected_branch)
            else $fatal(1, "%s: branch mismatch", test_name);

        assert (branch_funct3 === expected_branch_funct3)
            else $fatal(1, "%s: branch funct3 mismatch", test_name);

        assert (jump === expected_jump)
            else $fatal(1, "%s: jump mismatch", test_name);

        assert (illegal_instr === expected_illegal)
            else $fatal(1, "%s: illegal instruction mismatch", test_name);

        $display("PASS: %s instruction=%h",
                 test_name, instr);

    endtask

    initial begin

        $display("Starting SORAYA control unit tests");

        // -------------------------------------------------
        // Arithmetic instructions
        // -------------------------------------------------

        // ADD
        check_control("ADD", 32'h007302B3,
            0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0);

        // SUB
        check_control("SUB", 32'h407302B3,
            1, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0);

        // ADDI
        check_control("ADDI", 32'h00A00093,
            0, 0, 1, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0);

        // -------------------------------------------------
        // Load instructions
        // -------------------------------------------------

        // LB
        check_control("LB", 32'h00010083,
            0, 0, 1, 0, 1, 1, 0, 0, 1, 0, 0, 0, 0);

        // LH
        check_control("LH", 32'h00011083,
            0, 0, 1, 0, 1, 1, 0, 1, 1, 0, 0, 0, 0);

        // LW
        check_control("LW", 32'h00012083,
            0, 0, 1, 0, 1, 1, 0, 2, 1, 0, 0, 0, 0);

        // LBU
        check_control("LBU", 32'h00014083,
            0, 0, 1, 0, 1, 1, 0, 4, 1, 0, 0, 0, 0);

        // LHU
        check_control("LHU", 32'h00015083,
            0, 0, 1, 0, 1, 1, 0, 5, 1, 0, 0, 0, 0);

        // -------------------------------------------------
        // Store instructions
        // -------------------------------------------------

        // SB
        check_control("SB", 32'h00208023,
            0, 1, 1, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0);

        // SH
        check_control("SH", 32'h00209023,
            0, 1, 1, 0, 0, 0, 1, 1, 0, 0, 0, 0, 0);

        // SW
        check_control("SW", 32'h0020A423,
            0, 1, 1, 0, 0, 0, 1, 2, 0, 0, 0, 0, 0);

        // -------------------------------------------------
        // Conditional branches
        // -------------------------------------------------

        // BEQ
        check_control("BEQ", 32'h00208463,
            1, 2, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0);

        // BNE
        check_control("BNE", 32'h00209463,
            1, 2, 0, 0, 0, 0, 0, 0, 0, 1, 1, 0, 0);

        // BLT
        check_control("BLT", 32'h0020C463,
            8, 2, 0, 0, 0, 0, 0, 0, 0, 1, 4, 0, 0);

        // BGE
        check_control("BGE", 32'h0020D463,
            8, 2, 0, 0, 0, 0, 0, 0, 0, 1, 5, 0, 0);

        // BLTU
        check_control("BLTU", 32'h0020E463,
            9, 2, 0, 0, 0, 0, 0, 0, 0, 1, 6, 0, 0);

        // BGEU
        check_control("BGEU", 32'h0020F463,
            9, 2, 0, 0, 0, 0, 0, 0, 0, 1, 7, 0, 0);

        // -------------------------------------------------
        // Jump instructions
        // -------------------------------------------------

        // JAL
        check_control("JAL", 32'h008000EF,
            0, 4, 0, 0, 1, 0, 0, 0, 2, 0, 0, 1, 0);

        // JALR
        check_control("JALR", 32'h000100E7,
            0, 0, 1, 0, 1, 0, 0, 0, 2, 0, 0, 1, 0);

        // -------------------------------------------------
        // Upper immediate instructions
        // -------------------------------------------------

        // LUI
        check_control("LUI", 32'h123450B7,
            0, 3, 0, 0, 1, 0, 0, 0, 3, 0, 0, 0, 0);

        // AUIPC
        check_control("AUIPC", 32'h12345097,
            0, 3, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0);

        // -------------------------------------------------
        // Illegal instruction tests
        // -------------------------------------------------

        // Illegal opcode
        check_control("Illegal opcode", 32'hFFFFFFFF,
            0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1);

        // Invalid R-type
        check_control("Invalid R-type", 32'h027302B3,
            0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1);

        // Invalid JALR
        check_control("Invalid JALR", 32'h000110E7,
            0, 0, 1, 0, 0, 0, 0, 0, 2, 0, 0, 0, 1);

        // Invalid branch
        check_control("Invalid branch", 32'h0020A463,
            0, 2, 0, 0, 0, 0, 0, 0, 0, 0, 2, 0, 1);

        // Invalid load funct3 = 011
        check_control("Invalid load", 32'h00013083,
            0, 0, 1, 0, 0, 0, 0, 3, 1, 0, 0, 0, 1);

        // Invalid store funct3 = 011
        check_control("Invalid store", 32'h0020B023,
            0, 1, 1, 0, 0, 0, 0, 3, 0, 0, 0, 0, 1);

        $display("ALL SORAYA CONTROL UNIT TESTS PASSED");
        $finish;

    end

endmodule
