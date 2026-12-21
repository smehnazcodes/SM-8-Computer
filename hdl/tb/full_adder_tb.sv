module full_adder_tb;
    timeunit 1ns;
    timeprecision 1ps;

    logic a, b, carry_in, sum, carry_out;
    full_adder dut (
        .a(a), .b(b), .carry_in(carry_in), .sum(sum), .carry_out(carry_out)
    );

    task automatic check_add(input logic input_a, input logic input_b,
                             input logic input_carry,
                             input logic [1:0] expected);
        a = input_a;
        b = input_b;
        carry_in = input_carry;
        #1;
        if ({carry_out, sum} !== expected)
            $fatal(1, "%b + %b + %b: expected carry/sum %b, got %b",
                   a, b, carry_in, expected, {carry_out, sum});
    endtask

    initial begin
        check_add(1'b0, 1'b0, 1'b0, 2'b00);
        check_add(1'b0, 1'b0, 1'b1, 2'b01);
        check_add(1'b0, 1'b1, 1'b0, 2'b01);
        check_add(1'b0, 1'b1, 1'b1, 2'b10);
        check_add(1'b1, 1'b0, 1'b0, 2'b01);
        check_add(1'b1, 1'b0, 1'b1, 2'b10);
        check_add(1'b1, 1'b1, 1'b0, 2'b10);
        check_add(1'b1, 1'b1, 1'b1, 2'b11);
        $display("PASS: all eight full-adder truth-table rows.");
        $finish;
    end
endmodule
