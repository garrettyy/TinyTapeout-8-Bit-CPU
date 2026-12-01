// generate control signals based on instruction
module ctrl_unit (
    input logic [7:0] insn,
    input logic state,
    output logic reg_write,         // write back to rf (0 for branch, store, etc.)
    output logic mem_write,         // write to mem (can remove if you don't have ld/st support)
    output logic mem_to_reg,        // perform load (write to rf from memory)
    output logic [2:0] alu_op,      // ALU operation (e.g. 000 -> add, 001 -> sub, etc.)
    output logic src_or_imm            // 0: second register, 1: immediate
);

assign alu_op = insn[7:5]; // top 3 bits of instruction determine ALU operation
wire [4:0] unused_operand_fields = insn[4:0]; // Decoded in the datapath.

always_comb begin
    reg_write = 1'b0;
    mem_write = 1'b0;
    mem_to_reg = 1'b0;
    src_or_imm = 1'b0;

    case (insn[7:5])
        3'b000, 3'b001, 3'b010, 3'b011, 3'b100: begin // R TYPE
            reg_write = 1'b1;
        end
        3'b101: begin // ADDI (I type)
            reg_write = 1'b1;
            src_or_imm = 1'b1;
        end
        3'b110: begin // LD: rs1 = memory[rs1 + unsigned immediate]
            reg_write = 1'b1;
            mem_to_reg = 1'b1;
            src_or_imm = 1'b1; 
        end
        3'b111: begin // ST: memory[rs1] = rs2; 
            mem_write = 1'b1;
            src_or_imm = 1'b0;
        end
        default: begin end
    endcase
    if (state == 1'b0) begin
        reg_write = 1'b0;
        mem_write = 1'b0;
        mem_to_reg = 1'b0;
        src_or_imm = 1'b0;
    end
end

endmodule
