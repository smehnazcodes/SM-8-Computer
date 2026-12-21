module not_gate_tb;
    timeunit 1ns;
    timeprecision 1ps;

    logic a, y;
    not_gate dut (.a(a), .y(y));

    initial begin
        a = 1'b0;
        #1;
        if (y !== 1'b1)
            $fatal(1, "NOT(0): expected 1, got %b", y);

        a = 1'b1;
        #1;
        if (y !== 1'b0)
            $fatal(1, "NOT(1): expected 0, got %b", y);

        $display("PASS: both NOT truth-table rows.");
        $finish;
    end
endmodule
