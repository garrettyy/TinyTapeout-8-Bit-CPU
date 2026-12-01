// increment pc every clock cycle, changing which instruction is executed; if you support branch, take that pc instead on branch_taken
module pc #(
    parameter IMEM_SIZE = 4
)(
    input logic clk,
    input logic rst_n,

    input logic state,
    // input logic branch_taken,
    // input logic [$clog2(IMEM_SIZE)-1:0] branch_pc,

    output logic [$clog2(IMEM_SIZE)-1:0] pc_out
);

always_ff @(posedge clk, negedge rst_n) begin
    if (!rst_n) begin
        pc_out <= 0;
    end else begin
        if (state == 1'b0) begin
            pc_out <= 0;  
        end else begin
            pc_out <= pc_out + 1;
        end
    end
end

endmodule
