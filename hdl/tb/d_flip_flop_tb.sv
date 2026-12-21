module d_flip_flop_tb;
    timeunit 1ns;
    timeprecision 1ps;

    logic clk = 1'b0;
    logic reset, d, q;
    d_flip_flop dut (.clk(clk), .reset(reset), .d(d), .q(q));

    always #5 clk = ~clk;

    task automatic check_q(input logic expected, input string scenario);
        if (q !== expected)
            $fatal(1, "%s: expected q=%b, got %b", scenario, expected, q);
    endtask

    initial begin
        reset = 1'b1;
        d = 1'b1;
        @(posedge clk); #1;
        check_q(1'b0, "Reset overrides d at the rising edge");

        @(negedge clk);
        reset = 1'b0;
        #1;
        check_q(1'b0, "Releasing reset does not update q");
        @(posedge clk); #1;
        check_q(1'b1, "Rising edge captures d=1");

        d = 1'b0;
        #1;
        check_q(1'b1, "Changing d between edges does not update q");
        @(negedge clk); #1;
        check_q(1'b1, "Falling edge does not capture d=0");
        @(posedge clk); #1;
        check_q(1'b0, "Rising edge captures d=0");

        d = 1'b1;
        @(posedge clk); #1;
        check_q(1'b1, "Rising edge restores q=1");
        reset = 1'b1;
        #1;
        check_q(1'b1, "Asserting reset between edges does not clear q");
        @(posedge clk); #1;
        check_q(1'b0, "Next rising edge clears q");

        $display("PASS: D flip-flop capture, hold, and synchronous reset.");
        $finish;
    end
endmodule
