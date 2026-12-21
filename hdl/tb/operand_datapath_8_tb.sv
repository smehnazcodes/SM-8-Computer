module operand_datapath_8_tb;
    timeunit 1ns;
    timeprecision 1ps;

    logic clk = 1'b0;
    logic reset, load_a, load_b, load_flags, alu_to_a, alu_zero, alu_carry;
    logic flag_zero, flag_carry;
    logic [7:0] bus_in, a_out, b_out, alu_result;
    logic [2:0] alu_op;

    operand_datapath_8 dut (
        .clk(clk), .reset(reset), .bus_in(bus_in), .load_a(load_a), .load_b(load_b),
        .alu_to_a(alu_to_a), .alu_op(alu_op), .a_out(a_out), .b_out(b_out),
        .alu_result(alu_result), .load_flags(load_flags),
        .alu_zero(alu_zero), .alu_carry(alu_carry),
        .flag_zero(flag_zero), .flag_carry(flag_carry)
    );

    always #5 clk = ~clk;

    task automatic bus_cycle(input logic [7:0] bus_value,
                             input logic write_a, input logic write_b);
        @(negedge clk);
        bus_in = bus_value;
        load_a = write_a;
        load_b = write_b;
        @(posedge clk); #1;
    endtask

    task automatic check_outputs(input string scenario,
                                 input logic [7:0] expected_a, expected_b, expected_result,
                                 input logic expected_zero, expected_carry);
        if ({a_out, b_out, alu_result, alu_zero, alu_carry}
            !== {expected_a, expected_b, expected_result, expected_zero, expected_carry})
            $fatal(1, "%s: expected A=%h B=%h result=%h Z=%b C=%b; got A=%h B=%h result=%h Z=%b C=%b",
                   scenario, expected_a, expected_b, expected_result,
                   expected_zero, expected_carry, a_out, b_out, alu_result, alu_zero, alu_carry);
    endtask

    task automatic check_flags(input string scenario, input logic [1:0] expected);
        if ({flag_zero, flag_carry} !== expected)
            $fatal(1, "%s: expected stored {Z,C}=%b, got %b",
                   scenario, expected, {flag_zero, flag_carry});
    endtask

    initial begin
        reset = 1'b1;
        load_a = 1'b0;
        load_b = 1'b0;
        load_flags = 1'b0;
        alu_to_a = 1'b0;
        bus_in = 8'h00;
        alu_op = 3'b000; // ADD
        @(posedge clk); #1;
        check_outputs("Reset", 8'h00, 8'h00, 8'h00, 1'b1, 1'b0);
        check_flags("Reset clears stored flags even when the ALU result is zero", 2'b00);
        reset = 1'b0;

        bus_cycle(8'hFF, 1'b1, 1'b0);
        check_outputs("Load A only", 8'hFF, 8'h00, 8'hFF, 1'b0, 1'b0);
        bus_cycle(8'h01, 1'b0, 1'b1);
        check_outputs("Load B only; addition carries", 8'hFF, 8'h01, 8'h00, 1'b1, 1'b1);
        check_flags("Loading operands alone does not capture flags", 2'b00);
        bus_cycle(8'h99, 1'b0, 1'b0);
        check_outputs("Unselected bus data is ignored", 8'hFF, 8'h01, 8'h00, 1'b1, 1'b1);

        alu_op = 3'b001; // SUB
        #1;
        check_outputs("SUB changes result without a clock edge", 8'hFF, 8'h01, 8'hFE, 1'b0, 1'b1);
        bus_cycle(8'h00, 1'b1, 1'b0);
        check_outputs("Subtraction with borrow", 8'h00, 8'h01, 8'hFF, 1'b0, 1'b0);

        alu_op = 3'b100; // XOR
        bus_cycle(8'h3C, 1'b1, 1'b1);
        check_outputs("Both registers capture the same bus byte", 8'h3C, 8'h3C, 8'h00, 1'b1, 1'b0);

        alu_op = 3'b000; // ADD
        alu_to_a = 1'b1;
        bus_cycle(8'h99, 1'b0, 1'b0);
        check_outputs("Write-back selected without load", 8'h3C, 8'h3C, 8'h78, 1'b0, 1'b0);

        bus_cycle(8'h05, 1'b1, 1'b1);
        check_outputs("A captures the old sum while B loads the bus", 8'h78, 8'h05,
                      8'h7D, 1'b0, 1'b0);

        alu_to_a = 1'b0;
        bus_cycle(8'hAA, 1'b1, 1'b0);
        check_outputs("A can load from the bus again", 8'hAA, 8'h05, 8'hAF, 1'b0, 1'b0);

        alu_op = 3'b001; // SUB: AA - 05 is nonzero and does not borrow.
        load_flags = 1'b1;
        bus_cycle(8'h00, 1'b0, 1'b0);
        check_flags("Capture carry without writing a register", 2'b01);

        alu_op = 3'b100; // XOR clears the raw carry output.
        load_flags = 1'b0;
        bus_cycle(8'h00, 1'b0, 1'b0);
        check_flags("Stored flags hold when the ALU operation changes", 2'b01);

        alu_op = 3'b000; // ADD
        bus_cycle(8'hFF, 1'b1, 1'b0);
        bus_cycle(8'h01, 1'b0, 1'b1);
        load_flags = 1'b1;
        alu_to_a = 1'b1;
        bus_cycle(8'h00, 1'b1, 1'b0);
        check_outputs("A receives the old zero result; new sum is 01",
                      8'h00, 8'h01, 8'h01, 1'b0, 1'b0);
        check_flags("Flags capture the same addition that wrote A", 2'b11);

        alu_op = 3'b010; // AND: raw Z is high before reset.
        reset = 1'b1;
        #1;
        check_flags("Synchronous reset waits for the rising edge", 2'b11);
        bus_cycle(8'h00, 1'b0, 1'b0);
        check_flags("Reset takes priority over flag load", 2'b00);

        $display("PASS: operand datapath, write-back, and stored flags.");
        $finish;
    end
endmodule
