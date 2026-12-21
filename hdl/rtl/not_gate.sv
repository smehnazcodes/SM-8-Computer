module not_gate (
    input  logic a,
    output logic y
);
    nand_gate inverter (.a(a), .b(a), .y(y));
endmodule
