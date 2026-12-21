module instruction_fetch (
    input  logic       clk,
    input  logic       reset,
    input  logic       fetch_request,
    input  logic       load_pc_target,
    input  logic [7:0] pc_target,
    output logic       fetch_ready,
    output logic       instruction_valid,
    output logic [7:0] instruction,
    output logic [7:0] pc_address,
    input  logic       data_enable,
    input  logic       data_write,
    input  logic [7:0] data_address,
    input  logic [7:0] data_write_data,
    output logic       data_ready,
    output logic [7:0] data_read_data
);
    logic fetch_pending, start_fetch, data_access, redirect_pc;
    logic ram_enable, ram_write;
    logic [7:0] ram_address, ram_read_data;

    // An idle-cycle data access has priority over starting a fetch.
    assign data_ready = !reset && !fetch_pending;
    // A redirect accepted while idle must not read from the old PC.
    assign redirect_pc = load_pc_target && data_ready;
    assign fetch_ready = data_ready && !data_enable && !redirect_pc;
    assign start_fetch = fetch_request && fetch_ready;
    assign data_access = data_enable && data_ready;

    assign ram_enable = start_fetch || data_access;
    assign ram_write = data_access && data_write;
    assign ram_address = start_fetch ? pc_address : data_address;
    assign data_read_data = ram_read_data;

    always_ff @(posedge clk) begin
        if (reset) begin
            fetch_pending <= 1'b0;
            instruction_valid <= 1'b0;
        end else begin
            fetch_pending <= start_fetch;
            instruction_valid <= fetch_pending;
        end
    end

    program_counter pc (
        .clk(clk), .reset(reset), .increment(fetch_pending), .load_target(redirect_pc),
        .target(pc_target), .address(pc_address)
    );
    ram_256x8 memory (
        .clk(clk), .enable(ram_enable), .write_enable(ram_write), .address(ram_address),
        .write_data(data_write_data), .read_data(ram_read_data)
    );
    register_8 instruction_register (
        .clk(clk), .reset(reset), .load(fetch_pending),
        .data_in(ram_read_data), .data_out(instruction)
    );
endmodule
