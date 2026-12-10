
`timescale 1ns/1ps

module immediate_generator_tb;

    logic [31:0] instruction;
    logic [2:0]  imm_sel;
    logic [31:0] immediate;

    immediate_generator dut (
        .instruction(instruction),
        .imm_sel(imm_sel),
        .immediate(immediate)
    );

    task automatic check_immediate(
        input logic [31:0] instr,
        input logic [2:0]  sel,
        input logic [31:0] expected
    );
        instruction = instr;
        imm_sel = sel;
        #1;

        assert (immediate === expected)
            else $fatal(1,
                "FAIL: sel=%0d expected=%h got=%h",
                sel, expected, immediate);

        $display("PASS: sel=%0d immediate=%h",
                 sel, immediate);
    endtask

    initial begin
        $display("Starting SORAYA immediate generator tests");

        // I-type: ADDI x1, x0, 10
        check_immediate(32'h00A00093, 3'd0, 32'd10);

        // I-type: negative immediate (-1)
        check_immediate(32'hFFF00093, 3'd0, 32'hFFFFFFFF);

        // S-type: SW x2, 8(x1)
        check_immediate(32'h0020A423, 3'd1, 32'd8);

        // B-type: BEQ x1, x2, +8
        check_immediate(32'h00208463, 3'd2, 32'd8);

        // U-type: LUI x1, 0x12345
        check_immediate(32'h123450B7, 3'd3, 32'h12345000);

        // J-type: JAL x1, +8
        check_immediate(32'h008000EF, 3'd4, 32'd8);

        $display("ALL SORAYA IMMEDIATE TESTS PASSED");
        $finish;
    end

endmodule



