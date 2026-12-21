module mux2_tb;
    timeunit 1ns;
    timeprecision 1ps;

    logic d0, d1, select, y, expected;
    mux2 dut (.d0(d0), .d1(d1), .select(select), .y(y));

    initial begin
        for (int vector = 0; vector < 8; vector++) begin
            {select, d1, d0} = vector[2:0];
            expected = select ? d1 : d0;
            #1;
            if (y !== expected)
                $fatal(1, "select=%b d0=%b d1=%b: expected %b, got %b",
                       select, d0, d1, expected, y);
        end

        $display("PASS: all eight mux input combinations.");
        $finish;
    end
endmodule
