module alu (
    input logic [2:0] op,
    input logic [7:0] src_1,
    input logic [7:0] src_2,

    output logic [7:0] dst_val
);

    localparam logic [2:0] OP_ADD = 3'b000,
                           OP_SUB = 3'b001,
                           OP_AND = 3'b010,
                           OP_OR  = 3'b011,
                           OP_XOR = 3'b100,
                           OP_ADDI = 3'b101,
                           OP_LD  = 3'b110,
                           OP_ST  = 3'b111;

    logic subtract;
    logic [7:0] adder_rhs;
    logic [7:0] result;

    assign subtract = (op == OP_SUB); // could maybe make this more efficient
    assign adder_rhs = src_2 ^ {8{subtract}}; // this inverts src_2 for subtraction
    assign result = src_1 + adder_rhs + {7'b0, subtract};

    always_comb begin
        case (op)
            OP_ADD, OP_SUB, OP_ADDI, OP_LD: dst_val = result;
            OP_ST:         dst_val = 8'b0; 
            OP_AND:        dst_val = src_1 & src_2;
            OP_OR:         dst_val = src_1 | src_2;
            OP_XOR:        dst_val = src_1 ^ src_2;
            default:       dst_val = 8'b0;
        endcase
    end

endmodule
