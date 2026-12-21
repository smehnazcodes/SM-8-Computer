module add_sub_8_tb;
    timeunit 1ns;
    timeprecision 1ps;

    logic [7:0] a, b, result;
    logic subtract, carry_out;
    logic [8:0] expected;

    add_sub_8 dut (.a(a), .b(b), .subtract(subtract), .result(result),
                   .carry_out(carry_out));

    initial begin
        for (int vector = 0; vector < 2**17; vector++) begin
            {subtract, a, b} = vector[16:0];
            if (subtract) begin
                expected[7:0] = a - b;
                expected[8] = (a >= b);
            end else begin
                expected = {1'b0, a} + {1'b0, b};
            end

            #1;
            if ({carry_out, result} !== expected)
                $fatal(1, "subtract=%b a=%h b=%h: expected carry/result %h, got %h",
                       subtract, a, b, expected, {carry_out, result});
        end

        $display("PASS: all 131072 add/subtract input combinations.");
        $finish;
    end
endmodule
