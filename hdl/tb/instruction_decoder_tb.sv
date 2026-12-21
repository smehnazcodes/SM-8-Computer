module instruction_decoder_tb;
    timeunit 1ns;
    timeprecision 1ps;

    logic [7:0] opcode;
    logic opcode_legal, needs_operand, immediate_to_a, immediate_to_b;
    logic jump_absolute, jump_if_zero, jump_if_not_zero, alu_writeback, halt;
    logic load_a_from_memory, store_a_to_memory;
    logic [2:0] alu_op;

    instruction_decoder dut (
        .opcode(opcode), .opcode_legal(opcode_legal), .needs_operand(needs_operand),
        .immediate_to_a(immediate_to_a), .immediate_to_b(immediate_to_b), .jump_absolute(jump_absolute),
        .jump_if_zero(jump_if_zero), .jump_if_not_zero(jump_if_not_zero),
        .load_a_from_memory(load_a_from_memory), .store_a_to_memory(store_a_to_memory),
        .alu_writeback(alu_writeback), .alu_op(alu_op), .halt(halt)
    );

    task automatic check_decode(input logic [7:0] value,
                                input logic legal, load_a, load_b, writeback, stop,
                                input logic [2:0] selector,
                                input logic [2:0] branch = 3'b000,
                                input logic [1:0] memory_action = 2'b00);
        opcode = value;
        #1;
        if ({opcode_legal, needs_operand, immediate_to_a, immediate_to_b,
             jump_absolute, jump_if_zero, jump_if_not_zero, load_a_from_memory, store_a_to_memory,
             alu_writeback, halt, alu_op}
            !== {legal, (load_a || load_b || (|branch) || (|memory_action)), load_a, load_b,
                 branch, memory_action, writeback, stop, selector})
            $fatal(1, "Opcode %h: got legal=%b operand=%b load_A=%b load_B=%b JMP/JZ/JNZ=%b LDA/STA=%b writeback=%b halt=%b ALU=%b",
                   opcode, opcode_legal, needs_operand, immediate_to_a, immediate_to_b,
                   {jump_absolute, jump_if_zero, jump_if_not_zero},
                   {load_a_from_memory, store_a_to_memory}, alu_writeback, halt, alu_op);
    endtask

    initial begin
        //                   legal  A  B  ALU halt  selector
        check_decode(8'h00,    1,   0, 0,  0,  0,  3'b000);
        check_decode(8'h10,    1,   1, 0,  0,  0,  3'b000);
        check_decode(8'h11,    1,   0, 1,  0,  0,  3'b000);
        check_decode(8'h20,    1,   0, 0,  1,  0,  3'b000);
        check_decode(8'h21,    1,   0, 0,  1,  0,  3'b001);
        check_decode(8'h22,    1,   0, 0,  1,  0,  3'b010);
        check_decode(8'h23,    1,   0, 0,  1,  0,  3'b011);
        check_decode(8'h24,    1,   0, 0,  1,  0,  3'b100);
        check_decode(8'h30,    1,   0, 0,  0,  0,  3'b000, 3'b100);
        check_decode(8'h31,    1,   0, 0,  0,  0,  3'b000, 3'b010);
        check_decode(8'h32,    1,   0, 0,  0,  0,  3'b000, 3'b001);
        check_decode(8'h40,    1,   0, 0,  0,  0,  3'b000, 3'b000, 2'b10);
        check_decode(8'h41,    1,   0, 0,  0,  0,  3'b000, 3'b000, 2'b01);
        check_decode(8'hFF,    1,   0, 0,  0,  1,  3'b000);

        for (int value = 0; value < 256; value++) begin
            case (value[7:0])
                8'h00, 8'h10, 8'h11, 8'h20, 8'h21, 8'h22, 8'h23, 8'h24,
                8'h30, 8'h31, 8'h32, 8'h40, 8'h41, 8'hFF: ;
                default: check_decode(value[7:0], 0, 0, 0, 0, 0, 3'b000);
            endcase
        end

        $display("PASS: all 256 opcode bytes (14 legal and 242 reserved).");
        $finish;
    end
endmodule
