module full_adder (
    input  logic a,
    input  logic b,
    input  logic carry_in,
    output logic sum,
    output logic carry_out
);
    logic partial_sum, operand_carry, input_carry;

    half_adder add_operands (
        .a(a), .b(b), .sum(partial_sum), .carry(operand_carry)
    );
    half_adder add_carry_in (
        .a(partial_sum), .b(carry_in), .sum(sum), .carry(input_carry)
    );
    or_gate combine_carries (.a(operand_carry), .b(input_carry), .y(carry_out));
endmodule
