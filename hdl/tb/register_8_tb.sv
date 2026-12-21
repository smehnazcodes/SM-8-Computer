module register_8_tb;
    timeunit 1ns;
    timeprecision 1ps;

    logic clk = 1'b0;
    logic reset, load;
    logic [7:0] data_in, data_out;

    register_8 dut (.clk(clk), .reset(reset), .load(load), .data_in(data_in),
                    .data_out(data_out));

    always #5 clk = ~clk;

    task automatic check_data(input logic [7:0] expected, input string scenario);
        if (data_out !== expected)
            $fatal(1, "%s: expected data_out=%h, got %h", scenario, expected, data_out);
    endtask

    initial begin
        reset = 1'b1;
        load = 1'b0;
        data_in = 8'hFF;
        @(posedge clk); #1;
        check_data(8'h00, "Reset clears the register with load low");

        @(negedge clk);
        reset = 1'b0;
        load = 1'b1;
        data_in = 8'hA5;
        #1;
        check_data(8'h00, "New data waits for a rising edge");
        @(posedge clk); #1;
        check_data(8'hA5, "Load captures the input byte");

        @(negedge clk);
        load = 1'b0;
        data_in = 8'h5A;
        @(posedge clk); #1;
        check_data(8'hA5, "Load low preserves the stored byte");

        @(negedge clk);
        reset = 1'b1;
        load = 1'b1;
        #1;
        check_data(8'hA5, "Synchronous reset waits for a rising edge");
        @(posedge clk); #1;
        check_data(8'h00, "Reset takes priority over load");

        reset = 1'b0;
        for (int bit_index = 0; bit_index < 8; bit_index++) begin
            @(negedge clk);
            data_in = 8'h01 << bit_index;
            @(posedge clk); #1;
            check_data(data_in, $sformatf("Load bit %0d only", bit_index));
        end

        $display("PASS: 8-bit register load, hold, reset, and bit wiring.");
        $finish;
    end
endmodule
