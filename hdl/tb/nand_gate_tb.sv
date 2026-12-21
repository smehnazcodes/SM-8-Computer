module nand_gate_tb;
    timeunit 1ns;
    timeprecision 1ps;

    logic a, b, y;
    nand_gate dut (.a(a), .b(b), .y(y));

    task automatic check_nand(input logic input_a, input logic input_b,
                              input logic expected);
        a = input_a;
        b = input_b;
        #1;
        if (y !== expected)
            $fatal(1, "NAND(%b, %b): expected %b, got %b", a, b, expected, y);
    endtask

    initial begin
        $dumpfile("hdl/build/nand_gate.vcd");
        $dumpvars(1, nand_gate_tb);

        check_nand(1'b0, 1'b0, 1'b1);
        check_nand(1'b0, 1'b1, 1'b1);
        check_nand(1'b1, 1'b0, 1'b1);
        check_nand(1'b1, 1'b1, 1'b0);
        $display("PASS: all four NAND truth-table rows.");
        $finish;
    end
endmodule
