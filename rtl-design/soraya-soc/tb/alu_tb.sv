
`timescale 1ns/1ps

module alu_tb;

    logic [31:0] a, b;
    logic [3:0] alu_op;
    logic [31:0] result;

    alu dut (
        .a(a),
        .b(b),
        .alu_op(alu_op),
        .result(result)
    );

    task automatic check(
        input logic [3:0] op,
        input logic [31:0] x,
        input logic [31:0] y,
        input logic [31:0] expected
    );
        alu_op = op;
        a = x;
        b = y;
        #1;

        assert (result === expected)
            else $fatal(1,
                "FAIL op=%0d a=%h b=%h result=%h expected=%h",
                op, x, y, result, expected);

        $display("PASS op=%0d result=%h", op, result);
    endtask

    initial begin
        $display("Starting SORAYA ALU tests");

        check(4'd0, 32'd10, 32'd5, 32'd15);       // ADD
        check(4'd1, 32'd10, 32'd5, 32'd5);        // SUB
        check(4'd2, 32'hF0F0, 32'h0FF0,
              32'h00F0);                         // AND
        check(4'd3, 32'hF0F0, 32'h0FF0,
              32'hFFF0);                         // OR
        check(4'd4, 32'hF0F0, 32'h0FF0,
              32'hFF00);                         // XOR
        check(4'd5, 32'd1, 32'd4, 32'd16);       // SLL
        check(4'd6, 32'd32, 32'd2, 32'd8);       // SRL
        check(4'd7, 32'hFFFFFFF0, 32'd2,
              32'hFFFFFFFC);                     // SRA
        check(4'd8, 32'hFFFFFFFF, 32'd1,
              32'd1);                            // SLT
        check(4'd9, 32'hFFFFFFFF, 32'd1,
              32'd0);                            // SLTU

        $display("ALL SORAYA ALU TESTS PASSED");
        $finish;
    end

endmodule


