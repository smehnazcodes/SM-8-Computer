module control_unit_tb;
    timeunit 1ns;
    timeprecision 1ps;

    logic clk = 1'b0;
    logic reset, start, fetch_ready, instruction_valid;
    logic opcode_legal, needs_operand, immediate_to_a, immediate_to_b;
    logic jump_absolute, jump_if_zero, jump_if_not_zero, flag_zero;
    logic load_a_from_memory, store_a_to_memory, memory_ready;
    logic memory_request, memory_write, memory_to_a;
    logic alu_writeback, halt, load_pc_target;
    logic fetch_request, load_a, load_b, alu_to_a, load_flags, running, halted, illegal_opcode;
    logic [7:0] instruction;

    instruction_decoder decoder (
        .opcode(instruction), .opcode_legal(opcode_legal), .needs_operand(needs_operand),
        .immediate_to_a(immediate_to_a), .immediate_to_b(immediate_to_b), .jump_absolute(jump_absolute),
        .jump_if_zero(jump_if_zero), .jump_if_not_zero(jump_if_not_zero),
        .load_a_from_memory(load_a_from_memory), .store_a_to_memory(store_a_to_memory),
        .alu_writeback(alu_writeback), .alu_op(), .halt(halt)
    );
    control_unit dut (
        .clk(clk), .reset(reset), .start(start), .fetch_ready(fetch_ready),
        .instruction_valid(instruction_valid), .opcode_legal(opcode_legal),
        .needs_operand(needs_operand), .immediate_to_a(immediate_to_a),
        .immediate_to_b(immediate_to_b), .jump_absolute(jump_absolute),
        .jump_if_zero(jump_if_zero), .jump_if_not_zero(jump_if_not_zero), .flag_zero(flag_zero),
        .load_a_from_memory(load_a_from_memory), .store_a_to_memory(store_a_to_memory),
        .memory_ready(memory_ready),
        .alu_writeback(alu_writeback), .halt(halt),
        .fetch_request(fetch_request), .load_a(load_a), .load_b(load_b), .alu_to_a(alu_to_a),
        .load_flags(load_flags), .load_pc_target(load_pc_target),
        .memory_request(memory_request), .memory_write(memory_write), .memory_to_a(memory_to_a),
        .running(running), .halted(halted), .illegal_opcode(illegal_opcode)
    );

    always #5 clk = ~clk;

    task automatic tick;
        @(posedge clk); #1;
    endtask

    task automatic check_controls(input logic request, write_a, write_b, select_alu, write_flags,
                                  input string scenario, input logic write_pc = 1'b0,
                                  input logic [2:0] memory_controls = 3'b000);
        if ({fetch_request, load_a, load_b, alu_to_a, load_flags, load_pc_target,
             memory_request, memory_write, memory_to_a}
            !== {request, write_a, write_b, select_alu, write_flags, write_pc, memory_controls})
            $fatal(1, "%s: got fetch=%b load_A=%b load_B=%b ALU_to_A=%b load_flags=%b load_PC=%b memory(req/write/to_A)=%b",
                   scenario, fetch_request, load_a, load_b, alu_to_a, load_flags, load_pc_target,
                   {memory_request, memory_write, memory_to_a});
    endtask

    task automatic check_status(input logic [2:0] expected, input string scenario);
        if ({running, halted, illegal_opcode} !== expected)
            $fatal(1, "%s: expected {running,halted,illegal}=%b, got %b",
                   scenario, expected, {running, halted, illegal_opcode});
    endtask

    task automatic begin_run;
        start = 1'b1;
        tick();
        start = 1'b0;
        check_status(3'b100, "Start enters running state");
    endtask

    // Emulate the fetch unit handshaking a request and later delivering a byte.
    task automatic deliver_byte(input logic [7:0] value);
        check_controls(1, 0, 0, 0, 0, "Request the next byte");
        tick();
        check_controls(1, 0, 0, 0, 0, "Keep requesting while fetch is not ready");
        fetch_ready = 1'b1;
        tick();
        fetch_ready = 1'b0;
        check_controls(0, 0, 0, 0, 0, "Do not write before the byte is valid");
        instruction = value;
        instruction_valid = 1'b1;
        #1;
    endtask

    task automatic complete_byte;
        tick();
        instruction_valid = 1'b0;
        #1;
    endtask

    task automatic check_branch(input logic [7:0] opcode, input logic zero_at_decode,
                                input logic expected_jump);
        flag_zero = zero_at_decode;
        deliver_byte(opcode);
        check_controls(0, 0, 0, 0, 0, "Conditional branch waits for its target");
        complete_byte();
        // The decision must survive the target fetch, even if the flag input changes.
        flag_zero = ~zero_at_decode;
        deliver_byte(8'hFF);
        check_controls(0, 0, 0, 0, 0, "Conditional branch uses the saved decision", expected_jump);
        complete_byte();
        check_status(3'b100, "The branch target byte did not halt execution");
    endtask

    initial begin
        reset = 1'b1;
        start = 1'b0;
        fetch_ready = 1'b0;
        instruction_valid = 1'b0;
        flag_zero = 1'b0;
        memory_ready = 1'b0;
        instruction = 8'h00;
        tick();
        reset = 1'b0;
        #1;
        check_status(3'b000, "Reset leaves the controller idle");
        check_controls(0, 0, 0, 0, 0, "Idle has no side effects");
        begin_run();

        deliver_byte(8'h10);
        check_controls(0, 0, 0, 0, 0, "LDI A opcode doesn't write before its operand");
        complete_byte();
        deliver_byte(8'hFF);
        check_controls(0, 1, 0, 0, 0, "FF in operand position loads A instead of halting");
        complete_byte();
        check_status(3'b100, "The FF operand did not halt");

        deliver_byte(8'h11);
        check_controls(0, 0, 0, 0, 0, "LDI B opcode doesn't write before its operand");
        complete_byte();
        deliver_byte(8'h20);
        check_controls(0, 0, 1, 0, 0, "20 in operand position loads B instead of adding");
        complete_byte();

        deliver_byte(8'h00);
        check_controls(0, 0, 0, 0, 0, "NOP doesn't write registers or flags");
        complete_byte();
        for (int value = 'h20; value <= 'h24; value++) begin
            deliver_byte(value[7:0]);
            check_controls(0, 1, 0, 1, 1, "ALU instructions write A and flags together");
            complete_byte();
        end

        deliver_byte(8'h30);
        check_controls(0, 0, 0, 0, 0, "JMP waits for its target");
        complete_byte();
        deliver_byte(8'hFF);
        check_controls(0, 0, 0, 0, 0, "JMP sends its target byte to the PC", 1'b1);
        complete_byte();
        check_status(3'b100, "Jumping to FF doesn't halt");

        check_branch(8'h31, 1'b0, 1'b0);
        check_branch(8'h31, 1'b1, 1'b1);
        check_branch(8'h32, 1'b0, 1'b1);
        check_branch(8'h32, 1'b1, 1'b0);

        deliver_byte(8'h40);
        check_controls(0, 0, 0, 0, 0, "LDA waits for its address");
        complete_byte();
        deliver_byte(8'hFF);
        check_controls(0, 0, 0, 0, 0, "LDA does not capture the address into A");
        complete_byte();
        tick();
        check_controls(0, 0, 0, 0, 0, "LDA stalls for the RAM port", 0, 3'b100);
        memory_ready = 1'b1;
        tick();
        memory_ready = 1'b0;
        check_controls(0, 1, 0, 0, 0, "LDA captures data after the RAM read", 0, 3'b001);
        tick();

        deliver_byte(8'h41);
        check_controls(0, 0, 0, 0, 0, "STA waits for its address");
        complete_byte();
        deliver_byte(8'h20);
        check_controls(0, 0, 0, 0, 0, "STA uses the address byte as data, not an opcode");
        complete_byte();
        tick();
        check_controls(0, 0, 0, 0, 0, "STA stalls until the RAM port accepts the write", 0, 3'b110);
        memory_ready = 1'b1;
        tick();
        memory_ready = 1'b0;

        deliver_byte(8'hFF);
        check_controls(0, 0, 0, 0, 0, "HALT has no register writes");
        complete_byte();
        check_status(3'b010, "HALT stops execution normally");
        start = 1'b1;
        tick();
        check_controls(0, 0, 0, 0, 0, "Start does not restart a halted processor");
        start = 1'b0;

        reset = 1'b1;
        tick();
        reset = 1'b0;
        begin_run();
        deliver_byte(8'h12);
        check_controls(0, 0, 0, 0, 0, "Reserved opcode has no register writes");
        complete_byte();
        check_status(3'b011, "Reserved opcode stops execution with a fault");
        tick();
        check_controls(0, 0, 0, 0, 0, "The faulted controller stays stopped");

        $display("PASS: control sequencing, operands, write-back, branches, memory, HALT, and faults.");
        $finish;
    end
endmodule
