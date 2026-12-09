
`timescale 1ns/1ps

module decoder_tb;

    logic [31:0] instruction;
    logic [6:0]  opcode;
    logic [4:0]  rd, rs1, rs2;
    logic [2:0]  funct3;
    logic [6:0]  funct7;

    decoder dut (
        .instruction(instruction),
        .opcode(opcode),
        .rd(rd),
        .rs1(rs1),
        .rs2(rs2),
        .funct3(funct3),
        .funct7(funct7)
    );

    initial begin
        $display("Starting SORAYA decoder tests");

        // Test R-type: ADD x5, x6, x7
        instruction = 32'h007302B3;
        #1;

        assert (opcode == 7'b0110011)
            else $fatal(1, "Opcode failed");

        assert (rd == 5'd5)
            else $fatal(1, "rd failed");

        assert (rs1 == 5'd6)
            else $fatal(1, "rs1 failed");

        assert (rs2 == 5'd7)
            else $fatal(1, "rs2 failed");

        assert (funct3 == 3'b000)
            else $fatal(1, "funct3 failed");

        assert (funct7 == 7'b0000000)
            else $fatal(1, "funct7 failed");

        $display("PASS: ADD instruction field extraction");
        $display("ALL SORAYA DECODER TESTS PASSED");

        $finish;
    end

endmodule


