
`timescale 1ns/1ps

// SORAYA RV32I single-cycle CPU core.
// Instruction and data memories are external to this module.
module soraya_cpu (
    input  logic        clk,
    input  logic        reset,

    // Instruction memory interface.
    output logic [31:0] instruction_address,
    input  logic [31:0] instruction,

    // Data memory interface.
    output logic [31:0] memory_address,
    output logic [31:0] memory_write_data,
    output logic [3:0]  memory_byte_enable,
    input  logic [31:0] memory_read_data,

    // Error indicators.
    output logic        illegal_instr,
    output logic        misaligned,
    output logic        access_invalid
);

    // Instruction fields.
    logic [6:0] opcode;
    logic [4:0] rd, rs1, rs2;

    // Control signals.
    logic [3:0] alu_op;
    logic [2:0] imm_sel;
    logic       alu_src, alu_a_sel;
    logic       reg_write, mem_read, mem_write;
    logic [2:0] mem_funct3;
    logic [1:0] wb_sel;
    logic       branch, jump;
    logic [2:0] branch_funct3;

    // Datapath signals.
    logic [31:0] pc;
    logic [31:0] pc_plus4;
    logic [31:0] pc_target;
    logic [31:0] immediate;
    logic [31:0] rs1_data, rs2_data;
    logic [31:0] alu_a, alu_b, alu_result;
    logic [31:0] load_data, writeback_data;
    logic        branch_taken, pc_src;
    logic        instruction_valid;
    logic        pc_write, register_write_enable;
    logic        effective_mem_read, effective_mem_write;

    // Decode the instruction into register indices and fields.

    // Decode the instruction into register indices and fields.
    decoder u_decoder (
        .instruction(instruction), // Full 32-bit instruction.
        .opcode(opcode),           // Instruction opcode.
        .rd(rd),                   // Destination register index.
        .rs1(rs1),                 // First source register index.
        .rs2(rs2),                 // Second source register index.

        // These decoder outputs are intentionally unused.
        // The control unit extracts funct3 and funct7 itself.
        /* verilator lint_off PINCONNECTEMPTY */
        .funct3(),
        .funct7()
        /* verilator lint_on PINCONNECTEMPTY */
    );


    // Generate control signals for the instruction.
    control_unit u_control (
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

    // Generate a 32-bit immediate from the instruction.
    immediate_generator u_immediate (
        .instruction(instruction),
        .imm_sel(imm_sel),
        .immediate(immediate)
    );

    // Read rs1 and rs2; write results back into rd.
    register_file u_registers (
        .clk(clk),
        .rst(reset),
        .we(register_write_enable),
        .rs1(rs1),
        .rs2(rs2),
        .rd(rd),
        .wd(writeback_data),
        .rd1(rs1_data),
        .rd2(rs2_data)
    );

    // ?: is the conditional operator.
    // alu_a_sel = 1 selects PC; otherwise select rs1.
    assign alu_a = alu_a_sel ? pc : rs1_data;

    // alu_src = 1 selects immediate; otherwise select rs2.
    assign alu_b = alu_src ? immediate : rs2_data;

    // Perform arithmetic and logical operations.
    alu u_alu (
        .a(alu_a),
        .b(alu_b),
        .alu_op(alu_op),
        .result(alu_result)
    );

    // Only valid instructions may request memory operations.
    assign effective_mem_read = mem_read && !illegal_instr;
    assign effective_mem_write = mem_write && !illegal_instr;

    // Format loads/stores and check memory alignment.
    load_store_unit u_lsu (
        .address(alu_result),
        .store_data(rs2_data),
        .memory_read_data(memory_read_data),
        .mem_read(effective_mem_read),
        .mem_write(effective_mem_write),
        .mem_funct3(mem_funct3),
        .memory_address(memory_address),
        .memory_write_data(memory_write_data),
        .memory_byte_enable(memory_byte_enable),
        .load_data(load_data),
        .misaligned(misaligned),
        .access_invalid(access_invalid)
    );

    // Add 4 to advance to the next 32-bit instruction.
    assign pc_plus4 = pc + 32'd4;

    // Branch comparisons use the original register values.
    // $signed interprets the operands as signed integers.
    always_comb begin
        branch_taken = 1'b0;

        if (branch) begin
            case (branch_funct3)
                3'b000: branch_taken = (rs1_data == rs2_data); // BEQ
                3'b001: branch_taken = (rs1_data != rs2_data); // BNE
                3'b100: branch_taken = ($signed(rs1_data) < $signed(rs2_data));  // BLT
                3'b101: branch_taken = ($signed(rs1_data) >= $signed(rs2_data)); // BGE
                3'b110: branch_taken = (rs1_data < rs2_data);  // BLTU
                3'b111: branch_taken = (rs1_data >= rs2_data); // BGEU
                default: branch_taken = 1'b0;
            endcase
        end
    end

    // JALR uses rs1 + immediate, with bit 0 cleared.
    // JAL and branches use PC + immediate.
    always_comb begin
        if (opcode == 7'b1100111)
            pc_target = (rs1_data + immediate) & 32'hFFFFFFFE;
        else
            pc_target = pc + immediate;
    end

    // Jump unconditionally or branch when comparison succeeds.
    assign pc_src = jump || branch_taken;

    // Select the value written into destination register rd.
    always_comb begin
        case (wb_sel)
            2'd0: writeback_data = alu_result; // ALU result
            2'd1: writeback_data = load_data;  // Load result
            2'd2: writeback_data = pc_plus4;   // JAL/JALR return address
            2'd3: writeback_data = immediate;  // LUI immediate
            default: writeback_data = 32'd0;
        endcase
    end

    // Do not commit invalid or misaligned instructions.
    assign instruction_valid =
        !illegal_instr && !misaligned && !access_invalid;

    // Disable register writes when an error is detected.
    assign register_write_enable =
        !reset && reg_write && instruction_valid;

    // Halt the PC on an instruction error.
    assign pc_write = instruction_valid;

    // Update PC at each rising clock edge.
    program_counter u_pc (
        .clk(clk),
        .reset(reset),
        .pc_write(pc_write),
        .pc_src(pc_src),
        .pc_target(pc_target),
        .pc(pc)
    );

    // Fetch instruction from the current PC address.
    assign instruction_address = pc;

endmodule


