module riscv(input  logic        clk, reset,
             output logic        MemWrite,
             output logic [31:0] Adr, WriteData,
             input  logic [31:0] ReadData);

    logic [6:0]  op;
    logic [2:0]  funct3;
    logic        funct7b5;
    logic        Zero;

    logic        PCWrite;
    logic        AdrSrc;
    logic        IRWrite;
    logic        RegWrite;

    logic [1:0]  ResultSrc;
    logic [1:0]  ALUSrcA;
    logic [1:0]  ALUSrcB;
    logic [1:0]  ImmSrc;
    logic [2:0]  ALUControl;

    controller c(
        .clk(clk),
        .reset(reset),
        .op(op),
        .funct3(funct3),
        .funct7b5(funct7b5),
        .Zero(Zero),
        .PCWrite(PCWrite),
        .AdrSrc(AdrSrc),
        .MemWrite(MemWrite),
        .IRWrite(IRWrite),
        .ResultSrc(ResultSrc),
        .ALUControl(ALUControl),
        .ALUSrcA(ALUSrcA),
        .ALUSrcB(ALUSrcB),
        .ImmSrc(ImmSrc),
        .RegWrite(RegWrite)
    );

    datapath dp(
        .clk(clk),
        .reset(reset),
        .PCWrite(PCWrite),
        .AdrSrc(AdrSrc),
        .IRWrite(IRWrite),
        .RegWrite(RegWrite),
        .ResultSrc(ResultSrc),
        .ALUControl(ALUControl),
        .ALUSrcA(ALUSrcA),
        .ALUSrcB(ALUSrcB),
        .ImmSrc(ImmSrc),
        .ReadData(ReadData),
        .Zero(Zero),
        .op(op),
        .funct3(funct3),
        .funct7b5(funct7b5),
        .Adr(Adr),
        .WriteData(WriteData)
    );

endmodule