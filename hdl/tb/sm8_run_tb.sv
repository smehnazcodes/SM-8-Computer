module sm8_run_tb;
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

    task automatic record_cycle(input integer trace_file, cycle);
        $fdisplay(trace_file, "%0d,%0d,%02h,%02h,%b,%02h,%02h,%b,%b,%b,%b,%b",
                  cycle, $time, pc_address, instruction, instruction_valid, a_out, b_out,
                  flag_zero, flag_carry, running, halted, illegal_opcode);
    endtask

    initial begin
        string program_path, trace_path, waveform_path;
        int max_cycles, cycle, trace_file;

        if (!$value$plusargs("program=%s", program_path) ||
            !$value$plusargs("trace=%s", trace_path) ||
            !$value$plusargs("waveform=%s", waveform_path) ||
            !$value$plusargs("max_cycles=%d", max_cycles) || max_cycles < 1)
            $fatal(1, "Expected +program, +trace, +waveform, and positive +max_cycles");

        reset = 1'b1;
        start = 1'b0;
        program_write = 1'b0;
        program_address = 8'h00;
        program_data = 8'h00;
        tick();
        reset = 1'b0;
        load_program_file(program_path);

        trace_file = $fopen(trace_path, "w");
        if (trace_file == 0)
            $fatal(1, "Could not open trace output: %s", trace_path);
        $dumpfile(waveform_path);
        $dumpvars(1, sm8_run_tb);
        $fdisplay(trace_file, "cycle,time_ns,pc,ir,fetch_valid,a,b,z,c,running,halted,illegal_opcode");

        cycle = 0;
        record_cycle(trace_file, cycle);
        start = 1'b1;
        while (halted !== 1'b1 && cycle < max_cycles) begin
            tick();
            start = 1'b0;
            cycle++;
            record_cycle(trace_file, cycle);
        end
        $fclose(trace_file);

        if (halted !== 1'b1)
            $fatal(1, "Cycle limit (%0d) reached at PC=%02h", max_cycles, pc_address);
        if (illegal_opcode !== 1'b0)
            $fatal(1, "Illegal opcode %02h at address %02h", instruction, pc_address - 8'd1);
        $display("HALT after %0d cycles: A=%02h B=%02h Z=%b C=%b PC=%02h",
                 cycle, a_out, b_out, flag_zero, flag_carry, pc_address);
        $finish;
    end
endmodule
