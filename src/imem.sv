// eventually, you'll need to append to this some way of writing instruction memory via spi slave; 
// for now, you can use initial begin to load instructions in at the start of execution.
module imem (
    input logic clk, rst_n, imem_we,
    input logic [1:0] counter,
    input logic [1:0] pc,

    input logic [7:0] rx_byte,
    output logic [7:0] instruction
);

    // 4-deep array of 8-bit instructions
    logic [7:0] imem_reg [0:3];

    // // This is test program initially baked into instruction memory
    // initial begin
    //     imem_reg[0] = 8'b101_00_011;  // ADDI r0, 3
    //     imem_reg[1] = 8'b101_01_100;  // ADDI r1, 4
    //     imem_reg[2] = 8'b000_00_01_0; // ADD  r0, r1
    //     imem_reg[3] = 8'b111_10_00_0; // ST   r2, r0      memory[0] should be 7 after reset
    // end

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            imem_reg[0] <= 8'b0;
            imem_reg[1] <= 8'b0;
            imem_reg[2] <= 8'b0;
            imem_reg[3] <= 8'b0;
        end else begin
            if (imem_we) begin
                imem_reg[counter] <= rx_byte;
            end
        end
    end

    assign instruction = imem_reg[pc];
endmodule
