module mux2 (
    input  logic d0,
    input  logic d1,
    input  logic select,
    output logic y
);
    logic select_n, d0_path_n, d1_path_n;

    not_gate invert_select (.a(select), .y(select_n));
    nand_gate gate_d0 (.a(d0), .b(select_n), .y(d0_path_n));
    nand_gate gate_d1 (.a(d1), .b(select), .y(d1_path_n));
    nand_gate combine (.a(d0_path_n), .b(d1_path_n), .y(y));
endmodule
