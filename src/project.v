`default_nettype none

module tt_um_garrettyy_capstone (
    input  wire [7:0] ui_in,
    output wire [7:0] uo_out,
    input  wire [7:0] uio_in,
    output wire [7:0] uio_out,
    output wire [7:0] uio_oe,
    input  wire       ena,
    input  wire       clk,
    input  wire       rst_n
);
    wire miso;
    spi_wrapper cpu (
        .clk(clk), .rst_n(rst_n),
        .sclk(ui_in[0]), .cs_n(ui_in[1]), .mosi(ui_in[2]),
        .miso(miso)
    );

    assign uo_out = {7'b0, miso};
    assign uio_out = 8'b0;
    assign uio_oe = 8'b0;
    wire _unused = &{ena, ui_in[7:3], uio_in, 1'b0};
endmodule

`default_nettype wire
