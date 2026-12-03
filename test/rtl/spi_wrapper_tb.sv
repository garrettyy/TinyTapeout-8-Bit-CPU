`timescale 1ns/1ps

module spi_wrapper_tb;
    localparam integer CORE_HALF_PERIOD = 10;
    localparam integer SPI_HALF_PERIOD = 160;

    logic clk = 0;
    logic rst_n = 1;
    logic sclk = 0;
    logic cs_n = 1;
    logic mosi = 0;
    wire miso;

    integer executed_instructions = 0;
    logic [7:0] received_byte;

    spi_wrapper dut (.*);

    always #(CORE_HALF_PERIOD) clk = ~clk;

    always @(posedge clk) begin
        if (rst_n && dut.state == dut.EXECUTE) begin
            if (dut.cpu_inst.pc_address !== 2'(executed_instructions % 4))
                $fatal(1, "Unexpected PC %0d at execution edge %0d",
                       dut.cpu_inst.pc_address, executed_instructions);
            executed_instructions = executed_instructions + 1;
        end
    end

    // SPI mode 0, MSB first. Allow time for the slave to detect CS and SCLK.
    task automatic transfer_byte(input logic [7:0] outgoing,
                                 output logic [7:0] incoming);
        incoming = '0;
        for (integer bit_index = 7; bit_index >= 0; bit_index--) begin
            mosi = outgoing[bit_index];
            #(SPI_HALF_PERIOD);
            sclk = 1;
            incoming[bit_index] = miso;
            #(SPI_HALF_PERIOD);
            sclk = 0;
        end
    endtask

    task automatic load_and_run(input logic [31:0] program_bytes,
                                input logic [7:0] previous_result,
                                input logic [7:0] expected_result);
        integer start_count;
        logic [7:0] returned_byte;
        start_count = executed_instructions;

        cs_n = 0;
        #(SPI_HALF_PERIOD);
        for (integer address = 0; address < 4; address++) begin
            transfer_byte(program_bytes[31 - 8*address -: 8], returned_byte);
            if (address == 0 && returned_byte !== previous_result)
                $fatal(1, "MISO returned %h, expected %h", returned_byte, previous_result);
            if (address < 3) begin
                if (dut.state !== dut.LOAD || executed_instructions != start_count)
                    $fatal(1, "CPU started before all four bytes arrived");
                if (dut.cpu_inst.pc_address !== 2'd0 ||
                    dut.result_byte !== previous_result)
                    $fatal(1, "CPU state changed during LOAD");
            end
        end
        cs_n = 1;
        #(2*SPI_HALF_PERIOD);

        for (integer address = 0; address < 4; address++) begin
            if (dut.cpu_inst.imem_inst.imem_reg[address] !== program_bytes[31 - 8*address -: 8])
                $fatal(1, "Wrong instruction at IMEM address %0d", address);
        end
        if (executed_instructions != start_count + 4 || dut.state !== dut.LOAD)
            $fatal(1, "Expected exactly four execution edges and a return to LOAD");
        if (dut.result_byte !== expected_result)
            $fatal(1, "mem[0] = %h, expected %h", dut.result_byte, expected_result);
    endtask

    initial begin
        #1 rst_n = 0;
        #(4*CORE_HALF_PERIOD) rst_n = 1;
        #(SPI_HALF_PERIOD);

        // ADDI r0,3; ADDI r1,4; ADD r0,r1; ST r2,r0.
        load_and_run(32'hA3_AC_02_F0, 8'd0, 8'd7);
        // ADDI r0,1; ADD r0,r0; ADDI r1,1; ST r2,r0. Registers persist.
        load_and_run(32'hA1_00_A9_F0, 8'd7, 8'd16);

        // The next LOAD returns the second result on MISO before execution.
        cs_n = 0;
        #(SPI_HALF_PERIOD);
        transfer_byte(8'h00, received_byte);
        cs_n = 1;
        if (received_byte !== 8'd16 || executed_instructions != 8)
            $fatal(1, "Expected next-load MISO = 10 hex with CPU still paused");

        $display("PASS: SPI loads, four execution cycles per program, and MISO readback of 07 and 10 hex");
        $finish;
    end
endmodule
