`timescale 1ns/1ps
`default_nettype none
module tb;
    reg clk = 0;
    reg rst_n = 1;
    reg sclk = 0;
    reg cs_n = 1;
    reg mosi = 0;
    reg passed = 0;
    wire [7:0] uo_out, uio_oe, uio_out;
    reg [7:0] incoming;

`ifdef GL_TEST
    wire VPWR = 1'b1;
    wire VGND = 1'b0;
`endif

    tt_um_garrettyy_capstone user_project (
`ifdef GL_TEST
        .VPWR(VPWR), .VGND(VGND),
`endif
        .ena(1'b1), .clk(clk), .rst_n(rst_n),
        .ui_in({5'b0, mosi, cs_n, sclk}), .uo_out(uo_out),
        .uio_in(8'b0), .uio_out(uio_out), .uio_oe(uio_oe)
    );

    always #10 clk = ~clk;

    task transfer_byte;
        input [7:0] data;
        integer i;
        begin
            for (i = 7; i >= 0; i = i - 1) begin
                mosi = data[i];
                #160;
                incoming[i] = uo_out[0];
                sclk = 1;
                #160;
                sclk = 0;
            end
        end
    endtask

    task load_program;
        input [31:0] instructions;
        input [7:0] expected_readback;
        integer i;
        begin
            cs_n = 0;
            #160;
            for (i = 3; i >= 0; i = i - 1) begin
                transfer_byte(instructions[8*i +: 8]);
                if (i == 3 && incoming !== expected_readback)
                    $fatal(1, "MISO = %h, expected %h", incoming, expected_readback);
            end
            cs_n = 1;
            #320;
        end
    endtask

    initial begin
`ifndef STANDALONE
        $dumpfile("tb.fst");
        $dumpvars(0, tb);
`endif
        #1 rst_n = 0;
        #100 rst_n = 1;
        #160;
        load_program(32'hA3_AC_02_F0, 8'h00);
        load_program(32'hA1_00_A9_F0, 8'h07);
        load_program(32'hA0_A0_A0_A0, 8'h10);
        if ({uo_out[7:1], uio_out, uio_oe} !== 23'b0)
            $fatal(1, "Unused pins have incorrect values or enables");
        passed = 1;
        $display("PASS: TinyTapeout pin-level SPI load and readback");
`ifdef STANDALONE
        $finish;
`endif
    end
endmodule
`default_nettype wire
