module ripple_carry_adder_8_tb;
    timeunit 1ns;
    timeprecision 1ps;

    logic [7:0] a, b, sum;
    logic carry_in, carry_out;
    logic [8:0] expected;

    ripple_carry_adder_8 dut (
        .a(a), .b(b), .carry_in(carry_in), .sum(sum), .carry_out(carry_out)
    );

    initial begin
        // Enumerate all 17 input bits: one carry and two 8-bit operands.
        for (int vector = 0; vector < 2**17; vector++) begin
            {carry_in, a, b} = vector[16:0];
            expected = {1'b0, a} + {1'b0, b} + {8'b0, carry_in};
            #1;
            if ({carry_out, sum} !== expected)
                $fatal(1, "a=%h b=%h carry_in=%b: expected %h, got %h",
                       a, b, carry_in, expected, {carry_out, sum});
        end

        $display("PASS: all 131072 ripple-carry adder input combinations.");
        $finish;
    end
endmodule
