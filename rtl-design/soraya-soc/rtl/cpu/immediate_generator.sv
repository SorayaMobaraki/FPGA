
`timescale 1ns/1ps

module immediate_generator (
    /* verilator lint_off UNUSEDSIGNAL */
    input  logic [31:0] instruction,
    /* verilator lint_on UNUSEDSIGNAL */
    input  logic [2:0]  imm_sel,
    output logic [31:0] immediate
);

    // Immediate format selection:
    // 0 = I-type
    // 1 = S-type
    // 2 = B-type
    // 3 = U-type
    // 4 = J-type

    always_comb begin
        immediate = 32'b0;

        case (imm_sel)
            3'd0: immediate = {
                {20{instruction[31]}},
                instruction[31:20]
            };

            3'd1: immediate = {
                {20{instruction[31]}},
                instruction[31:25],
                instruction[11:7]
            };

            3'd2: immediate = {
                {19{instruction[31]}},
                instruction[31],
                instruction[7],
                instruction[30:25],
                instruction[11:8],
                1'b0
            };

            3'd3: immediate = {
                instruction[31:12],
                12'b0
            };

            3'd4: immediate = {
                {11{instruction[31]}},
                instruction[31],
                instruction[19:12],
                instruction[20],
                instruction[30:21],
                1'b0
            };

            default: immediate = 32'b0;
        endcase
    end

endmodule


