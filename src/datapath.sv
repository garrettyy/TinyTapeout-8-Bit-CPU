

module datapath (
    input logic clk,
    input logic rst_n,
    input logic [7:0] rx_byte,
    input logic [1:0] counter,
    input logic imem_we,
    input logic state,

    output logic [7:0] result_byte
);

    logic [1:0] pc_address;
    logic [7:0] instruction;
    logic [7:0] alu_result;
    logic [7:0] memory_read_data;
    logic [7:0] rs1_data;
    logic [7:0] rs2_data;
    logic [7:0] immediate;
    logic [7:0] alu_operand_2;
    logic [7:0] register_write_data;
    logic [2:0] alu_op;
    logic reg_write;
    logic mem_write;
    logic mem_to_reg;
    logic src_or_imm;

    assign immediate = {5'b0, instruction[2:0]};
    assign alu_operand_2 = src_or_imm ? immediate : rs2_data; // mux for ALU second operand
    assign register_write_data = mem_to_reg ? memory_read_data : alu_result; // mux for register file write-back data

    // PC Update logic
    pc pc_inst (
        .clk(clk),
        .rst_n(rst_n),
        .state(state),
        .pc_out(pc_address)
    );

    // Instruction fetch
    imem imem_inst (
        .pc(pc_address),
        .instruction(instruction),
        .clk(clk),
        .rst_n(rst_n),
        .rx_byte(rx_byte),
        .imem_we(imem_we),
        .counter(counter)
    );

    // Register file
    rf rf_inst (
        .clk(clk),
        .rst_n(rst_n),
        .rs1(instruction[4:3]),
        .rs2(instruction[2:1]),
        .rs1_val(rs1_data),
        .rs2_val(rs2_data),
        .dst_reg(instruction[4:3]),
        .wr_data(register_write_data),
        .wr_enable(reg_write)
    );
    ctrl_unit ctrl_unit_inst (
        .insn(instruction),
        .state(state),
        .reg_write(reg_write),
        .mem_write(mem_write),
        .mem_to_reg(mem_to_reg),
        .alu_op(alu_op),
        .src_or_imm(src_or_imm)
    );

    // ALU
    alu alu_inst (
        .op(alu_op),
        .src_1(rs1_data),
        .src_2(alu_operand_2),
        .dst_val(alu_result)
    );
    
    // Data memory
    dmem dmem_inst (
        .clk(clk),
        .rst_n(rst_n),
        .st_data(rs2_data),
        .st_address(rs1_data[3:0]), // ST: memory[rs1 mod 16] = rs2
        .mem_write(mem_write),
        .ld_addr(alu_result[3:0]), // LD: rs1 = memory[(rs1 + immediate) mod 16]
        .ld_data(memory_read_data),
        .dmem_out(result_byte)
    );

endmodule
