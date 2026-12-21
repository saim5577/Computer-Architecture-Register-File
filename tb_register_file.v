`timescale 1ns / 1ps

// ============================================================================
// Module: Self-Checking Testbench for 32x32-bit Register File
// ============================================================================
module tb_register_file;

    reg         clk;
    reg         rst;
    reg         RegWrite;
    reg  [4:0]  ReadReg1;
    reg  [4:0]  ReadReg2;
    reg  [4:0]  WriteReg;
    reg  [31:0] WriteData;
    wire [31:0] ReadData1;
    wire [31:0] ReadData2;

    integer error_count;

    // Instantiate Unit Under Test (UUT)
    register_file uut (
        .clk(clk),
        .rst(rst),
        .RegWrite(RegWrite),
        .ReadReg1(ReadReg1),
        .ReadReg2(ReadReg2),
        .WriteReg(WriteReg),
        .WriteData(WriteData),
        .ReadData1(ReadData1),
        .ReadData2(ReadData2)
    );

    // 100 MHz simulated clock (10 ns period)
    initial clk = 1'b0;
    always #5 clk = ~clk;

    // Task to perform a synchronous write
    task write_reg(input [4:0] addr, input [31:0] data);
        begin
            @(negedge clk);
            RegWrite  = 1'b1;
            WriteReg  = addr;
            WriteData = data;
            @(posedge clk);
            #1;
            RegWrite  = 1'b0;
            WriteReg  = 5'd0;
            WriteData = 32'h0;
        end
    endtask

    // Task to check both read ports
    task check_reads(
        input [4:0]  r1_addr,
        input [31:0] exp_r1,
        input [4:0]  r2_addr,
        input [31:0] exp_r2
    );
        begin
            ReadReg1 = r1_addr;
            ReadReg2 = r2_addr;
            #1;
            if (ReadData1 !== exp_r1) begin
                $display("[FAIL] t=%0t | ReadReg1=%0d got %h, expected %h",
                         $time, r1_addr, ReadData1, exp_r1);
                error_count = error_count + 1;
            end
            if (ReadData2 !== exp_r2) begin
                $display("[FAIL] t=%0t | ReadReg2=%0d got %h, expected %h",
                         $time, r2_addr, ReadData2, exp_r2);
                error_count = error_count + 1;
            end
        end
    endtask

    initial begin
        error_count = 0;
        rst         = 1'b0;
        RegWrite    = 1'b0;
        ReadReg1    = 5'd0;
        ReadReg2    = 5'd0;
        WriteReg    = 5'd0;
        WriteData   = 32'h0;

        // Waveform dump for GTKWave / EPWave
        $dumpfile("register_file.vcd");
        $dumpvars(0, tb_register_file);

        $display("=== Starting Register File Verification ===");

        // 1. Reset test
        rst = 1'b1;
        #12;
        rst = 1'b0;
        check_reads(5'd0, 32'h00000000, 5'd1, 32'h00000000);
        check_reads(5'd15, 32'h00000000, 5'd31, 32'h00000000);

        // 2. Write to R5 and R10
        write_reg(5'd5,  32'hDEADBEEF);
        write_reg(5'd10, 32'h12345678);
        check_reads(5'd5, 32'hDEADBEEF, 5'd10, 32'h12345678);

        // 3. Hardwired zero test: attempt to write to R0
        write_reg(5'd0, 32'hFFFFFFFF);
        check_reads(5'd0, 32'h00000000, 5'd5, 32'hDEADBEEF);

        // 4. Write-disable test: RegWrite = 0 must not overwrite R5
        @(negedge clk);
        RegWrite  = 1'b0;
        WriteReg  = 5'd5;
        WriteData = 32'hCAFEBABE;
        @(posedge clk);
        #1;
        check_reads(5'd5, 32'hDEADBEEF, 5'd10, 32'h12345678);

        // 5. Write to R31 and test simultaneous dual reads
        write_reg(5'd31, 32'hA5A55A5A);
        check_reads(5'd31, 32'hA5A55A5A, 5'd0, 32'h00000000);

        // 6. Final reset clears stored values
        rst = 1'b1;
        #12;
        rst = 1'b0;
        check_reads(5'd5, 32'h00000000, 5'd10, 32'h00000000);
        check_reads(5'd31, 32'h00000000, 5'd0, 32'h00000000);

        // Summary
        if (error_count == 0) begin
            $display("=== PASS: All Register File tests succeeded ===");
        end else begin
            $display("=== FAIL: %0d error(s) detected ===", error_count);
        end

        $finish;
    end

endmodule
