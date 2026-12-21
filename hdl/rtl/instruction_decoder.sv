module instruction_decoder (
    input  logic [7:0] opcode,
    output logic       opcode_legal,
    output logic       needs_operand,
    output logic       immediate_to_a,
    output logic       immediate_to_b,
    output logic       jump_absolute,
    output logic       jump_if_zero,
    output logic       jump_if_not_zero,
    output logic       load_a_from_memory,
    output logic       store_a_to_memory,
    output logic       alu_writeback,
    output logic [2:0] alu_op,
    output logic       halt
);
    always_comb begin
        opcode_legal = 1'b1;
        needs_operand = 1'b0;
        immediate_to_a = 1'b0;
        immediate_to_b = 1'b0;
        jump_absolute = 1'b0;
        jump_if_zero = 1'b0;
        jump_if_not_zero = 1'b0;
        load_a_from_memory = 1'b0;
        store_a_to_memory = 1'b0;
        alu_writeback = 1'b0;
        alu_op = 3'b000;
        halt = 1'b0;

        case (opcode)
            8'h00: ; // NOP has no action.
            8'h10: begin // LDI A, immediate
                needs_operand = 1'b1;
                immediate_to_a = 1'b1;
            end
            8'h11: begin // LDI B, immediate
                needs_operand = 1'b1;
                immediate_to_b = 1'b1;
            end
            8'h20, 8'h21, 8'h22, 8'h23, 8'h24: begin
                // ADD, SUB, AND, OR, XOR: low three bits match the ALU selector.
                alu_op = opcode[2:0];
                alu_writeback = 1'b1;
            end
            8'h30, 8'h31, 8'h32: begin // JMP, JZ, JNZ
                needs_operand = 1'b1;
                jump_absolute = (opcode == 8'h30);
                jump_if_zero = (opcode == 8'h31);
                jump_if_not_zero = (opcode == 8'h32);
            end
            8'h40, 8'h41: begin // LDA, STA
                needs_operand = 1'b1;
                load_a_from_memory = (opcode == 8'h40);
                store_a_to_memory = (opcode == 8'h41);
            end
            8'hFF: halt = 1'b1;
            default: opcode_legal = 1'b0;
        endcase
    end
endmodule
