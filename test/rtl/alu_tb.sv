`timescale 1ns/1ps

module alu_tb;
    logic [2:0] op;
    logic [7:0] src_1, src_2, dst_val;
    logic [7:0] expected;
    integer checks;

    alu dut (.*);

    initial begin
        checks = 0;
        // Cover every operand pair for every opcode.
        for (integer operation = 0; operation < 8; operation = operation + 1) begin
            for (integer a = 0; a < 256; a = a + 1) begin
                for (integer b = 0; b < 256; b = b + 1) begin
                    op = 3'(operation);
                    src_1 = 8'(a);
                    src_2 = 8'(b);
                    case (operation)
                        0: expected = 8'(a + b);
                        1: expected = 8'(a - b);
                        2: expected = 8'(a & b);
                        3: expected = 8'(a | b);
                        4: expected = 8'(a ^ b);
                        5, 6: expected = 8'(a + b); // ADDI or load address
                        7: expected = 8'b0; // store bypasses the ALU
                        default: expected = 8'b0;
                    endcase
                    #1;
                    if (dst_val !== expected)
                        $fatal(1, "op=%b A=%h B=%h: got %h, expected %h",
                               op, src_1, src_2, dst_val, expected);
                    checks = checks + 1;
                end
            end
        end
        $display("PASS: %0d ALU checks", checks);
        $finish;
    end
endmodule
