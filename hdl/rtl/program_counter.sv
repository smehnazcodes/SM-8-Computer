module program_counter (
    input  logic       clk,
    input  logic       reset,
    input  logic       increment,
    input  logic       load_target,
    input  logic [7:0] target,
    output logic [7:0] address
);
    logic update_address;
    logic [7:0] incremented_address, next_address;

    or_gate enable_update (.a(increment), .b(load_target), .y(update_address));
    ripple_carry_adder_8 incrementer (
        .a(address), .b(8'h00), .carry_in(1'b1),
        .sum(incremented_address), .carry_out()
    );

    for (genvar bit_index = 0; bit_index < 8; bit_index++) begin : address_bit
        mux2 select_address (
            .d0(incremented_address[bit_index]), .d1(target[bit_index]),
            .select(load_target), .y(next_address[bit_index])
        );
    end

    register_8 address_register (
        .clk(clk), .reset(reset), .load(update_address),
        .data_in(next_address), .data_out(address)
    );
endmodule
