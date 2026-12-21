module sm8_cpu (
    input  logic       clk,
    input  logic       reset,
    input  logic       start,
    input  logic       program_write,
    input  logic [7:0] program_address,
    input  logic [7:0] program_data,
    output logic       program_ready,
    output logic       running,
    output logic       halted,
    output logic       illegal_opcode,
    output logic [7:0] pc_address,
    output logic [7:0] instruction,
    output logic       instruction_valid,
    output logic [7:0] a_out,
    output logic [7:0] b_out,
    output logic       flag_zero,
    output logic       flag_carry
);
    logic fetch_request, fetch_ready, memory_data_ready;
    logic opcode_legal, needs_operand, immediate_to_a, immediate_to_b;
    logic jump_absolute, jump_if_zero, jump_if_not_zero, alu_writeback, halt;
    logic load_a_from_memory, store_a_to_memory;
    logic memory_request, memory_write, memory_to_a;
    logic load_a, load_b, load_flags, alu_to_a, load_pc_target;
    logic [2:0] alu_op;
    logic [7:0] memory_read_data, datapath_bus;

    // Programming uses the data port only while execution is stopped.
    assign program_ready = memory_data_ready && !running;
    assign datapath_bus = memory_to_a ? memory_read_data : instruction;

    instruction_fetch fetch_unit (
        .clk(clk), .reset(reset), .fetch_request(fetch_request), .fetch_ready(fetch_ready),
        .load_pc_target(load_pc_target), .pc_target(instruction),
        .instruction_valid(instruction_valid), .instruction(instruction), .pc_address(pc_address),
        .data_enable(running ? memory_request : (program_write && program_ready)),
        .data_write(running ? memory_write : 1'b1),
        .data_address(running ? instruction : program_address),
        .data_write_data(running ? a_out : program_data),
        .data_ready(memory_data_ready), .data_read_data(memory_read_data)
    );

    instruction_decoder decoder (
        .opcode(instruction), .opcode_legal(opcode_legal), .needs_operand(needs_operand),
        .immediate_to_a(immediate_to_a), .immediate_to_b(immediate_to_b), .jump_absolute(jump_absolute),
        .jump_if_zero(jump_if_zero), .jump_if_not_zero(jump_if_not_zero),
        .load_a_from_memory(load_a_from_memory), .store_a_to_memory(store_a_to_memory),
        .alu_writeback(alu_writeback), .alu_op(alu_op), .halt(halt)
    );

    control_unit controller (
        .clk(clk), .reset(reset), .start(start), .fetch_ready(fetch_ready),
        .instruction_valid(instruction_valid), .opcode_legal(opcode_legal),
        .needs_operand(needs_operand), .immediate_to_a(immediate_to_a),
        .immediate_to_b(immediate_to_b), .jump_absolute(jump_absolute),
        .jump_if_zero(jump_if_zero), .jump_if_not_zero(jump_if_not_zero), .flag_zero(flag_zero),
        .load_a_from_memory(load_a_from_memory), .store_a_to_memory(store_a_to_memory),
        .memory_ready(memory_data_ready),
        .alu_writeback(alu_writeback), .halt(halt),
        .fetch_request(fetch_request), .load_a(load_a), .load_b(load_b), .alu_to_a(alu_to_a),
        .load_flags(load_flags), .load_pc_target(load_pc_target),
        .memory_request(memory_request), .memory_write(memory_write), .memory_to_a(memory_to_a),
        .running(running), .halted(halted), .illegal_opcode(illegal_opcode)
    );

    operand_datapath_8 datapath (
        .clk(clk), .reset(reset), .bus_in(datapath_bus), .load_a(load_a), .load_b(load_b),
        .load_flags(load_flags), .alu_to_a(alu_to_a), .alu_op(alu_op), .a_out(a_out),
        .b_out(b_out), .alu_result(), .alu_zero(), .alu_carry(),
        .flag_zero(flag_zero), .flag_carry(flag_carry)
    );
endmodule
