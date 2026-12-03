`timescale 1ns/1ps

module datapath_tb;
    logic clk = 0;
    logic rst_n = 1;
    logic [7:0] registers [0:3];
    logic [7:0] memory [0:7];
    logic [7:0] rx_byte = 0, result_byte;
    logic [1:0] counter = 0;
    logic state = 0, imem_we = 0;
    logic [7:0] instruction;
    logic [7:0] a, b;
    integer first_reg, second_reg, address;
    integer checks = 0;

    datapath dut (.*);

    task automatic check_state(input integer expected_pc);
        for (integer i = 0; i < 4; i = i + 1) begin
            if (dut.rf_inst.reg_file[i] !== registers[i])
                $fatal(1, "instruction=%h R%0d: got %h, expected %h",
                       instruction, i, dut.rf_inst.reg_file[i], registers[i]);
        end
        for (integer i = 0; i < 8; i = i + 1) begin
            if (dut.dmem_inst.dmem_reg[i] !== memory[i])
                $fatal(1, "instruction=%h memory[%0d]: got %h, expected %h",
                       instruction, i, dut.dmem_inst.dmem_reg[i], memory[i]);
        end
        if (dut.pc_address !== 2'(expected_pc))
            $fatal(1, "Unexpected PC: %0d", dut.pc_address);
        checks = checks + 1;
    endtask

    task automatic run_program(input logic [31:0] program_bytes);
        clk = 0;
        rst_n = 0;
        state = 0;
        for (integer i = 0; i < 4; i = i + 1)
            registers[i] = 0;
        for (integer i = 0; i < 8; i = i + 1)
            memory[i] = 0;
        #1;
        check_state(0);
        rst_n = 1;
        imem_we = 1;
        for (integer i = 0; i < 4; i = i + 1) begin
            counter = 2'(i);
            rx_byte = program_bytes[31 - 8*i -: 8];
            #1 clk = 1;
            #1;
            check_state(0);
            clk = 0;
        end
        imem_we = 0;
        state = 1;
        // Execute twice to check wraparound and dependencies across the loop.
        for (integer step = 0; step < 8; step = step + 1) begin
            instruction = program_bytes[31 - 8*(step % 4) -: 8];
            first_reg = int'(instruction[4:3]);
            second_reg = int'(instruction[2:1]);
            a = registers[first_reg];
            b = registers[second_reg];
            case (instruction[7:5])
                0: registers[first_reg] = a + b;
                1: registers[first_reg] = a - b;
                2: registers[first_reg] = a & b;
                3: registers[first_reg] = a | b;
                4: registers[first_reg] = a ^ b;
                5: registers[first_reg] = a + {5'b0, instruction[2:0]};
                6: begin
                    address = (int'(a) + int'(instruction[2:0])) % 8;
                    registers[first_reg] = memory[address];
                end
                7: memory[int'(a) % 8] = b;
            endcase
            #1 clk = 1;
            #1;
            check_state((step + 1) % 4);
            clk = 0;
        end
    endtask

    initial begin
        // Start with a clean reset edge.
        #1;
        // r0=1, r1=7, memory[r0]=r1, r2=memory[r2+1].
        // Distinguishes store's raw base address from base+store-data.
        run_program({8'b101_00_001, 8'b101_01_111,
                     8'b111_00_01_0, 8'b110_10_001});
        // Store can read the same register as both base and data.
        run_program({8'b101_11_110, 8'b111_11_11_1,
                     8'b110_00_010, 8'b001_00_11_0});
        // Build base 249 by subtraction and store/load at address 1 (249 mod 8).
        run_program({8'b101_01_111, 8'b001_00_01_0,
                     8'b111_00_01_0, 8'b110_00_000});
        // Store with base 255 at address 7, then load with offset +1 at address 0.
        run_program({8'b101_01_001, 8'b001_00_01_0,
                     8'b111_00_01_0, 8'b110_00_001});
        for (integer i = 0; i < 1000; i = i + 1)
            run_program($urandom);
        $display("PASS: %0d full datapath state checks", checks);
        $finish;
    end
endmodule
