module ram_256x8 (
    input  logic       clk,
    input  logic       enable,
    input  logic       write_enable,
    input  logic [7:0] address,
    input  logic [7:0] write_data,
    output logic [7:0] read_data
);
    // Contents are not reset; write each byte before relying on its value.
    logic [7:0] memory [0:255];

    always_ff @(posedge clk) begin
        if (enable) begin
            if (write_enable)
                memory[address] <= write_data;
            else
                read_data <= memory[address];
        end
    end
endmodule
