module control_unit (
    input  logic clk,
    input  logic reset,
    input  logic start,
    input  logic fetch_ready,
    input  logic instruction_valid,
    input  logic opcode_legal,
    input  logic needs_operand,
    input  logic immediate_to_a,
    input  logic immediate_to_b,
    input  logic jump_absolute,
    input  logic jump_if_zero,
    input  logic jump_if_not_zero,
    input  logic flag_zero,
    input  logic load_a_from_memory,
    input  logic store_a_to_memory,
    input  logic memory_ready,
    input  logic alu_writeback,
    input  logic halt,
    output logic fetch_request,
    output logic load_a,
    output logic load_b,
    output logic alu_to_a,
    output logic load_flags,
    output logic load_pc_target,
    output logic memory_request,
    output logic memory_write,
    output logic memory_to_a,
    output logic running,
    output logic halted,
    output logic illegal_opcode
);
    typedef enum logic [3:0] {
        IDLE, REQUEST_OPCODE, WAIT_OPCODE, REQUEST_OPERAND, WAIT_OPERAND,
        REQUEST_MEMORY, CAPTURE_MEMORY_READ, HALTED, FAULTED
    } state_t;

    state_t state, next_state;
    logic operand_to_a, operand_to_b, operand_to_pc;
    logic operand_memory_access, operand_memory_write;

    assign halted = (state == HALTED) || (state == FAULTED);
    assign running = (state != IDLE) && !halted;
    assign illegal_opcode = (state == FAULTED);

    always_ff @(posedge clk) begin
        if (reset) begin
            state <= IDLE;
            operand_to_a <= 1'b0;
            operand_to_b <= 1'b0;
            operand_to_pc <= 1'b0;
            operand_memory_access <= 1'b0;
            operand_memory_write <= 1'b0;
        end else begin
            state <= next_state;
            if (state == WAIT_OPCODE && next_state == REQUEST_OPERAND) begin
                // The next fetch replaces the opcode byte with the operand.
                operand_to_a <= immediate_to_a;
                operand_to_b <= immediate_to_b;
                operand_to_pc <= jump_absolute ||
                                 (jump_if_zero && flag_zero) ||
                                 (jump_if_not_zero && !flag_zero);
                operand_memory_access <= load_a_from_memory || store_a_to_memory;
                operand_memory_write <= store_a_to_memory;
            end
        end
    end

    always_comb begin
        next_state = state;
        fetch_request = 1'b0;
        load_a = 1'b0;
        load_b = 1'b0;
        alu_to_a = 1'b0;
        load_flags = 1'b0;
        load_pc_target = 1'b0;
        memory_request = 1'b0;
        memory_write = 1'b0;
        memory_to_a = 1'b0;

        if (!reset) begin
            case (state)
                IDLE: if (start)
                    next_state = REQUEST_OPCODE;
                REQUEST_OPCODE: begin
                    fetch_request = 1'b1;
                    if (fetch_ready)
                        next_state = WAIT_OPCODE;
                end
                WAIT_OPCODE: if (instruction_valid) begin
                    if (!opcode_legal)
                        next_state = FAULTED;
                    else if (halt)
                        next_state = HALTED;
                    else if (needs_operand)
                        next_state = REQUEST_OPERAND;
                    else begin
                        load_a = alu_writeback;
                        alu_to_a = alu_writeback;
                        load_flags = alu_writeback;
                        next_state = REQUEST_OPCODE;
                    end
                end
                REQUEST_OPERAND: begin
                    fetch_request = 1'b1;
                    if (fetch_ready)
                        next_state = WAIT_OPERAND;
                end
                WAIT_OPERAND: if (instruction_valid) begin
                    if (operand_memory_access)
                        next_state = REQUEST_MEMORY;
                    else begin
                        load_a = operand_to_a;
                        load_b = operand_to_b;
                        load_pc_target = operand_to_pc;
                        next_state = REQUEST_OPCODE;
                    end
                end
                REQUEST_MEMORY: begin
                    memory_request = 1'b1;
                    memory_write = operand_memory_write;
                    if (memory_ready) begin
                        if (operand_memory_write)
                            next_state = REQUEST_OPCODE;
                        else
                            next_state = CAPTURE_MEMORY_READ;
                    end
                end
                CAPTURE_MEMORY_READ: begin
                    // The synchronous read issued on the previous edge is now available.
                    load_a = 1'b1;
                    memory_to_a = 1'b1;
                    next_state = REQUEST_OPCODE;
                end
                HALTED, FAULTED: ; // Only reset leaves either terminal state.
                default: next_state = FAULTED;
            endcase
        end
    end
endmodule
