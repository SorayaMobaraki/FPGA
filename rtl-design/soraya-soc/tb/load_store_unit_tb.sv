
`timescale 1ns/1ps

// ============================================================
// SORAYA RV32I CPU
// Load/Store Unit (LSU) Testbench
//
// This testbench checks:
//   1. Signed and unsigned byte loads
//   2. Signed and unsigned halfword loads
//   3. Word loads
//   4. Byte, halfword, and word stores
//   5. Memory alignment
//   6. Invalid memory operations
//   7. Simultaneous read/write protection
// ============================================================

module load_store_unit_tb;

    // --------------------------------------------------------
    // Testbench input signals
    // --------------------------------------------------------

    // Effective address sent to the LSU.
    logic [31:0] address;

    // Data that the CPU wants to store in memory.
    logic [31:0] store_data;

    // 32-bit word returned from memory.
    logic [31:0] memory_read_data;

    // Read enable signal.
    logic mem_read;

    // Write enable signal.
    logic mem_write;

    // funct3 selects the load/store instruction.
    logic [2:0] mem_funct3;

    // --------------------------------------------------------
    // Testbench output signals
    // --------------------------------------------------------

    // Word-aligned address sent to memory.
    logic [31:0] memory_address;

    // Data positioned into the correct byte lanes.
    logic [31:0] memory_write_data;

    // Four byte-write enable bits.
    logic [3:0] memory_byte_enable;

    // Final load result.
    logic [31:0] load_data;

    // Alignment error indicator.
    logic misaligned;

    // Invalid memory operation indicator.
    logic access_invalid;

    // Counts successful checks.
    int test_count = 0;

    // --------------------------------------------------------
    // DUT = Device Under Test
    //
    // Connect testbench signals to the LSU module.
    // .port_name(signal_name) is a named port connection.
    // --------------------------------------------------------

    load_store_unit dut (
        .address(address),
        .store_data(store_data),
        .memory_read_data(memory_read_data),
        .mem_read(mem_read),
        .mem_write(mem_write),
        .mem_funct3(mem_funct3),
        .memory_address(memory_address),
        .memory_write_data(memory_write_data),
        .memory_byte_enable(memory_byte_enable),
        .load_data(load_data),
        .misaligned(misaligned),
        .access_invalid(access_invalid)
    );

    // --------------------------------------------------------
    // Reusable test task
    //
    // A task is similar to a function, but can include
    // simulation delays and multiple statements.
    //
    // "input string name" gives each test a readable label.
    // --------------------------------------------------------

    task automatic check_outputs(
        input string name,
        input logic [31:0] expected_address,
        input logic [31:0] expected_write_data,
        input logic [3:0]  expected_byte_enable,
        input logic [31:0] expected_load_data,
        input logic        expected_misaligned,
        input logic        expected_invalid
    );

        // Wait one nanosecond for combinational logic
        // to settle after changing the inputs.
        #1;

        // !== is case inequality.
        // It also detects X (unknown) and Z values.
        if (
            memory_address       !== expected_address       ||
            memory_write_data    !== expected_write_data    ||
            memory_byte_enable   !== expected_byte_enable   ||
            load_data            !== expected_load_data     ||
            misaligned           !== expected_misaligned    ||
            access_invalid       !== expected_invalid
        ) begin

            // $error reports a simulation failure.
            $error("FAIL: %s", name);

            // Print actual and expected results.
            $display(
                "Address: actual=%h expected=%h",
                memory_address, expected_address
            );

            $display(
                "Write data: actual=%h expected=%h",
                memory_write_data, expected_write_data
            );

            $display(
                "Byte enable: actual=%b expected=%b",
                memory_byte_enable, expected_byte_enable
            );

            $display(
                "Load data: actual=%h expected=%h",
                load_data, expected_load_data
            );

            $display(
                "Misaligned: actual=%b expected=%b",
                misaligned, expected_misaligned
            );

            $display(
                "Invalid: actual=%b expected=%b",
                access_invalid, expected_invalid
            );

            // Stop immediately when a test fails.
            $fatal(1, "LSU test failed");

        end
        else begin

            // Increment the number of passed tests.
            test_count++;

            // Print the test name and PASS.
            $display("PASS: %s", name);

        end
    endtask

    // --------------------------------------------------------
    // Main test sequence
    //
    // initial executes once when simulation begins.
    // The testbench does not need a clock because the LSU
    // is purely combinational.
    // --------------------------------------------------------

    initial begin

        // Initialize all inputs.
        address          = 32'h00001000;
        store_data       = 32'h00000000;
        memory_read_data = 32'h00000000;
        mem_read         = 1'b0;
        mem_write        = 1'b0;
        mem_funct3       = 3'b000;

        // ====================================================
        // TEST 1: IDLE
        // ====================================================

        check_outputs(
            "Idle",
            32'h00001000,
            32'h00000000,
            4'b0000,
            32'h00000000,
            1'b0,
            1'b0
        );

        // ====================================================
        // BYTE LOADS
        //
        // Memory word = 0x80FF7F01
        //
        // Little-endian byte layout:
        //   offset 0 = 0x01
        //   offset 1 = 0x7F
        //   offset 2 = 0xFF
        //   offset 3 = 0x80
        // ====================================================

        memory_read_data = 32'h80FF7F01;
        mem_read = 1'b1;
        mem_funct3 = 3'b000; // LB

        address = 32'h00001000;

        check_outputs(
            "LB offset 0 positive",
            32'h00001000,
            32'h00000000,
            4'b0000,
            32'h00000001,
            1'b0,
            1'b0
        );

        address = 32'h00001001;

        check_outputs(
            "LB offset 1 positive",
            32'h00001000,
            32'h00000000,
            4'b0000,
            32'h0000007F,
            1'b0,
            1'b0
        );

        address = 32'h00001002;

        check_outputs(
            "LB offset 2 negative",
            32'h00001000,
            32'h00000000,
            4'b0000,
            32'hFFFFFFFF,
            1'b0,
            1'b0
        );

        address = 32'h00001003;

        check_outputs(
            "LB offset 3 negative",
            32'h00001000,
            32'h00000000,
            4'b0000,
            32'hFFFFFF80,
            1'b0,
            1'b0
        );

        // ====================================================
        // UNSIGNED BYTE LOADS: LBU
        //
        // Unsigned loads fill upper bits with zeros.
        // ====================================================

        mem_funct3 = 3'b100;

        address = 32'h00001002;

        check_outputs(
            "LBU offset 2",
            32'h00001000,
            32'h00000000,
            4'b0000,
            32'h000000FF,
            1'b0,
            1'b0
        );

        address = 32'h00001003;

        check_outputs(
            "LBU offset 3",
            32'h00001000,
            32'h00000000,
            4'b0000,
            32'h00000080,
            1'b0,
            1'b0
        );

        // ====================================================
        // SIGNED HALFWORD LOADS: LH
        //
        // Memory word = 0x80017FFF
        //
        // Offset 0 = 0x7FFF (positive)
        // Offset 2 = 0x8001 (negative)
        // ====================================================

        memory_read_data = 32'h80017FFF;
        mem_funct3 = 3'b001;

        address = 32'h00001000;

        check_outputs(
            "LH offset 0 positive",
            32'h00001000,
            32'h00000000,
            4'b0000,
            32'h00007FFF,
            1'b0,
            1'b0
        );

        address = 32'h00001002;

        check_outputs(
            "LH offset 2 negative",
            32'h00001000,
            32'h00000000,
            4'b0000,
            32'hFFFF8001,
            1'b0,
            1'b0
        );

        // ====================================================
        // UNSIGNED HALFWORD LOADS: LHU
        // ====================================================

        mem_funct3 = 3'b101;

        address = 32'h00001002;

        check_outputs(
            "LHU offset 2",
            32'h00001000,
            32'h00000000,
            4'b0000,
            32'h00008001,
            1'b0,
            1'b0
        );

        // ====================================================
        // WORD LOAD: LW
        // ====================================================

        mem_funct3 = 3'b010;
        memory_read_data = 32'hDEADBEEF;
        address = 32'h00001000;

        check_outputs(
            "LW aligned",
            32'h00001000,
            32'h00000000,
            4'b0000,
            32'hDEADBEEF,
            1'b0,
            1'b0
        );

        // ====================================================
        // BYTE STORES: SB
        //
        // << shifts data left into the selected byte lane.
        // ====================================================

        mem_read = 1'b0;
        mem_write = 1'b1;
        mem_funct3 = 3'b000;
        store_data = 32'h000000AB;

        address = 32'h00001000;

        check_outputs(
            "SB offset 0",
            32'h00001000,
            32'h000000AB,
            4'b0001,
            32'h00000000,
            1'b0,
            1'b0
        );

        address = 32'h00001001;

        check_outputs(
            "SB offset 1",
            32'h00001000,
            32'h0000AB00,
            4'b0010,
            32'h00000000,
            1'b0,
            1'b0
        );

        address = 32'h00001002;

        check_outputs(
            "SB offset 2",
            32'h00001000,
            32'h00AB0000,
            4'b0100,
            32'h00000000,
            1'b0,
            1'b0
        );

        address = 32'h00001003;

        check_outputs(
            "SB offset 3",
            32'h00001000,
            32'hAB000000,
            4'b1000,
            32'h00000000,
            1'b0,
            1'b0
        );

        // ====================================================
        // HALFWORD STORES: SH
        // ====================================================

        mem_funct3 = 3'b001;
        store_data = 32'h0000ABCD;

        address = 32'h00001000;

        check_outputs(
            "SH offset 0",
            32'h00001000,
            32'h0000ABCD,
            4'b0011,
            32'h00000000,
            1'b0,
            1'b0
        );

        address = 32'h00001002;

        check_outputs(
            "SH offset 2",
            32'h00001000,
            32'hABCD0000,
            4'b1100,
            32'h00000000,
            1'b0,
            1'b0
        );

        // ====================================================
        // WORD STORE: SW
        // ====================================================

        mem_funct3 = 3'b010;
        store_data = 32'h12345678;
        address = 32'h00001000;

        check_outputs(
            "SW aligned",
            32'h00001000,
            32'h12345678,
            4'b1111,
            32'h00000000,
            1'b0,
            1'b0
        );

        // ====================================================
        // MISALIGNED HALFWORD ACCESSES
        // ====================================================

        mem_funct3 = 3'b001;

        address = 32'h00001001;

        check_outputs(
            "SH misaligned offset 1",
            32'h00001000,
            32'h00000000,
            4'b0000,
            32'h00000000,
            1'b1,
            1'b0
        );

        address = 32'h00001003;

        check_outputs(
            "SH misaligned offset 3",
            32'h00001000,
            32'h00000000,
            4'b0000,
            32'h00000000,
            1'b1,
            1'b0
        );

        // ====================================================
        // MISALIGNED WORD ACCESSES
        // ====================================================

        mem_funct3 = 3'b010;

        address = 32'h00001001;

        check_outputs(
            "SW misaligned offset 1",
            32'h00001000,
            32'h00000000,
            4'b0000,
            32'h00000000,
            1'b1,
            1'b0
        );

        address = 32'h00001002;

        check_outputs(
            "SW misaligned offset 2",
            32'h00001000,
            32'h00000000,
            4'b0000,
            32'h00000000,
            1'b1,
            1'b0
        );

        address = 32'h00001003;

        check_outputs(
            "SW misaligned offset 3",
            32'h00001000,
            32'h00000000,
            4'b0000,
            32'h00000000,
            1'b1,
            1'b0
        );

        // ====================================================
        // INVALID STORE ENCODINGS
        // ====================================================

        address = 32'h00001000;

        // 100 is LBU, not a valid store instruction.
        mem_funct3 = 3'b100;

        check_outputs(
            "Invalid store encoding 100",
            32'h00001000,
            32'h00000000,
            4'b0000,
            32'h00000000,
            1'b0,
            1'b1
        );

        // 101 is LHU, not a valid store instruction.
        mem_funct3 = 3'b101;

        check_outputs(
            "Invalid store encoding 101",
            32'h00001000,
            32'h00000000,
            4'b0000,
            32'h00000000,
            1'b0,
            1'b1
        );

        // 111 is unsupported for RV32I load/store.
        mem_funct3 = 3'b111;

        check_outputs(
            "Invalid funct3 111",
            32'h00001000,
            32'h00000000,
            4'b0000,
            32'h00000000,
            1'b0,
            1'b1
        );

        // ====================================================
        // SIMULTANEOUS READ AND WRITE
        // ====================================================

        mem_funct3 = 3'b010;
        mem_read = 1'b1;
        mem_write = 1'b1;

        check_outputs(
            "Simultaneous read/write rejected",
            32'h00001000,
            32'h00000000,
            4'b0000,
            32'h00000000,
            1'b0,
            1'b1
        );

        // ====================================================
        // FINAL RESULT
        // ====================================================

        $display("");
        $display("========================================");
        $display("ALL SORAYA LSU TESTS PASSED");
        $display("Total passed checks: %0d", test_count);
        $display("========================================");

        // End the simulation successfully.
        $finish;

    end

endmodule


