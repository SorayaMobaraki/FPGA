
`timescale 1ns/1ps

// ============================================================
// SORAYA RV32I CPU - Integration Testbench
//
// Tests a complete CPU executing RISC-V instructions.
//
// The testbench provides:
// 1. A clock and reset signal
// 2. Instruction memory (ROM)
// 3. Data memory (RAM)
// 4. Automatic checks of CPU behavior
//
// This is a functional simulation, not physical FPGA memory.
// ============================================================

module soraya_cpu_tb;

    // --------------------------------------------------------
    // Clock and reset
    // --------------------------------------------------------

    logic clk;
    logic reset = 1'b1; // Reset starts asserted.


    initial clk = 1'b0;   // Initialize the clock at the beginning of simulation.
    // Toggle the clock every 5 ns.
    // One complete clock cycle takes 10 ns.
    always #5 clk = ~clk;

    // --------------------------------------------------------
    // Instruction memory interface
    // --------------------------------------------------------

    // Address of the instruction currently being fetched.
    logic [31:0] instruction_address;

    // 32-bit instruction sent to the CPU.
    logic [31:0] instruction;

    // --------------------------------------------------------
    // Data memory interface
    // --------------------------------------------------------

    logic [31:0] memory_address;
    logic [31:0] memory_write_data;
    logic [3:0]  memory_byte_enable;
    logic [31:0] memory_read_data;

    // --------------------------------------------------------
    // CPU error signals
    // --------------------------------------------------------

    logic illegal_instr;
    logic misaligned;
    logic access_invalid;

    // --------------------------------------------------------
    // Test memories
    // --------------------------------------------------------

    // 64 instruction words, each 32 bits wide.
    logic [31:0] instruction_memory [0:63];

    // 64 data words, each 32 bits wide.
    logic [31:0] data_memory [0:63];

    // Counts successful instruction checks.
    int test_count = 0;

    // --------------------------------------------------------
    // DUT = Device Under Test
    // --------------------------------------------------------

    soraya_cpu dut (
        .clk(clk),
        .reset(reset),

        .instruction_address(instruction_address),
        .instruction(instruction),

        .memory_address(memory_address),
        .memory_write_data(memory_write_data),
        .memory_byte_enable(memory_byte_enable),
        .memory_read_data(memory_read_data),

        .illegal_instr(illegal_instr),
        .misaligned(misaligned),
        .access_invalid(access_invalid)
    );

    // --------------------------------------------------------
    // Instruction memory model
    //
    // >> 2 divides the byte address by 4.
    // Each instruction occupies four bytes.
    //
    // Example:
    // PC = 8 -> instruction_memory[2].
    // --------------------------------------------------------

    always_comb begin
        instruction = 32'h00000013; // Default: NOP (ADDI x0,x0,0).

        if (instruction_address < 32'd256)
            instruction = instruction_memory[instruction_address[7:2]];
    end

    // --------------------------------------------------------
    // Data memory read model
    //
    // Memory returns one complete 32-bit word.
    // The LSU selects the requested byte/halfword.
    // --------------------------------------------------------

    always_comb begin
        memory_read_data = 32'd0;

        if (memory_address < 32'd256)
            memory_read_data = data_memory[memory_address[7:2]];
    end

    // --------------------------------------------------------
    // Data memory write model
    //
    // Byte enables select individual bytes.
    // <= is a nonblocking assignment.
    // Writes occur on the rising clock edge.
    // --------------------------------------------------------

    always_ff @(posedge clk) begin

        if (!reset &&
            !illegal_instr &&
            !misaligned &&
            !access_invalid &&
            memory_address < 32'd256) begin

            // Iterate over the four byte lanes.
            for (int i = 0; i < 4; i++) begin

                // Write only bytes whose enable bit is 1.
                if (memory_byte_enable[i]) begin

                    data_memory[memory_address[7:2]][8*i +: 8]
                        <= memory_write_data[8*i +: 8];

                end
            end
        end
    end

    // --------------------------------------------------------
    // Helper task: Check the current instruction address.
    //
    // !== detects mismatches, including X and Z.
    // $fatal stops simulation immediately on failure.
    // --------------------------------------------------------

    task automatic check_pc(
        input string name,
        input logic [31:0] expected_pc
    );

        #1; // Allow combinational outputs to settle.

        if (instruction_address !== expected_pc)
            $fatal(1,
                "FAIL %s: PC=%h expected=%h",
                name, instruction_address, expected_pc
            );

        if (illegal_instr || misaligned || access_invalid)
            $fatal(1, "FAIL %s: unexpected CPU error", name);

        test_count++;
        $display("PASS: %s", name);

    endtask

    // --------------------------------------------------------
    // Helper task: Execute one clock cycle.
    //
    // @(posedge clk) waits for the next rising clock edge.
    // #1 allows sequential updates to settle.
    // --------------------------------------------------------

    task automatic step_cpu;
        @(posedge clk);
        #1;
    endtask

    // --------------------------------------------------------
    // Main simulation
    // --------------------------------------------------------

    initial begin

        // Initialize instruction memory with NOPs.
        for (int i = 0; i < 64; i++)
            instruction_memory[i] = 32'h00000013;

        // Initialize data memory with zeros.
        for (int i = 0; i < 64; i++)
            data_memory[i] = 32'd0;

        // ====================================================
        // TEST PROGRAM
        //
        // x1 = 10
        // x2 = 20
        // x3 = x1 + x2 = 30
        // x4 = x2 - x1 = 10
        // Store x3 into memory[0]
        // Load memory[0] into x5
        // Branch if x3 == x5
        // Jump and link
        // LUI and AUIPC
        // ====================================================

        // ADDI x1, x0, 10
        instruction_memory[0] = 32'h00A00093;

        // ADDI x2, x0, 20
        instruction_memory[1] = 32'h01400113;

        // ADD x3, x1, x2
        instruction_memory[2] = 32'h002081B3;

        // SUB x4, x2, x1
        instruction_memory[3] = 32'h40110233;

        // SW x3, 0(x0)
        instruction_memory[4] = 32'h00302023;

        // LW x5, 0(x0)
        instruction_memory[5] = 32'h00002283;

        // BEQ x3, x5, +8
        // Should skip instruction_memory[7].
        instruction_memory[6] = 32'h00518463;

        // ADDI x6, x0, 99 (should be skipped).
        instruction_memory[7] = 32'h06300313;

        // JAL x7, +8
        // Saves PC+4 into x7, skips instruction_memory[9].
        instruction_memory[8] = 32'h008003EF;

        // ADDI x8, x0, 99 (should be skipped).
        instruction_memory[9] = 32'h06300413;

        // LUI x9, 0x12345
        instruction_memory[10] = 32'h123454B7;

        // AUIPC x10, 0x1
        instruction_memory[11] = 32'h00001517;

        // ====================================================
        // JALR: register-based jump and return-address writeback
        // ====================================================

        // PC=48: ADDI x12, x0, 65. Set base address to 65.
        instruction_memory[12] = 32'h04100613;

        // PC=52: JALR x11, 0(x12).
        // Target = (65 + 0) & 32'hFFFFFFFE = 64.
        // Link address = 52 + 4 = 56, written into x11.
        instruction_memory[13] = 32'h000605E7;

        // PC=56: ADDI x13, x0, 99. Must be skipped.
        instruction_memory[14] = 32'h06300693;

        // PC=60: ADDI x14, x0, 99. Must be skipped.
        instruction_memory[15] = 32'h06300713;

        // PC=64: ADDI x15, x0, 7. Jump destination.
        instruction_memory[16] = 32'h00700793;

        // ====================================================
        // EXTENDED BRANCH TEST PROGRAM
        // x16 = -1 = 0xFFFFFFFF, useful for signed/unsigned tests.
        // ====================================================
        instruction_memory[17] = 32'hFFF00813; // ADDI x16,x0,-1
        // PC=72: BEQ not taken. Compare x1 with x2.
        // Offset +8 skips the next instruction if taken.
        instruction_memory[18] = 32'h00208463;
        // PC=76: NOP executed on fall-through.
        instruction_memory[19] = 32'h00000013; // NOP
        // PC=80: BNE taken. Compare x1 with x2.
        // Offset +8 skips the next instruction if taken.
        instruction_memory[20] = 32'h00209463;
        // PC=84: Must be skipped.
        instruction_memory[21] = 32'h06300893; // ADDI x17,x0,99
        // PC=88: BNE not taken. Compare x3 with x5.
        // Offset +8 skips the next instruction if taken.
        instruction_memory[22] = 32'h00519463;
        // PC=92: NOP executed on fall-through.
        instruction_memory[23] = 32'h00000013; // NOP
        // PC=96: BLT signed taken. Compare x16 with x1.
        // Offset +8 skips the next instruction if taken.
        instruction_memory[24] = 32'h00184463;
        // PC=100: Must be skipped.
        instruction_memory[25] = 32'h06300893; // ADDI x17,x0,99
        // PC=104: BLT signed not taken. Compare x2 with x1.
        // Offset +8 skips the next instruction if taken.
        instruction_memory[26] = 32'h00114463;
        // PC=108: NOP executed on fall-through.
        instruction_memory[27] = 32'h00000013; // NOP
        // PC=112: BGE signed taken. Compare x1 with x16.
        // Offset +8 skips the next instruction if taken.
        instruction_memory[28] = 32'h0100D463;
        // PC=116: Must be skipped.
        instruction_memory[29] = 32'h06300893; // ADDI x17,x0,99
        // PC=120: BGE signed not taken. Compare x16 with x1.
        // Offset +8 skips the next instruction if taken.
        instruction_memory[30] = 32'h00185463;
        // PC=124: NOP executed on fall-through.
        instruction_memory[31] = 32'h00000013; // NOP
        // PC=128: BLTU taken. Compare x1 with x16.
        // Offset +8 skips the next instruction if taken.
        instruction_memory[32] = 32'h0100E463;
        // PC=132: Must be skipped.
        instruction_memory[33] = 32'h06300893; // ADDI x17,x0,99
        // PC=136: BLTU not taken. Compare x16 with x1.
        // Offset +8 skips the next instruction if taken.
        instruction_memory[34] = 32'h00186463;
        // PC=140: NOP executed on fall-through.
        instruction_memory[35] = 32'h00000013; // NOP
        // PC=144: BGEU taken. Compare x16 with x1.
        // Offset +8 skips the next instruction if taken.
        instruction_memory[36] = 32'h00187463;
        // PC=148: Must be skipped.
        instruction_memory[37] = 32'h06300893; // ADDI x17,x0,99
        // PC=152: BGEU not taken. Compare x1 with x16.
        // Offset +8 skips the next instruction if taken.
        instruction_memory[38] = 32'h0100F463;
        // PC=156: NOP executed on fall-through.
        instruction_memory[39] = 32'h00000013; // NOP


        // Extended byte/halfword load-store program (PC 160..228).
        instruction_memory[40] = 32'hF8000913; // PC=160: ADDI x18,x0,-128
        instruction_memory[41] = 32'h012002A3; // PC=164: SB x18,5(x0)
        instruction_memory[42] = 32'h00504983; // PC=168: LBU x19,5(x0)
        instruction_memory[43] = 32'h00500A03; // PC=172: LB x20,5(x0)
        instruction_memory[44] = 32'hFFF00A93; // PC=176: ADDI x21,x0,-1
        instruction_memory[45] = 32'h01501323; // PC=180: SH x21,6(x0)
        instruction_memory[46] = 32'h00605B03; // PC=184: LHU x22,6(x0)
        instruction_memory[47] = 32'h00601B83; // PC=188: LH x23,6(x0)
        instruction_memory[48] = 32'h00302423; // PC=192: SW x3,8(x0)
        instruction_memory[49] = 32'h00802C03; // PC=196: LW x24,8(x0)
        instruction_memory[50] = 32'h00800C83; // PC=200: LB x25,8(x0)
        instruction_memory[51] = 32'h00804D03; // PC=204: LBU x26,8(x0)
        instruction_memory[52] = 32'h00801D83; // PC=208: LH x27,8(x0)
        instruction_memory[53] = 32'h00805E03; // PC=212: LHU x28,8(x0)
        instruction_memory[54] = 32'h001005A3; // PC=216: SB x1,11(x0)
        instruction_memory[55] = 32'h00B04E83; // PC=220: LBU x29,11(x0)
        instruction_memory[56] = 32'h00201623; // PC=224: SH x2,12(x0)
        instruction_memory[57] = 32'h00C05F03; // PC=228: LHU x30,12(x0)

        // ----------------------------------------------------
        // Release reset before the next rising clock edge.
        // ----------------------------------------------------

        #2;
        reset = 1'b0;

        // Initial PC must be zero.
        check_pc("Initial PC", 32'd0);

        // ADDI x1
        step_cpu();
        check_pc("ADDI x1", 32'd4);

        // ADDI x2
        step_cpu();
        check_pc("ADDI x2", 32'd8);

        // ADD x3
        step_cpu();
        check_pc("ADD x3", 32'd12);

        // SUB x4
        step_cpu();
        check_pc("SUB x4", 32'd16);

        // SW x3
        step_cpu();
        check_pc("SW x3", 32'd20);

        // Check memory after the store.
        if (data_memory[0] !== 32'd30)
            $fatal(1, "FAIL: SW result incorrect");

        test_count++;
        $display("PASS: SW memory contains 30");

        // LW x5
        step_cpu();
        check_pc("LW x5", 32'd24);

        // BEQ must jump from PC=24 to PC=32.
        step_cpu();
        check_pc("BEQ taken", 32'd32);

        // JAL must jump from PC=32 to PC=40.
        step_cpu();
        check_pc("JAL taken", 32'd40);

        // LUI
        step_cpu();
        check_pc("LUI", 32'd44);

        // AUIPC
        step_cpu();
        check_pc("AUIPC", 32'd48);

        // Execute ADDI x12, x0, 65 at PC=48.
        step_cpu();
        check_pc("JALR setup", 32'd52);

        // Execute JALR at PC=52: bit 0 of target 65 is cleared.
        step_cpu();
        check_pc("JALR taken", 32'd64);

        // Execute ADDI x15, x0, 7 at the jump destination.
        step_cpu();
        check_pc("JALR destination", 32'd68);

        // JALR must save the address after itself (52+4) in x11.
        if (dut.u_registers.registers[11] !== 32'd56)
            $fatal(1, "FAIL: JALR link address expected 56");
        test_count++;
        $display("PASS: JALR return address");

        // Instructions at PC=56 and PC=60 must not execute.
        if (dut.u_registers.registers[13] !== 32'd0 ||
            dut.u_registers.registers[14] !== 32'd0)
            $fatal(1, "FAIL: JALR did not skip instructions");
        test_count++;
        $display("PASS: JALR skipped instructions");

        // The instruction at PC=64 must write 7 to x15.
        if (dut.u_registers.registers[15] !== 32'd7)
            $fatal(1, "FAIL: JALR destination expected x15=7");
        test_count++;
        $display("PASS: JALR destination register");

        // Prepare signed-negative operand: x16 = -1.
        step_cpu();
        check_pc("Branch setup x16=-1", 32'd72);
        if (dut.u_registers.registers[16] !== 32'hFFFFFFFF)
            $fatal(1, "FAIL: branch setup x16 must equal -1");
        test_count++;
        $display("PASS: Signed/unsigned branch operand setup");

        // BEQ not taken: fall through to PC+4.
        step_cpu();
        check_pc("BEQ not taken", 32'd76);
        // Execute the fall-through NOP before the next branch.
        step_cpu();
        check_pc("BEQ not taken fall-through", 32'd80);
        // BNE taken: branch to PC+8.
        step_cpu();
        check_pc("BNE taken", 32'd88);
        // BNE not taken: fall through to PC+4.
        step_cpu();
        check_pc("BNE not taken", 32'd92);
        // Execute the fall-through NOP before the next branch.
        step_cpu();
        check_pc("BNE not taken fall-through", 32'd96);
        // BLT signed taken: branch to PC+8.
        step_cpu();
        check_pc("BLT signed taken", 32'd104);
        // BLT signed not taken: fall through to PC+4.
        step_cpu();
        check_pc("BLT signed not taken", 32'd108);
        // Execute the fall-through NOP before the next branch.
        step_cpu();
        check_pc("BLT signed not taken fall-through", 32'd112);
        // BGE signed taken: branch to PC+8.
        step_cpu();
        check_pc("BGE signed taken", 32'd120);
        // BGE signed not taken: fall through to PC+4.
        step_cpu();
        check_pc("BGE signed not taken", 32'd124);
        // Execute the fall-through NOP before the next branch.
        step_cpu();
        check_pc("BGE signed not taken fall-through", 32'd128);
        // BLTU taken: branch to PC+8.
        step_cpu();
        check_pc("BLTU taken", 32'd136);
        // BLTU not taken: fall through to PC+4.
        step_cpu();
        check_pc("BLTU not taken", 32'd140);
        // Execute the fall-through NOP before the next branch.
        step_cpu();
        check_pc("BLTU not taken fall-through", 32'd144);
        // BGEU taken: branch to PC+8.
        step_cpu();
        check_pc("BGEU taken", 32'd152);
        // BGEU not taken: fall through to PC+4.
        step_cpu();
        check_pc("BGEU not taken", 32'd156);
        // Execute the fall-through NOP before the next branch.
        step_cpu();
        check_pc("BGEU not taken fall-through", 32'd160);
        // Every taken branch must have skipped the sentinel write.
        if (dut.u_registers.registers[17] !== 32'd0)
            $fatal(1, "FAIL: a taken branch executed skipped x17 write");
        test_count++;
        $display("PASS: Taken branches skipped sentinel writes");


        // ====================================================
        // BYTE/HALFWORD MEMORY INTEGRATION CHECKS
        // ====================================================
        // Execute ADDI x18,x0,-128; check the next PC and the architectural result.
        step_cpu();
        check_pc("ADDI x18,x0,-128", 32'd164);
        if (dut.u_registers.registers[18] !== 32'hFFFFFF80)
            $fatal(1, "FAIL: ADDI x18,x0,-128 result incorrect");
        test_count++;
        $display("PASS: ADDI x18,x0,-128 result");
        // Execute SB x18,5(x0); check the next PC and the architectural result.
        step_cpu();
        check_pc("SB x18,5(x0)", 32'd168);
        if (data_memory[1] !== 32'h00008000)
            $fatal(1, "FAIL: SB x18,5(x0) result incorrect");
        test_count++;
        $display("PASS: SB x18,5(x0) result");
        // Execute LBU x19,5(x0); check the next PC and the architectural result.
        step_cpu();
        check_pc("LBU x19,5(x0)", 32'd172);
        if (dut.u_registers.registers[19] !== 32'd128)
            $fatal(1, "FAIL: LBU x19,5(x0) result incorrect");
        test_count++;
        $display("PASS: LBU x19,5(x0) result");
        // Execute LB x20,5(x0); check the next PC and the architectural result.
        step_cpu();
        check_pc("LB x20,5(x0)", 32'd176);
        if (dut.u_registers.registers[20] !== 32'hFFFFFF80)
            $fatal(1, "FAIL: LB x20,5(x0) result incorrect");
        test_count++;
        $display("PASS: LB x20,5(x0) result");
        // Execute ADDI x21,x0,-1; check the next PC and the architectural result.
        step_cpu();
        check_pc("ADDI x21,x0,-1", 32'd180);
        if (dut.u_registers.registers[21] !== 32'hFFFFFFFF)
            $fatal(1, "FAIL: ADDI x21,x0,-1 result incorrect");
        test_count++;
        $display("PASS: ADDI x21,x0,-1 result");
        // Execute SH x21,6(x0); check the next PC and the architectural result.
        step_cpu();
        check_pc("SH x21,6(x0)", 32'd184);
        if (data_memory[1] !== 32'hFFFF8000)
            $fatal(1, "FAIL: SH x21,6(x0) result incorrect");
        test_count++;
        $display("PASS: SH x21,6(x0) result");
        // Execute LHU x22,6(x0); check the next PC and the architectural result.
        step_cpu();
        check_pc("LHU x22,6(x0)", 32'd188);
        if (dut.u_registers.registers[22] !== 32'h0000FFFF)
            $fatal(1, "FAIL: LHU x22,6(x0) result incorrect");
        test_count++;
        $display("PASS: LHU x22,6(x0) result");
        // Execute LH x23,6(x0); check the next PC and the architectural result.
        step_cpu();
        check_pc("LH x23,6(x0)", 32'd192);
        if (dut.u_registers.registers[23] !== 32'hFFFFFFFF)
            $fatal(1, "FAIL: LH x23,6(x0) result incorrect");
        test_count++;
        $display("PASS: LH x23,6(x0) result");
        // Execute SW x3,8(x0); check the next PC and the architectural result.
        step_cpu();
        check_pc("SW x3,8(x0)", 32'd196);
        if (data_memory[2] !== 32'd30)
            $fatal(1, "FAIL: SW x3,8(x0) result incorrect");
        test_count++;
        $display("PASS: SW x3,8(x0) result");
        // Execute LW x24,8(x0); check the next PC and the architectural result.
        step_cpu();
        check_pc("LW x24,8(x0)", 32'd200);
        if (dut.u_registers.registers[24] !== 32'd30)
            $fatal(1, "FAIL: LW x24,8(x0) result incorrect");
        test_count++;
        $display("PASS: LW x24,8(x0) result");
        // Execute LB x25,8(x0); check the next PC and the architectural result.
        step_cpu();
        check_pc("LB x25,8(x0)", 32'd204);
        if (dut.u_registers.registers[25] !== 32'd30)
            $fatal(1, "FAIL: LB x25,8(x0) result incorrect");
        test_count++;
        $display("PASS: LB x25,8(x0) result");
        // Execute LBU x26,8(x0); check the next PC and the architectural result.
        step_cpu();
        check_pc("LBU x26,8(x0)", 32'd208);
        if (dut.u_registers.registers[26] !== 32'd30)
            $fatal(1, "FAIL: LBU x26,8(x0) result incorrect");
        test_count++;
        $display("PASS: LBU x26,8(x0) result");
        // Execute LH x27,8(x0); check the next PC and the architectural result.
        step_cpu();
        check_pc("LH x27,8(x0)", 32'd212);
        if (dut.u_registers.registers[27] !== 32'd30)
            $fatal(1, "FAIL: LH x27,8(x0) result incorrect");
        test_count++;
        $display("PASS: LH x27,8(x0) result");
        // Execute LHU x28,8(x0); check the next PC and the architectural result.
        step_cpu();
        check_pc("LHU x28,8(x0)", 32'd216);
        if (dut.u_registers.registers[28] !== 32'd30)
            $fatal(1, "FAIL: LHU x28,8(x0) result incorrect");
        test_count++;
        $display("PASS: LHU x28,8(x0) result");
        // Execute SB x1,11(x0); check the next PC and the architectural result.
        step_cpu();
        check_pc("SB x1,11(x0)", 32'd220);
        if (data_memory[2] !== 32'h0A00001E)
            $fatal(1, "FAIL: SB x1,11(x0) result incorrect");
        test_count++;
        $display("PASS: SB x1,11(x0) result");
        // Execute LBU x29,11(x0); check the next PC and the architectural result.
        step_cpu();
        check_pc("LBU x29,11(x0)", 32'd224);
        if (dut.u_registers.registers[29] !== 32'd10)
            $fatal(1, "FAIL: LBU x29,11(x0) result incorrect");
        test_count++;
        $display("PASS: LBU x29,11(x0) result");
        // Execute SH x2,12(x0); check the next PC and the architectural result.
        step_cpu();
        check_pc("SH x2,12(x0)", 32'd228);
        if (data_memory[3] !== 32'd20)
            $fatal(1, "FAIL: SH x2,12(x0) result incorrect");
        test_count++;
        $display("PASS: SH x2,12(x0) result");
        // Execute LHU x30,12(x0); check the next PC and the architectural result.
        step_cpu();
        check_pc("LHU x30,12(x0)", 32'd232);
        if (dut.u_registers.registers[30] !== 32'd20)
            $fatal(1, "FAIL: LHU x30,12(x0) result incorrect");
        test_count++;
        $display("PASS: LHU x30,12(x0) result");


        // ----------------------------------------------------
        // Check register contents through the register file.
        //
        // Hierarchical references are acceptable in a
        // testbench, but should not be used in synthesizable
        // hardware modules.
        // ----------------------------------------------------

        if (dut.u_registers.registers[1] !== 32'd10)
            $fatal(1, "FAIL: x1 expected 10");

        if (dut.u_registers.registers[2] !== 32'd20)
            $fatal(1, "FAIL: x2 expected 20");

        if (dut.u_registers.registers[3] !== 32'd30)
            $fatal(1, "FAIL: x3 expected 30");

        if (dut.u_registers.registers[4] !== 32'd10)
            $fatal(1, "FAIL: x4 expected 10");

        if (dut.u_registers.registers[5] !== 32'd30)
            $fatal(1, "FAIL: x5 expected 30");

        // x6 and x8 should remain zero because their
        // instructions were skipped.
        if (dut.u_registers.registers[6] !== 32'd0)
            $fatal(1, "FAIL: BEQ did not skip x6 write");

        if (dut.u_registers.registers[8] !== 32'd0)
            $fatal(1, "FAIL: JAL did not skip x8 write");

        // JAL at PC=32 saves return address PC+4=36.
        if (dut.u_registers.registers[7] !== 32'd36)
            $fatal(1, "FAIL: JAL link register incorrect");

        // LUI loads the upper immediate.
        if (dut.u_registers.registers[9] !== 32'h12345000)
            $fatal(1, "FAIL: LUI result incorrect");

        // AUIPC at PC=44 adds 0x1000 to the PC.
        if (dut.u_registers.registers[10] !== 32'h0000102C)
            $fatal(1, "FAIL: AUIPC result incorrect");

        test_count++;
        $display("PASS: Final register values");

        // ====================================================
        // ERROR/HALT TESTS: each test restarts the CPU at PC=0.
        // The current design freezes PC on an invalid access.
        // ====================================================
        // Assert reset on falling edge, then let a rising edge reset PC.
        @(negedge clk);
        reset = 1'b1;
        @(posedge clk);
        #1;
        @(negedge clk);
        instruction_memory[0] = 32'h00102083; // LW x1,1(x0): misaligned word.
        reset = 1'b0;
        #1;
        if (!misaligned || illegal_instr || access_invalid)
            $fatal(1, "FAIL: misaligned LW error flags");
        test_count++;
        $display("PASS: misaligned LW detected");
        step_cpu();
        if (instruction_address !== 32'd0 || dut.u_registers.registers[1] !== 32'd0)
            $fatal(1, "FAIL: misaligned LW changed PC or x1");
        test_count++;
        $display("PASS: misaligned LW blocks commit");

        @(negedge clk);
        reset = 1'b1;
        @(posedge clk);
        #1;
        @(negedge clk);
        instruction_memory[0] = 32'h003020A3; // SW x3,1(x0): misaligned word.
        reset = 1'b0;
        #1;
        if (!misaligned || memory_byte_enable !== 4'b0000)
            $fatal(1, "FAIL: misaligned SW not blocked");
        test_count++;
        $display("PASS: misaligned SW detected");
        step_cpu();
        if (instruction_address !== 32'd0 || data_memory[0] !== 32'd30)
            $fatal(1, "FAIL: misaligned SW modified PC or memory");
        test_count++;
        $display("PASS: misaligned SW blocks commit");

        @(negedge clk);
        reset = 1'b1;
        @(posedge clk);
        #1;
        @(negedge clk);
        instruction_memory[0] = 32'hFFFFFFFF; // Illegal RV32I encoding.
        reset = 1'b0;
        #1;
        if (!illegal_instr)
            $fatal(1, "FAIL: illegal instruction not detected");
        test_count++;
        $display("PASS: illegal instruction detected");
        step_cpu();
        if (instruction_address !== 32'd0)
            $fatal(1, "FAIL: illegal instruction advanced PC");
        test_count++;
        $display("PASS: illegal instruction halts PC");

        // ----------------------------------------------------
        // Final simulation result
        // ----------------------------------------------------

        $display("");
        $display("========================================");
        $display("ALL SORAYA CPU INTEGRATION TESTS PASSED");
        $display("Total passed checks: %0d", test_count);
        $display("========================================");

        $finish;
    end

endmodule

