module and_gate_tb;
    timeunit 1ns;
    timeprecision 1ps;

    logic a, b, y;
    and_gate dut (.a(a), .b(b), .y(y));

    task automatic check_and(input logic input_a, input logic input_b,
                             input logic expected);
        a = input_a;
        b = input_b;
        #1;
        if (y !== expected)
            $fatal(1, "AND(%b, %b): expected %b, got %b", a, b, expected, y);
    endtask

    initial begin
        check_and(1'b0, 1'b0, 1'b0);
        check_and(1'b0, 1'b1, 1'b0);
        check_and(1'b1, 1'b0, 1'b0);
        check_and(1'b1, 1'b1, 1'b1);
        $display("PASS: all four AND truth-table rows.");
        $finish;
    end
endmodule
