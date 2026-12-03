`timescale 1ns/1ps

module spi_slave_tb;
    localparam integer SPI_HALF_PERIOD = 160;

    logic clk = 0, rst_n = 1, sclk = 0, cs_n = 1, mosi = 0;
    logic [7:0] tx_byte = 8'h96;
    wire miso, miso_enable, rx_valid;
    wire [7:0] rx_byte;
    logic [7:0] captured [0:2];
    integer count = 0;

    spi_slave dut (.*);
    always #10 clk = ~clk;

    always @(posedge clk) begin
        if (rx_valid) begin
            if (count >= 3)
                $fatal(1, "Unexpected extra RX byte: %h", rx_byte);
            captured[count] = rx_byte;
            count = count + 1;
        end
    end

    task automatic send_byte(input logic [7:0] data, input logic [7:0] expected_tx);
        logic [7:0] received;
        for (integer i = 7; i >= 0; i--) begin
            mosi = data[i];
            #(SPI_HALF_PERIOD);
            received[i] = miso;
            sclk = 1;
            #(SPI_HALF_PERIOD) sclk = 0;
        end
        if (received !== expected_tx)
            $fatal(1, "TX mismatch: got %h expected %h", received, expected_tx);
    endtask

    initial begin
        #1 rst_n = 0;
        #100 rst_n = 1;
        #(SPI_HALF_PERIOD);
        cs_n = 0;
        #(SPI_HALF_PERIOD);
        if (miso_enable !== 1'b1)
            $fatal(1, "MISO did not enable after chip select");
        send_byte(8'hA5, 8'h96);
        send_byte(8'h3C, 8'h96);
        cs_n = 1;
        #(SPI_HALF_PERIOD);
        if (count != 2 || captured[0] !== 8'hA5 || captured[1] !== 8'h3C)
            $fatal(1, "Back-to-back RX bytes did not match");
        if (miso_enable !== 1'b0)
            $fatal(1, "MISO did not disable after deselect");

        // Abort a three-bit transfer and confirm the next byte starts fresh.
        cs_n = 0;
        mosi = 1;
        #(SPI_HALF_PERIOD);
        repeat (3) begin
            #(SPI_HALF_PERIOD) sclk = 1;
            #(SPI_HALF_PERIOD) sclk = 0;
        end
        cs_n = 1;
        #(SPI_HALF_PERIOD);
        if (count != 2)
            $fatal(1, "Partial transfer generated an RX byte");

        tx_byte = 8'h69;
        cs_n = 0;
        #(SPI_HALF_PERIOD);
        send_byte(8'hC3, 8'h69);
        cs_n = 1;
        #(SPI_HALF_PERIOD);
        if (count != 3 || captured[2] !== 8'hC3)
            $fatal(1, "RX restart after partial transfer failed");
        $display("PASS: SPI slave full-duplex transfer, byte boundaries, and abort/restart");
        $finish;
    end
endmodule
