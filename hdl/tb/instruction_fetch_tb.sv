module instruction_fetch_tb;
    timeunit 1ns;
    timeprecision 1ps;

    logic clk = 1'b0;
    logic reset, fetch_request, fetch_ready, instruction_valid;
    logic load_pc_target;
    logic data_enable, data_write, data_ready;
    logic [7:0] instruction, pc_address, pc_target, data_address, data_write_data, data_read_data;

    instruction_fetch dut (
        .clk(clk), .reset(reset), .fetch_request(fetch_request), .fetch_ready(fetch_ready),
        .load_pc_target(load_pc_target), .pc_target(pc_target),
        .instruction_valid(instruction_valid), .instruction(instruction), .pc_address(pc_address),
        .data_enable(data_enable), .data_write(data_write), .data_address(data_address),
        .data_write_data(data_write_data), .data_ready(data_ready), .data_read_data(data_read_data)
    );

    always #5 clk = ~clk;

    task automatic tick;
        @(posedge clk); #1;
    endtask

    task automatic write_byte(input logic [7:0] address, value);
        data_enable = 1'b1;
        data_write = 1'b1;
        data_address = address;
        data_write_data = value;
        #1;
        if (data_ready !== 1'b1)
            $fatal(1, "Expected the data port to accept a write to %h", address);
        tick();
        data_enable = 1'b0;
    endtask

    task automatic check_fetch(input logic [7:0] expected_pc, expected_instruction,
                               input logic expected_valid, input string scenario);
        if ({pc_address, instruction, instruction_valid}
            !== {expected_pc, expected_instruction, expected_valid})
            $fatal(1, "%s: expected PC=%h IR=%h valid=%b; got PC=%h IR=%h valid=%b",
                   scenario, expected_pc, expected_instruction, expected_valid,
                   pc_address, instruction, instruction_valid);
    endtask

    initial begin
        reset = 1'b1;
        fetch_request = 1'b0;
        load_pc_target = 1'b0;
        pc_target = 8'h00;
        data_enable = 1'b0;
        data_write = 1'b0;
        data_address = 8'h00;
        data_write_data = 8'h00;
        tick();
        check_fetch(8'h00, 8'h00, 1'b0, "Reset");
        reset = 1'b0;

        write_byte(8'h00, 8'hA7);
        write_byte(8'h02, 8'hD2);

        fetch_request = 1'b1;
        write_byte(8'h01, 8'h3C);
        check_fetch(8'h00, 8'h00, 1'b0, "Data access wins an idle-cycle collision");

        tick();
        check_fetch(8'h00, 8'h00, 1'b0, "RAM reads before the instruction register loads");
        if ({fetch_ready, data_ready} !== 2'b00)
            $fatal(1, "Expected both ports to be unavailable during fetch capture");

        fetch_request = 1'b0;
        data_enable = 1'b1;
        data_address = 8'h01;
        data_write_data = 8'hFF;
        load_pc_target = 1'b1;
        pc_target = 8'h99;
        tick();
        check_fetch(8'h01, 8'hA7, 1'b1, "Capture the first instruction and increment PC");

        load_pc_target = 1'b0;
        data_write = 1'b0;
        tick();
        check_fetch(8'h01, 8'hA7, 1'b0, "Valid pulses once; PC and instruction hold");
        if (data_read_data !== 8'h3C)
            $fatal(1, "The write attempted during fetch must not change address 01");
        data_enable = 1'b0;

        fetch_request = 1'b1;
        tick();
        check_fetch(8'h01, 8'hA7, 1'b0, "Second RAM read holds the previous instruction");
        fetch_request = 1'b0;
        tick();
        check_fetch(8'h02, 8'h3C, 1'b1, "Capture instruction at the next address");

        fetch_request = 1'b1;
        tick();
        check_fetch(8'h02, 8'h3C, 1'b0, "Start a third fetch");
        reset = 1'b1;
        fetch_request = 1'b0;
        tick();
        check_fetch(8'h00, 8'h00, 1'b0, "Reset cancels the pending fetch");

        reset = 1'b0;
        fetch_request = 1'b1;
        tick();
        fetch_request = 1'b0;
        tick();
        check_fetch(8'h01, 8'hA7, 1'b1, "Fetching restarts at 00 without clearing RAM");

        load_pc_target = 1'b1;
        pc_target = 8'h02;
        fetch_request = 1'b1;
        tick();
        check_fetch(8'h02, 8'hA7, 1'b0, "Redirect suppresses the request at the old PC");
        load_pc_target = 1'b0;
        tick();
        fetch_request = 1'b0;
        tick();
        check_fetch(8'h03, 8'hD2, 1'b1, "Fetch from the redirected PC");

        $display("PASS: two-edge fetch, RAM arbitration, PC redirection, and reset.");
        $finish;
    end
endmodule
