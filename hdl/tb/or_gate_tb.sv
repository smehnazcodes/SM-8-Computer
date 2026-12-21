module or_gate_tb;
    timeunit 1ns;
    timeprecision 1ps;

    logic a, b, y;
    or_gate dut (.a(a), .b(b), .y(y));

    task automatic check_or(input logic input_a, input logic input_b,
                            input logic expected);
        a = input_a;
        b = input_b;
        #1;
        if (y !== expected)
            $fatal(1, "OR(%b, %b): expected %b, got %b", a, b, expected, y);
    endtask

    initial begin
        check_or(1'b0, 1'b0, 1'b0);
        check_or(1'b0, 1'b1, 1'b1);
        check_or(1'b1, 1'b0, 1'b1);
        check_or(1'b1, 1'b1, 1'b1);
        $display("PASS: all four OR truth-table rows.");
        $finish;
    end
endmodule
