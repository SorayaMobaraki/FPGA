`timescale 1ns/1ps

// End-to-end SoC test.
// Verifies instruction ROM -> CPU -> data RAM -> CPU.
// Also checks branch and jump execution.

module soraya_soc_tb;

    logic clk;
    logic reset;

    logic [31:0] debug_pc;
    logic illegal_instr;
    logic misaligned;
    logic access_invalid;

    int checks = 0;

    // 10 ns clock period.
    initial clk = 1'b0;
    always #5 clk = ~clk;

    // Device under test.
    soraya_soc_top #(
        .PROGRAM_FILE(
            "rtl-design/soraya-soc/programs/soraya_demo.hex"
        )
    ) dut (
        .clk(clk),
        .reset(reset),
        .debug_pc(debug_pc),
        .illegal_instr(illegal_instr),
        .misaligned(misaligned),
        .access_invalid(access_invalid)
    );

    // Execute one clock cycle and verify the next PC.
    task automatic step_and_check(
        input string name,
        input logic [31:0] next_pc
    );

        @(posedge clk);
        #1;

        if (debug_pc !== next_pc)
            $fatal(1,
                "FAIL %s: PC=%h expected=%h",
                name, debug_pc, next_pc
            );

        if (illegal_instr || misaligned || access_invalid)
            $fatal(1,
                "FAIL %s: unexpected CPU error",
                name
            );

        checks++;
        $display("PASS: %s", name);

    endtask

    initial begin

        // Reset CPU.
        reset = 1'b1;

        @(posedge clk);
        #1;

        reset = 1'b0;

        if (debug_pc !== 32'd0)
            $fatal(1, "FAIL reset PC");

        checks++;

        // Arithmetic instructions.
        step_and_check("ADDI x1=10", 32'd4);
        step_and_check("ADDI x2=20", 32'd8);
        step_and_check("ADD x3=30", 32'd12);

        // Store x3 into RAM.
        step_and_check("SW x3 to RAM", 32'd16);

        if (dut.u_dmem.ram[0] !== 32'd30)
            $fatal(1,
                "FAIL RAM store: got %h",
                dut.u_dmem.ram[0]
            );

        checks++;
        $display("PASS: RAM contains 30");

        // Load RAM value into x4.
        step_and_check("LW x4 from RAM", 32'd20);

        if (dut.u_cpu.u_registers.registers[4] !== 32'd30)
            $fatal(1, "FAIL RAM load");

        checks++;
        $display("PASS: x4 contains 30");

        // Branch skips x5.
        step_and_check("BEQ skips x5", 32'd28);

        // Jump skips x7.
        step_and_check("JAL skips x7", 32'd36);

        // Execute destination instruction.
        step_and_check("ADDI x8=1", 32'd40);

        // Infinite loop at PC=40.
        step_and_check("JAL x0,0 loop", 32'd40);
        step_and_check("JAL x0,0 loop again", 32'd40);

        // Verify skipped instructions did not write registers.
        if (dut.u_cpu.u_registers.registers[5] !== 32'd0 ||
            dut.u_cpu.u_registers.registers[7] !== 32'd0 ||
            dut.u_cpu.u_registers.registers[8] !== 32'd1)
            $fatal(1,
                "FAIL skipped/destination registers"
            );

        checks++;
        $display(
            "PASS: branch and jump register effects"
        );

        $display(
            "ALL SORAYA SOC TESTS PASSED: %0d checks",
            checks
        );

        $finish;

    end

endmodule

