module status_register (
    input  logic clk,
    input  logic reset,
    input  logic load,
    input  logic zero_in,
    input  logic carry_in,
    output logic zero,
    output logic carry
);
    logic next_zero, next_carry;

    mux2 select_zero (.d0(zero), .d1(zero_in), .select(load), .y(next_zero));
    mux2 select_carry (.d0(carry), .d1(carry_in), .select(load), .y(next_carry));
    d_flip_flop store_zero (.clk(clk), .reset(reset), .d(next_zero), .q(zero));
    d_flip_flop store_carry (.clk(clk), .reset(reset), .d(next_carry), .q(carry));
endmodule
