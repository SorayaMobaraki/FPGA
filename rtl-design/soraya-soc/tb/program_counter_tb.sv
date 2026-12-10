
`timescale 1ns/1ps

module program_counter_tb;

    logic        clk;
    logic        reset;
    logic        pc_write;
    logic        pc_src;
    logic [31:0] pc_target;
    logic [31:0] pc;

    // Device Under Test
    program_counter dut (
        .clk(clk),
        .reset(reset),
        .pc_write(pc_write),
        .pc_src(pc_src),
        .pc_target(pc_target),
        .pc(pc)
    );

    // Clock period = 10 ns
    initial clk = 1'b0;
    always #5 clk = ~clk;

    task automatic check_pc(
        input logic [31:0] expected,
        input string test_name
    );
        assert (pc === expected)
            else $fatal(1,
                "FAIL: %s expected=%h got=%h",
                test_name, expected, pc);

        $display("PASS: %s PC=%h", test_name, pc);
    endtask

    initial begin
        $display("Starting SORAYA program counter tests");

        reset     = 1'b1;
        pc_write  = 1'b0;
        pc_src    = 1'b0;
        pc_target = 32'd0;

        // Test 1: Synchronous reset
        @(posedge clk);
        #1;
        check_pc(32'd0, "Reset");

        // Test 2: Sequential PC update
        @(negedge clk);
        reset    = 1'b0;
        pc_write = 1'b1;

        @(posedge clk);
        #1;
        check_pc(32'd4, "PC + 4");

        // Test 3: Another sequential update
        @(posedge clk);
        #1;
        check_pc(32'd8, "PC + 4 again");

        // Test 4: PC stall
        @(negedge clk);
        pc_write = 1'b0;

        @(posedge clk);
        #1;
        check_pc(32'd8, "PC stall");

        // Test 5: Branch/jump target
        @(negedge clk);
        pc_write  = 1'b1;
        pc_src    = 1'b1;
        pc_target = 32'h00000100;

        @(posedge clk);
        #1;
        check_pc(32'h00000100, "Branch/jump target");

        // Test 6: Resume sequential execution
        @(negedge clk);
        pc_src = 1'b0;

        @(posedge clk);
        #1;
        check_pc(32'h00000104, "Resume PC + 4");

        // Test 7: Reset overrides PC write
        @(negedge clk);
        reset    = 1'b1;
        pc_write = 1'b0;

        @(posedge clk);
        #1;
        check_pc(32'd0, "Reset priority");

        $display("ALL SORAYA PROGRAM COUNTER TESTS PASSED");
        $finish;
    end

endmodule


