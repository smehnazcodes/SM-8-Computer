module ram_256x8_tb;
    timeunit 1ns;
    timeprecision 1ps;

    logic clk = 1'b0;
    logic enable, write_enable;
    logic [7:0] address, write_data, read_data;

    ram_256x8 dut (
        .clk(clk), .enable(enable), .write_enable(write_enable), .address(address),
        .write_data(write_data), .read_data(read_data)
    );

    always #5 clk = ~clk;

    task automatic access_byte(input logic access_enabled, input logic write_byte,
                               input logic [7:0] byte_address, value);
        @(negedge clk);
        enable = access_enabled;
        write_enable = write_byte;
        address = byte_address;
        write_data = value;
        @(posedge clk); #1;
    endtask

    task automatic check_read(input logic [7:0] expected, input string scenario);
        if (read_data !== expected)
            $fatal(1, "%s at address %h: expected %h, got %h",
                   scenario, address, expected, read_data);
    endtask

    initial begin
        enable = 1'b0;
        write_enable = 1'b0;
        address = 8'h00;
        write_data = 8'h00;

        for (int location = 0; location < 256; location++)
            access_byte(1'b1, 1'b1, location[7:0], location[7:0] ^ 8'hA5);

        for (int location = 0; location < 256; location++) begin
            access_byte(1'b1, 1'b0, location[7:0], 8'h00);
            check_read(location[7:0] ^ 8'hA5, "Read back the address-dependent pattern");
        end

        @(negedge clk);
        address = 8'h00;
        #1;
        check_read(8'h5A, "Changing the address does not update read_data before the edge");
        @(posedge clk); #1;
        check_read(8'hA5, "Read updates at the rising edge");

        access_byte(1'b0, 1'b0, 8'hFF, 8'h00);
        check_read(8'hA5, "A disabled read holds the previous output");
        access_byte(1'b0, 1'b1, 8'h00, 8'h00);
        check_read(8'hA5, "A disabled write holds the previous output");
        access_byte(1'b1, 1'b0, 8'h00, 8'h00);
        check_read(8'hA5, "A disabled write does not change memory");

        access_byte(1'b1, 1'b1, 8'h00, 8'hC3);
        check_read(8'hA5, "An enabled write leaves read_data unchanged");
        access_byte(1'b1, 1'b0, 8'h00, 8'h00);
        check_read(8'hC3, "A subsequent read returns the overwritten byte");
        access_byte(1'b1, 1'b0, 8'h01, 8'h00);
        check_read(8'hA4, "The neighboring byte is unchanged");

        $display("PASS: all 256 RAM addresses, synchronous reads, and write/enable behavior.");
        $finish;
    end
endmodule
