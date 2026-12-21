module program_counter_tb;
    timeunit 1ns;
    timeprecision 1ps;

    logic clk = 1'b0;
    logic reset, increment, load_target;
    logic [7:0] target, address;

    program_counter dut (
        .clk(clk), .reset(reset), .increment(increment), .load_target(load_target),
        .target(target), .address(address)
    );

    always #5 clk = ~clk;

    task automatic check_address(input logic [7:0] expected, input string scenario);
        if (address !== expected)
            $fatal(1, "%s: expected address=%h, got %h", scenario, expected, address);
    endtask

    task automatic step(input logic reset_pc, input logic advance_pc,
                        input logic jump_pc, input logic [7:0] jump_address,
                        input logic [7:0] expected, input string scenario);
        logic [7:0] previous_address;
        @(negedge clk);
        previous_address = address;
        reset = reset_pc;
        increment = advance_pc;
        load_target = jump_pc;
        target = jump_address;
        #1;
        check_address(previous_address, "Address holds before rising edge");
        @(posedge clk); #1;
        check_address(expected, scenario);
    endtask

    initial begin
        reset = 1'b1;
        increment = 1'b0;
        load_target = 1'b0;
        target = 8'h00;
        @(posedge clk); #1;
        check_address(8'h00, "Reset starts at address 00");

        step(1'b0, 1'b0, 1'b0, 8'hA5, 8'h00, "Ignore target while holding");
        step(1'b0, 1'b1, 1'b0, 8'hA5, 8'h01, "Increment once");
        step(1'b0, 1'b1, 1'b0, 8'hA5, 8'h02, "Increment again");
        step(1'b0, 1'b1, 1'b1, 8'h4A, 8'h4A, "Jump takes priority over increment");
        step(1'b0, 1'b0, 1'b0, 8'hA5, 8'h4A, "Hold the loaded address");
        step(1'b0, 1'b0, 1'b1, 8'hFE, 8'hFE, "Load with increment disabled");
        step(1'b0, 1'b1, 1'b0, 8'h00, 8'hFF, "Increment to FF");
        step(1'b0, 1'b1, 1'b0, 8'h00, 8'h00, "Increment wraps to 00");
        step(1'b0, 1'b1, 1'b0, 8'h00, 8'h01, "Increment after wraparound");
        step(1'b1, 1'b1, 1'b1, 8'hA5, 8'h00, "Reset takes priority over both controls");

        $display("PASS: program counter hold, increment, load, priority, and wraparound.");
        $finish;
    end
endmodule
