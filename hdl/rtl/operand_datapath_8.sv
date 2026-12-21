module operand_datapath_8 (
    input  logic       clk,
    input  logic       reset,
    input  logic [7:0] bus_in,
    input  logic       load_a,
    input  logic       load_b,
    input  logic       load_flags,
    input  logic       alu_to_a,
    input  logic [2:0] alu_op,
    output logic [7:0] a_out,
    output logic [7:0] b_out,
    output logic [7:0] alu_result,
    output logic       alu_zero,
    output logic       alu_carry,
    output logic       flag_zero,
    output logic       flag_carry
);
    logic [7:0] a_input;

    for (genvar bit_index = 0; bit_index < 8; bit_index++) begin : writeback_bit
        mux2 select_a_source (
            .d0(bus_in[bit_index]), .d1(alu_result[bit_index]),
            .select(alu_to_a), .y(a_input[bit_index])
        );
    end

    register_8 register_a (
        .clk(clk), .reset(reset), .load(load_a), .data_in(a_input), .data_out(a_out)
    );
    register_8 register_b (
        .clk(clk), .reset(reset), .load(load_b), .data_in(bus_in), .data_out(b_out)
    );
    alu_8 arithmetic_logic_unit (
        .a(a_out), .b(b_out), .op(alu_op), .result(alu_result),
        .zero(alu_zero), .carry(alu_carry)
    );
    status_register flags (
        .clk(clk), .reset(reset), .load(load_flags), .zero_in(alu_zero),
        .carry_in(alu_carry), .zero(flag_zero), .carry(flag_carry)
    );
endmodule
