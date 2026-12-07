
`timescale 1ns/1ps

module register_file_tb;

    logic clk ;
    logic rst = 0;
    logic we = 0;
    logic [4:0] rs1 = 0;
    logic [4:0] rs2 = 0;
    logic [4:0] rd = 0;
    logic [31:0] wd = 0;
    logic [31:0] rd1, rd2;

    initial clk =0;
    always #5 clk = ~clk;

    register_file dut (
        .clk(clk),
        .rst(rst),
        .we(we),
        .rs1(rs1),
        .rs2(rs2),
        .rd(rd),
        .wd(wd),
        .rd1(rd1),
        .rd2(rd2)
    );

    initial begin
        $display("Starting SORAYA register-file tests");

        // Test 1: Reset
        rst = 1;
        @(negedge clk);
        rst = 0;

        rs1 = 5'd1;
        rs2 = 5'd2;
        #1;
        assert (rd1 == 0 && rd2 == 0)
            else $fatal(1, "Reset test failed");
        $display("PASS: Reset");

        // Test 2: Write and read x1
        rd = 5'd1;
        wd = 32'h12345678;
        we = 1;
        @(negedge clk);
        we = 0;

        rs1 = 5'd1;
        #1;
        assert (rd1 == 32'h12345678)
            else $fatal(1, "Write/read test failed");
        $display("PASS: Write and read x1");

        // Test 3: x0 remains zero
        rd = 5'd0;
        wd = 32'hFFFFFFFF;
        we = 1;
        @(negedge clk);
        we = 0;

        rs1 = 5'd0;
        #1;
        assert (rd1 == 0)
            else $fatal(1, "x0 is not zero");
        $display("PASS: x0 remains zero");

        // Test 4: Two read ports
        rs1 = 5'd1;
        rs2 = 5'd0;
        #1;
        assert (rd1 == 32'h12345678 && rd2 == 0)
            else $fatal(1, "Dual-read test failed");
        $display("PASS: Dual-read ports");

        $display("ALL REGISTER-FILE TESTS PASSED");
        $finish;
    end

endmodule

