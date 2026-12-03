`timescale 1ns/1ps

module ctrl_unit_tb;
    logic [7:0] insn;
    logic state;
    logic reg_write, mem_write, mem_to_reg, src_or_imm;
    logic [2:0] alu_op;
    logic [3:0] expected;

    ctrl_unit dut (.*);

    initial begin
        // All 256 instructions: operand fields must not affect control decode.
        for (integer i = 0; i < 256; i = i + 1) begin
            insn = 8'(i);
            state = 1'b1;
            case (i / 32)
                0, 1, 2, 3, 4: expected = 4'b1000;
                5: expected = 4'b1001;
                6: expected = 4'b1011;
                7: expected = 4'b0100;
            endcase
            #1;
            if (alu_op !== insn[7:5] ||
                {reg_write, mem_write, mem_to_reg, src_or_imm} !== expected)
                $fatal(1, "instruction=%h: ALU op=%b, controls=%b expected=%b",
                       insn, alu_op,
                       {reg_write, mem_write, mem_to_reg, src_or_imm}, expected);
            state = 1'b0;
            #1;
            if ({reg_write, mem_write, mem_to_reg, src_or_imm} !== 4'b0000)
                $fatal(1, "Instruction %h left control signals active during LOAD", insn);
        end
        $display("PASS: all 256 control-unit instructions in LOAD and EXECUTE");
        $finish;
    end
endmodule
