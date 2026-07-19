module reconvergence_pc_mem (
    input  [7:0] pc,
    output reg [7:0] reconvergence_pc
);

reg [7:0] mem [0:255];

integer i;

initial begin
    // Initialize all locations to 0
    for(i = 0; i < 256; i = i + 1)
        mem[i] = 8'h00;

    // Example
    mem[0] = 8'h61;
    mem[1] = 8'h70;
end

always @(*) begin
    reconvergence_pc = mem[pc];
end

endmodule
