`timescale 1ns / 1ps

// ============================================================================
// Module: 32x32-bit Register File (2 Read Ports, 1 Write Port)
// ============================================================================
module register_file (
    input  wire        clk,          // Clock (positive-edge triggered)
    input  wire        rst,          // Active-high asynchronous reset
    input  wire        RegWrite,     // Write enable control signal
    input  wire [4:0]  ReadReg1,     // 5-bit address for Read Port 1 (rs1)
    input  wire [4:0]  ReadReg2,     // 5-bit address for Read Port 2 (rs2)
    input  wire [4:0]  WriteReg,     // 5-bit address for Write Port  (rd)
    input  wire [31:0] WriteData,    // 32-bit input data to write
    output wire [31:0] ReadData1,    // 32-bit output data from ReadReg1
    output wire [31:0] ReadData2     // 32-bit output data from ReadReg2
);

    // 32 registers, each 32 bits wide
    reg [31:0] registers [0:31];
    integer i;

    // Synchronous write with active-high reset; R0 is protected from writes
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            for (i = 0; i < 32; i = i + 1) begin
                registers[i] <= 32'h00000000;
            end
        end else if (RegWrite && (WriteReg != 5'b00000)) begin
            registers[WriteReg] <= WriteData;
        end
    end

    // Asynchronous (combinational) dual-port reads; R0 always reads as 0
    assign ReadData1 = (ReadReg1 == 5'b00000) ? 32'h00000000 : registers[ReadReg1];
    assign ReadData2 = (ReadReg2 == 5'b00000) ? 32'h00000000 : registers[ReadReg2];

endmodule
