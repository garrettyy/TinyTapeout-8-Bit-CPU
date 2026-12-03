`timescale 1ns/1ps

module dmem_tb;
    localparam integer DEPTH = 8;
    localparam integer ADDR_WIDTH = $clog2(DEPTH);
    logic clk = 0;
    logic rst_n = 1;
    logic [7:0] st_data = 0;
    logic [ADDR_WIDTH-1:0] st_address = 0, ld_addr = 0;
    logic mem_write = 0;
    logic [7:0] ld_data, dmem_out;
    logic [7:0] expected [0:DEPTH-1];
    integer checks = 0;

    dmem #(.DMEM_SIZE(DEPTH)) dut (.*);

    task automatic check_all;
        for (integer i = 0; i < DEPTH; i = i + 1) begin
            ld_addr = ADDR_WIDTH'(i);
            #1;
            if (ld_data !== expected[i])
                $fatal(1, "address %0d: got %h, expected %h",
                       i, ld_data, expected[i]);
            checks = checks + 1;
        end
        if (dmem_out !== expected[0])
            $fatal(1, "Result port returned %h instead of mem[0]=%h", dmem_out, expected[0]);
    endtask

    initial begin
        // Reset must clear memory without requiring a clock edge.
        #1 rst_n = 0;
        for (integer i = 0; i < DEPTH; i = i + 1)
            expected[i] = 0;
        check_all();
        rst_n = 1;

        // Exercise every byte at every write address. Check all entries before
        // and after the edge to verify synchronous writes and address isolation.
        for (integer address = 0; address < DEPTH; address = address + 1) begin
            for (integer value = 0; value < 256; value = value + 1) begin
                st_address = ADDR_WIDTH'(address);
                st_data = 8'(value);
                mem_write = 1;
                check_all();
                clk = 1;
                expected[address] = st_data;
                check_all();
                clk = 0;
            end
        end

        // A disabled write must preserve all entries.
        mem_write = 0;
        st_data = 8'h42;
        #1 clk = 1;
        check_all();
        clk = 0;

        // Assert reset after writes, with write enabled. Reset takes priority
        // both asynchronously and on a subsequent rising clock edge.
        mem_write = 1;
        #1 rst_n = 0;
        for (integer i = 0; i < DEPTH; i = i + 1)
            expected[i] = 0;
        check_all();
        clk = 1;
        check_all();
        clk = 0;
        mem_write = 0;
        rst_n = 1;
        check_all();

        $display("PASS: %0d data memory checks", checks);
        $finish;
    end
endmodule
