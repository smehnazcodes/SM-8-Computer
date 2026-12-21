module sm8_cpu_tb;
    timeunit 1ns;
    timeprecision 1ps;

    logic clk = 1'b0;
    logic reset, start, program_write, program_ready, running, halted, illegal_opcode;
    logic instruction_valid, flag_zero, flag_carry;
    logic [7:0] program_address, program_data, pc_address, instruction, a_out, b_out;

    sm8_cpu dut (
        .clk(clk), .reset(reset), .start(start), .program_write(program_write),
        .program_address(program_address), .program_data(program_data),
        .program_ready(program_ready), .running(running), .halted(halted),
        .illegal_opcode(illegal_opcode), .pc_address(pc_address), .instruction(instruction),
        .instruction_valid(instruction_valid), .a_out(a_out), .b_out(b_out),
        .flag_zero(flag_zero), .flag_carry(flag_carry)
    );

    always #5 clk = ~clk;

    task automatic tick;
        @(posedge clk); #1;
    endtask

    `include "hdl/tb/program_loader.svh"

    task automatic start_cpu;
        start = 1'b1;
        tick();
        start = 1'b0;
        if ({running, halted, illegal_opcode, program_ready} !== 4'b1000)
            $fatal(1, "Start must enable execution and disable programming");
    endtask

    task automatic execute_byte(input logic [7:0] next_pc, expected_byte);
        int cycles;
        cycles = 0;
        while (instruction_valid !== 1'b1 && cycles < 8) begin
            tick();
            cycles++;
        end
        if ({instruction_valid, pc_address, instruction} !== {1'b1, next_pc, expected_byte})
            $fatal(1, "Expected fetched byte %h with PC=%h; got valid=%b PC=%h byte=%h",
                   expected_byte, next_pc, instruction_valid, pc_address, instruction);
        tick(); // The controller consumes the fetched byte on this edge.
    endtask

    task automatic check_datapath(input logic [7:0] expected_a, expected_b,
                                  input logic [1:0] expected_flags, input string scenario);
        if ({a_out, b_out, flag_zero, flag_carry} !== {expected_a, expected_b, expected_flags})
            $fatal(1, "%s: expected A=%h B=%h ZC=%b; got A=%h B=%h ZC=%b",
                   scenario, expected_a, expected_b, expected_flags,
                   a_out, b_out, {flag_zero, flag_carry});
    endtask

    task automatic run_jump_demo(input string path);
        load_program_file(path);
        start_cpu();

        execute_byte(8'h01, 8'h30);
        execute_byte(8'h02, 8'h05);
        if (pc_address !== 8'h05)
            $fatal(1, "Forward JMP did not load the address of entry");
        check_datapath(8'h00, 8'h00, 2'b00, "Forward jump leaves registers and flags alone");

        execute_byte(8'h06, 8'h10);
        execute_byte(8'h07, 8'h2A);
        check_datapath(8'h2A, 8'h00, 2'b00, "The forward jump lands on LDI A");

        execute_byte(8'h08, 8'h30);
        execute_byte(8'h09, 8'h02);
        if (pc_address !== 8'h02)
            $fatal(1, "Backward JMP did not load the address of done");
        execute_byte(8'h03, 8'hFF);
        repeat (2) begin
            tick();
            if ({running, halted, illegal_opcode, instruction_valid, pc_address}
                !== {4'b0100, 8'h03})
                $fatal(1, "The jump target must halt before any fall-through instructions");
            check_datapath(8'h2A, 8'h00, 2'b00, "The jump program leaves B and flags alone");
        end

        $display("PASS: the assembled jump demo takes forward and backward jumps.");
    endtask

    task automatic run_branch_demo(input string path);
        load_program_file(path);
        start_cpu();

        execute_byte(8'h01, 8'h10);
        execute_byte(8'h02, 8'h03);
        execute_byte(8'h03, 8'h11);
        execute_byte(8'h04, 8'h01);

        for (int remaining = 2; remaining >= 0; remaining--) begin
            execute_byte(8'h05, 8'h21);
            check_datapath(remaining[7:0], 8'h01, {remaining == 0, 1'b1}, "Countdown SUB");

            execute_byte(8'h06, 8'h31);
            execute_byte(8'h07, 8'h0A);
            if (remaining == 0) begin
                if (pc_address !== 8'h0A)
                    $fatal(1, "JZ should take the exit on zero");
            end else begin
                if (pc_address !== 8'h07)
                    $fatal(1, "Untaken JZ should fall through past its target byte");
                execute_byte(8'h08, 8'h32);
                execute_byte(8'h09, 8'h04);
                if (pc_address !== 8'h04)
                    $fatal(1, "JNZ should loop while the stored Z flag is clear");
            end
        end

        execute_byte(8'h0B, 8'h32);
        execute_byte(8'h0C, 8'h0D);
        if (pc_address !== 8'h0C)
            $fatal(1, "Untaken JNZ should fall through past its target byte");
        execute_byte(8'h0D, 8'hFF);
        if ({running, halted, illegal_opcode} !== 3'b010)
            $fatal(1, "The countdown program must halt normally");
        check_datapath(8'h00, 8'h01, 2'b11, "Branches leave operands and stored flags unchanged");

        $display("PASS: the assembled countdown takes and skips both conditional branches.");
    endtask

    task automatic run_memory_demo(input string path);
        load_program_file(path);
        start_cpu();

        execute_byte(8'h01, 8'h11);
        execute_byte(8'h02, 8'h01);
        execute_byte(8'h03, 8'h10);
        execute_byte(8'h04, 8'hFF);
        execute_byte(8'h05, 8'h20);
        check_datapath(8'h00, 8'h01, 2'b11, "Set flags before memory operations");

        execute_byte(8'h06, 8'h10);
        execute_byte(8'h07, 8'h5A);
        execute_byte(8'h08, 8'h41);
        execute_byte(8'h09, 8'hFE);
        tick(); // RAM accepts the store.
        check_datapath(8'h5A, 8'h01, 2'b11, "First STA preserves A, B, and flags");

        execute_byte(8'h0A, 8'h10);
        execute_byte(8'h0B, 8'hA5);
        execute_byte(8'h0C, 8'h41);
        execute_byte(8'h0D, 8'hFF);
        tick();
        check_datapath(8'hA5, 8'h01, 2'b11, "Second STA preserves A, B, and flags");

        execute_byte(8'h0E, 8'h10);
        execute_byte(8'h0F, 8'h00);
        execute_byte(8'h10, 8'h40);
        execute_byte(8'h11, 8'hFE);
        check_datapath(8'h00, 8'h01, 2'b11, "LDA has fetched the address but not the data");
        tick(); // RAM registers the read output, but A still holds its old value.
        check_datapath(8'h00, 8'h01, 2'b11, "A holds while RAM completes the read");
        if ({pc_address, instruction_valid} !== {8'h11, 1'b0})
            $fatal(1, "LDA must not advance the PC or fetch an instruction during the data read");
        tick();
        check_datapath(8'h5A, 8'h01, 2'b11, "LDA reads back address FE without changing flags");

        execute_byte(8'h12, 8'h40);
        execute_byte(8'h13, 8'hFF);
        repeat (2) tick();
        check_datapath(8'hA5, 8'h01, 2'b11, "LDA reads a different byte from address FF");
        execute_byte(8'h14, 8'hFF);
        if ({running, halted, illegal_opcode} !== 3'b010)
            $fatal(1, "The memory demo must halt normally");

        $display("PASS: the assembled memory demo stores and loads through the shared RAM.");
    endtask

    initial begin
        string program_file, jump_file, branch_file, memory_file;
        bit jump_demo, branch_demo, memory_demo;
        jump_demo = $value$plusargs("jump_program=%s", jump_file);
        branch_demo = $value$plusargs("branch_program=%s", branch_file);
        memory_demo = $value$plusargs("memory_program=%s", memory_file);
        if (memory_demo)
            $dumpfile("hdl/build/memory_demo.vcd");
        else if (branch_demo)
            $dumpfile("hdl/build/countdown.vcd");
        else if (jump_demo)
            $dumpfile("hdl/build/jump_demo.vcd");
        else
            $dumpfile("hdl/build/sm8_cpu.vcd");
        $dumpvars(1, sm8_cpu_tb);

        reset = 1'b1;
        start = 1'b0;
        program_write = 1'b0;
        program_address = 8'h00;
        program_data = 8'h00;
        tick();
        reset = 1'b0;
        check_datapath(8'h00, 8'h00, 2'b00, "Initial reset");

        if (memory_demo) begin
            run_memory_demo(memory_file);
            $finish;
        end

        if (branch_demo) begin
            run_branch_demo(branch_file);
            $finish;
        end

        if (jump_demo) begin
            run_jump_demo(jump_file);
            $finish;
        end

        if ($value$plusargs("program=%s", program_file)) begin
            load_program_file(program_file);
        end else begin
            write_program_byte(8'h00, 8'h10); // LDI A, FF
            write_program_byte(8'h01, 8'hFF);
            write_program_byte(8'h02, 8'h11); // LDI B, 01
            write_program_byte(8'h03, 8'h01);
            write_program_byte(8'h04, 8'h20); // ADD
            write_program_byte(8'h05, 8'h21); // SUB
            write_program_byte(8'h06, 8'h22); // AND
            write_program_byte(8'h07, 8'h11); // LDI B, 80
            write_program_byte(8'h08, 8'h80);
            write_program_byte(8'h09, 8'h23); // OR
            write_program_byte(8'h0A, 8'h24); // XOR
            write_program_byte(8'h0B, 8'h22); // AND
            write_program_byte(8'h0C, 8'h00); // NOP
            write_program_byte(8'h0D, 8'hFF); // HALT
        end
        write_program_byte(8'h0E, 8'h12); // Reserved opcode; must never be fetched.

        start_cpu();
        execute_byte(8'h01, 8'h10);
        check_datapath(8'h00, 8'h00, 2'b00, "Wait for LDI A operand");
        execute_byte(8'h02, 8'hFF);
        check_datapath(8'hFF, 8'h00, 2'b00, "FF loads as data");

        program_address = 8'h02;
        program_data = 8'hFF;
        program_write = 1'b1;
        tick();
        program_write = 1'b0;
        execute_byte(8'h03, 8'h11); // The attempted write must not change this opcode.
        execute_byte(8'h04, 8'h01);
        check_datapath(8'hFF, 8'h01, 2'b00, "LDI B preserves A and flags");
        execute_byte(8'h05, 8'h20);
        check_datapath(8'h00, 8'h01, 2'b11, "ADD wraps and sets both flags");
        execute_byte(8'h06, 8'h21);
        check_datapath(8'hFF, 8'h01, 2'b00, "SUB borrows");
        execute_byte(8'h07, 8'h22);
        check_datapath(8'h01, 8'h01, 2'b00, "First AND");

        execute_byte(8'h08, 8'h11);
        execute_byte(8'h09, 8'h80);
        check_datapath(8'h01, 8'h80, 2'b00, "Reload B");
        execute_byte(8'h0A, 8'h23);
        check_datapath(8'h81, 8'h80, 2'b00, "OR sets the high bit");
        execute_byte(8'h0B, 8'h24);
        check_datapath(8'h01, 8'h80, 2'b00, "XOR clears the high bit");
        execute_byte(8'h0C, 8'h22);
        check_datapath(8'h00, 8'h80, 2'b10, "Second AND sets zero");
        execute_byte(8'h0D, 8'h00);
        check_datapath(8'h00, 8'h80, 2'b10, "NOP preserves state");

        execute_byte(8'h0E, 8'hFF);
        repeat (3) begin
            tick();
            if ({running, halted, illegal_opcode, instruction_valid, pc_address}
                !== {4'b0100, 8'h0E})
                $fatal(1, "HALT must stop fetching and preserve the next PC address");
            check_datapath(8'h00, 8'h80, 2'b10, "HALT preserves A, B, and flags");
        end

        reset = 1'b1;
        tick();
        reset = 1'b0;
        write_program_byte(8'h00, 8'h12);
        start_cpu();
        execute_byte(8'h01, 8'h12);
        if ({running, halted, illegal_opcode} !== 3'b011)
            $fatal(1, "A reserved opcode must stop execution with an illegal-opcode flag");
        check_datapath(8'h00, 8'h00, 2'b00, "Illegal opcode has no datapath side effects");

        $display("PASS: SM-8 runs all nine instructions, halts, and faults on a reserved opcode.");
        $finish;
    end
endmodule
