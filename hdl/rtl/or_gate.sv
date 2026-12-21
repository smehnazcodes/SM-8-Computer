module or_gate (
    input  logic a,
    input  logic b,
    output logic y
);
    logic inverted_a, inverted_b;

    not_gate invert_a (.a(a), .y(inverted_a));
    not_gate invert_b (.a(b), .y(inverted_b));
    nand_gate combine (.a(inverted_a), .b(inverted_b), .y(y));
endmodule
