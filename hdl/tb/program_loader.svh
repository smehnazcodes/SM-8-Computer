// Shared by testbenches with the CPU programming-port signals and a tick task.
task automatic write_program_byte(input logic [7:0] address, value);
    @(negedge clk);
    if (program_ready !== 1'b1)
        $fatal(1, "Programming port not ready for address %h", address);
    program_write = 1'b1;
    program_address = address;
    program_data = value;
    tick();
    program_write = 1'b0;
endtask

task automatic load_program_file(input string path);
    integer file_handle, scan_result, byte_count;
    logic [31:0] value;
    file_handle = $fopen(path, "r");
    if (file_handle == 0)
        $fatal(1, "Could not open program image: %s", path);

    byte_count = 0;
    scan_result = $fscanf(file_handle, "%h", value);
    while (scan_result == 1) begin
        if (byte_count == 256 || $isunknown(value) || value > 32'hFF)
            $fatal(1, "Invalid byte or oversized program in %s at byte %0d", path, byte_count);
        write_program_byte(byte_count[7:0], value[7:0]);
        byte_count++;
        scan_result = $fscanf(file_handle, "%h", value);
    end
    if (!$feof(file_handle) || byte_count == 0)
        $fatal(1, "Invalid or empty program image: %s", path);
    $fclose(file_handle);
    $display("Loaded %0d bytes from %s.", byte_count, path);
endtask
