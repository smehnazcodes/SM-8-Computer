module and_gate (
    input  logic a,
    input  logic b,
    output logic y
);
    logic nand_out;

    nand_gate first_stage (.a(a), .b(b), .y(nand_out));
    not_gate second_stage (.a(nand_out), .y(y));
endmodule
