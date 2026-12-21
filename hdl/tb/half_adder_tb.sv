module half_adder_tb;
    timeunit 1ns;
    timeprecision 1ps;

    logic a, b, sum, carry;
    half_adder dut (.a(a), .b(b), .sum(sum), .carry(carry));

    task automatic check_add(input logic input_a, input logic input_b,
                             input logic [1:0] expected);
        a = input_a;
        b = input_b;
        #1;
        if ({carry, sum} !== expected)
            $fatal(1, "%b + %b: expected carry/sum %b, got %b",
                   a, b, expected, {carry, sum});
    endtask

    initial begin
        check_add(1'b0, 1'b0, 2'b00);
        check_add(1'b0, 1'b1, 2'b01);
        check_add(1'b1, 1'b0, 2'b01);
        check_add(1'b1, 1'b1, 2'b10);
        $display("PASS: all four half-adder truth-table rows.");
        $finish;
    end
endmodule
