module alu_8 (
    input  logic [7:0] a,
    input  logic [7:0] b,
    // 000 ADD, 001 SUB, 010 AND, 011 OR, 100 XOR; others return zero.
    input  logic [2:0] op,
    output logic [7:0] result,
    output logic       zero,
    output logic       carry
);
    logic [7:0] arithmetic_result;
    logic arithmetic_carry, logic_selected, arithmetic_selected;
    logic upper_unused, xor_enabled;
    logic [3:0] pair_nonzero;
    logic low_nonzero, high_nonzero, result_nonzero;

    add_sub_8 arithmetic_unit (
        .a(a), .b(b), .subtract(op[0]), .result(arithmetic_result),
        .carry_out(arithmetic_carry)
    );

    or_gate decode_logic (.a(op[2]), .b(op[1]), .y(logic_selected));
    not_gate decode_arithmetic (.a(logic_selected), .y(arithmetic_selected));
    and_gate select_carry (.a(arithmetic_carry), .b(arithmetic_selected), .y(carry));

    // With op[2] high, only 100 enables the XOR result.
    or_gate decode_upper_unused (.a(op[1]), .b(op[0]), .y(upper_unused));
    not_gate decode_xor (.a(upper_unused), .y(xor_enabled));

    for (genvar bit_index = 0; bit_index < 8; bit_index++) begin : result_bit
        logic and_bit, or_bit, xor_bit;
        logic and_or_bit, lower_result, upper_result;

        and_gate bit_and (.a(a[bit_index]), .b(b[bit_index]), .y(and_bit));
        or_gate bit_or (.a(a[bit_index]), .b(b[bit_index]), .y(or_bit));
        xor_gate bit_xor (.a(a[bit_index]), .b(b[bit_index]), .y(xor_bit));

        mux2 select_and_or (.d0(and_bit), .d1(or_bit), .select(op[0]), .y(and_or_bit));
        mux2 select_lower (
            .d0(arithmetic_result[bit_index]), .d1(and_or_bit),
            .select(op[1]), .y(lower_result)
        );
        and_gate mask_xor (.a(xor_bit), .b(xor_enabled), .y(upper_result));
        mux2 select_result (
            .d0(lower_result), .d1(upper_result), .select(op[2]), .y(result[bit_index])
        );
    end

    // Reduce the selected result to one "any bit set" signal.
    for (genvar pair_index = 0; pair_index < 4; pair_index++) begin : zero_pair
        or_gate reduce_pair (
            .a(result[2 * pair_index]), .b(result[2 * pair_index + 1]),
            .y(pair_nonzero[pair_index])
        );
    end
    or_gate reduce_low (.a(pair_nonzero[0]), .b(pair_nonzero[1]), .y(low_nonzero));
    or_gate reduce_high (.a(pair_nonzero[2]), .b(pair_nonzero[3]), .y(high_nonzero));
    or_gate reduce_result (.a(low_nonzero), .b(high_nonzero), .y(result_nonzero));
    not_gate invert_nonzero (.a(result_nonzero), .y(zero));
endmodule
