module ripple_carry_adder_8 (
    input  logic [7:0] a,
    input  logic [7:0] b,
    input  logic       carry_in,
    output logic [7:0] sum,
    output logic       carry_out
);
    logic [8:0] carry;

    assign carry[0] = carry_in;
    assign carry_out = carry[8];

    for (genvar bit_index = 0; bit_index < 8; bit_index++) begin : bit_stage
        full_adder add_bit (
            .a(a[bit_index]),
            .b(b[bit_index]),
            .carry_in(carry[bit_index]),
            .sum(sum[bit_index]),
            .carry_out(carry[bit_index + 1])
        );
    end
endmodule
