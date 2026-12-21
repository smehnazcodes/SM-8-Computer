module xor_gate (
    input  logic a,
    input  logic b,
    output logic y
);
    logic not_both, branch_a, branch_b;

    nand_gate shared_gate (.a(a), .b(b), .y(not_both));
    nand_gate a_branch (.a(a), .b(not_both), .y(branch_a));
    nand_gate b_branch (.a(b), .b(not_both), .y(branch_b));
    nand_gate combine (.a(branch_a), .b(branch_b), .y(y));
endmodule
