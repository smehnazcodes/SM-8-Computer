module alu_8_tb;
    timeunit 1ns;
    timeprecision 1ps;

    logic [7:0] a, b, result;
    logic [2:0] op;
    logic zero, carry;
    logic [8:0] expected;
    logic expected_zero;

    alu_8 dut (.a(a), .b(b), .op(op), .result(result), .zero(zero), .carry(carry));

    initial begin
        for (int vector = 0; vector < 2**19; vector++) begin
            {op, a, b} = vector[18:0];
            case (op)
                3'b000: expected = {1'b0, a} + {1'b0, b};
                3'b001: begin
                    expected[7:0] = a - b;
                    expected[8] = (a >= b);
                end
                3'b010: expected = {1'b0, (a & b)};
                3'b011: expected = {1'b0, (a | b)};
                3'b100: expected = {1'b0, (a ^ b)};
                default: expected = 9'b0;
            endcase
            expected_zero = (expected[7:0] == 8'b0);

            #1;
            if ({carry, result, zero} !== {expected, expected_zero})
                $fatal(1, "op=%b a=%h b=%h: expected carry/result=%h zero=%b, got %h zero=%b",
                       op, a, b, expected, expected_zero, {carry, result}, zero);
        end

        $display("PASS: all 524288 ALU selector and operand combinations.");
        $finish;
    end
endmodule
