module xor_gate_tb;
    timeunit 1ns;
    timeprecision 1ps;

    logic a, b, y;
    xor_gate dut (.a(a), .b(b), .y(y));

    task automatic check_xor(input logic input_a, input logic input_b,
                             input logic expected);
        a = input_a;
        b = input_b;
        #1;
        if (y !== expected)
            $fatal(1, "XOR(%b, %b): expected %b, got %b", a, b, expected, y);
    endtask

    initial begin
        check_xor(1'b0, 1'b0, 1'b0);
        check_xor(1'b0, 1'b1, 1'b1);
        check_xor(1'b1, 1'b0, 1'b1);
        check_xor(1'b1, 1'b1, 1'b0);
        $display("PASS: all four XOR truth-table rows.");
        $finish;
    end
endmodule
