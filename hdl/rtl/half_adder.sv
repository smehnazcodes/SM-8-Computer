module half_adder (
    input  logic a,
    input  logic b,
    output logic sum,
    output logic carry
);
    xor_gate sum_gate (.a(a), .b(b), .y(sum));
    and_gate carry_gate (.a(a), .b(b), .y(carry));
endmodule
