module instr_mem (
    input  [7:0] pc,
    output reg [15:0] instr
);

reg [15:0] instr_mem [0:255];

integer i;

initial begin
    // Initialize all locations to 0
    for(i = 0; i < 256; i = i + 1)
        instr_mem[i] = 16'h0000;

    // Matrix Addition Program
    // instr_mem[0]  = 16'h20de;
    // instr_mem[1]  = 16'h000f;
    // instr_mem[2]  = 16'hd110;
    // instr_mem[3]  = 16'hd228;
    // instr_mem[4]  = 16'hd328;
    // instr_mem[5]  = 16'h0410;
    // instr_mem[6]  = 16'h6440;
    // instr_mem[7]  = 16'h0520;
    // instr_mem[8]  = 16'h6550;
    // instr_mem[9]  = 16'h0645;
    // instr_mem[10] = 16'h0730;
    // instr_mem[11] = 16'h7076;
    // instr_mem[12] = 16'h8000;

    // Matrix Multiplication Program
    instr_mem[0]  = 16'h20de; // MUL  R0, %BlockIdx, %BlockDim
    instr_mem[1]  = 16'h000f; // ADD  R0, R0, %ThreadIdx
    instr_mem[2]  = 16'hd111; // ADDI R1, R1, 1
    instr_mem[3]  = 16'hd222; // ADDI R2, R2, 2
    instr_mem[4]  = 16'hd330; // ADDI R3, R3, 0
    instr_mem[5]  = 16'hd444; // ADDI R4, R4, 4
    instr_mem[6]  = 16'hd558; // ADDI R5, R5, 8
    instr_mem[7]  = 16'he602; // DIV  R6, R0, R2
    instr_mem[8]  = 16'h2762; // MUL  R7, R6, R2
    instr_mem[9]  = 16'h1707; // SUB  R7, R0, R7
    instr_mem[10] = 16'hd880; // ADDI R8, R8, 0
    instr_mem[11] = 16'hd990; // ADDI R9, R9, 0
    instr_mem[12] = 16'h2a62; // MUL  R10, R6, R2
    instr_mem[13] = 16'h0aa9; // ADD  R10, R10, R9
    instr_mem[14] = 16'h0aa3; // ADD  R10, R10, R3
    instr_mem[15] = 16'h6aa0; // LW   R10, R10, 0
    instr_mem[16] = 16'h2b92; // MUL  R11, R9, R2
    instr_mem[17] = 16'h0bb7; // ADD  R11, R11, R7
    instr_mem[18] = 16'h0bb4; // ADD  R11, R11, R4
    instr_mem[19] = 16'h6bb0; // LW   R11, R11, 0
    instr_mem[20] = 16'h2cab; // MUL  R12, R10, R11
    instr_mem[21] = 16'h088c; // ADD  R8, R8, R12
    instr_mem[22] = 16'h0991; // ADD  R9, R9, R1
    instr_mem[23] = 16'ha92c; // BLT  R9, R2, 12
    instr_mem[24] = 16'h0950; // ADD  R9, R5, R0
    instr_mem[25] = 16'h7098; // SW   0, R9, R8
    instr_mem[26] = 16'h8000; // HALT

end

always @(*) begin
    instr = instr_mem[pc];
end

endmodule
