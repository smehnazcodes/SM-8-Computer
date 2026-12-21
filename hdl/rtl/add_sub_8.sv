module add_sub_8 (
    input  logic [7:0] a,
    input  logic [7:0] b,
    input  logic       subtract,
    output logic [7:0] result,
    output logic       carry_out
);
    logic [7:0] adder_b;

    for (genvar bit_index = 0; bit_index < 8; bit_index++) begin : operand_stage
        xor_gate select_b (.a(b[bit_index]), .b(subtract), .y(adder_b[bit_index]));
    end

    // Subtraction uses A + (~B) + 1. In this mode, carry_out means no borrow.
    ripple_carry_adder_8 adder (
        .a(a), .b(adder_b), .carry_in(subtract), .sum(result), .carry_out(carry_out)
    );
endmodule
