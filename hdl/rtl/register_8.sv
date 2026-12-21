module register_8 (
    input  logic       clk,
    input  logic       reset,
    input  logic       load,
    input  logic [7:0] data_in,
    output logic [7:0] data_out
);
    logic [7:0] next_data;

    for (genvar bit_index = 0; bit_index < 8; bit_index++) begin : bit_cell
        mux2 select_data (
            .d0(data_out[bit_index]), .d1(data_in[bit_index]),
            .select(load), .y(next_data[bit_index])
        );
        d_flip_flop store_bit (
            .clk(clk), .reset(reset), .d(next_data[bit_index]), .q(data_out[bit_index])
        );
    end
endmodule
