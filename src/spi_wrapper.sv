module spi_wrapper (
    input logic clk,
    input logic rst_n,

    // need to be synchronized
    input logic sclk,
    input logic cs_n,
    input logic mosi,

    // data from slave to master
    output logic miso
);

logic [7:0] rx_byte;
logic rx_valid;
// The TinyTapeout top uses a dedicated MISO output with no output enable.
logic unused_miso_enable;


localparam LOAD = 1'b0;
localparam EXECUTE = 1'b1;

logic state, next_state;
logic [1:0] counter;
logic imem_we;
logic [7:0] result_byte;

assign imem_we = (state == LOAD && rx_valid);

always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        state <= LOAD;
        counter <= 0;
    end else begin
        state <= next_state;
        if (imem_we) begin
            counter <= counter + 1;

            if (counter == 2'b11) begin
                counter <= 0;
            end
        end else if (state == EXECUTE) begin
            counter <= counter +1;

            if (counter == 2'b11) begin
                counter <= 0;
            end
        end
    end
end

always_comb begin
    next_state = state; // default to hold state
    case (state)
        LOAD: begin
            if (counter == 2'b11 && imem_we) begin
                next_state = EXECUTE;
            end
        end
        EXECUTE: begin
            if (counter == 2'b11) begin
                next_state = LOAD;
            end
        end
    endcase
end

spi_slave spi_slave_inst (
    .clk(clk),
    .rst_n(rst_n),

    .sclk(sclk),
    .cs_n(cs_n),
    .mosi(mosi),

    .tx_byte(result_byte), 
    .miso(miso),
    .miso_enable(unused_miso_enable),

    .rx_byte(rx_byte),
    .rx_valid(rx_valid)
);

datapath cpu_inst (
    .clk(clk),
    .rst_n(rst_n),
    .rx_byte(rx_byte),
    .counter(counter),
    .imem_we(imem_we),
    .result_byte(result_byte),
    .state(state)
);


endmodule
