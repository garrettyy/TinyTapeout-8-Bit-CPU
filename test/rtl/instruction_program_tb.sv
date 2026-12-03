`timescale 1ns/1ps

// Load and run two programs through the datapath after each reset.
module instruction_program_tb;
    logic clk = 0;
    logic rst_n = 1;
    logic state = 0, imem_we = 0;
    logic [1:0] counter = 0;
    logic [7:0] demo_rx = 0, round_trip_rx = 0;
    wire [7:0] demo_result, round_trip_result;
    localparam logic [31:0] DEMO_PROGRAM = 32'hA3_AC_02_F0;
    localparam logic [31:0] ROUND_TRIP_PROGRAM = 32'hAF_E2_D0_1C;

    datapath demo (.clk(clk), .rst_n(rst_n), .state(state), .imem_we(imem_we),
                   .counter(counter), .rx_byte(demo_rx), .result_byte(demo_result));
    datapath round_trip (.clk(clk), .rst_n(rst_n), .state(state), .imem_we(imem_we),
                         .counter(counter), .rx_byte(round_trip_rx), .result_byte(round_trip_result));

    task automatic step(input logic [1:0] pc, input logic [7:0] demo_byte,
                        input logic [7:0] round_trip_byte);
        if (demo.pc_address !== pc || round_trip.pc_address !== pc ||
            demo.instruction !== demo_byte || round_trip.instruction !== round_trip_byte)
            $fatal(1, "Bad fetch at PC %0d: demo=%h round_trip=%h",
                   pc, demo.instruction, round_trip.instruction);
        #5 clk = 1;
        #5 clk = 0;
    endtask

    task automatic reset_and_run;
        #1 rst_n = 0;
        #1 rst_n = 1;
        state = 0;
        imem_we = 1;
        for (integer i = 0; i < 4; i++) begin
            counter = 2'(i);
            demo_rx = DEMO_PROGRAM[31 - 8*i -: 8];
            round_trip_rx = ROUND_TRIP_PROGRAM[31 - 8*i -: 8];
            #5 clk = 1;
            #5 clk = 0;
        end
        imem_we = 0;
        state = 1;
        #1;

        step(2'd0, 8'hA3, 8'hAF);
        if (demo.rf_inst.reg_file[0] !== 8'd3 || round_trip.rf_inst.reg_file[1] !== 8'd7)
            $fatal(1, "ADDI writeback failed");

        step(2'd1, 8'hAC, 8'hE2);
        if (demo.rf_inst.reg_file[1] !== 8'd4 || round_trip.dmem_inst.dmem_reg[0] !== 8'd7)
            $fatal(1, "ADDI or store failed");

        step(2'd2, 8'h02, 8'hD0);
        if (demo.rf_inst.reg_file[0] !== 8'd7 || round_trip.rf_inst.reg_file[2] !== 8'd7)
            $fatal(1, "ADD or load writeback failed");

        step(2'd3, 8'hF0, 8'h1C);
        if (demo_result !== 8'd7 || round_trip_result !== 8'd7 ||
            round_trip.rf_inst.reg_file[3] !== 8'd7)
            $fatal(1, "Stored calculator result or dependent ADD failed");
    endtask

    initial begin
        reset_and_run();
        reset_and_run();
        $display("PASS: demo and store/load programs fetched and executed after both resets");
        $finish;
    end
endmodule
