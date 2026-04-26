module datapath(input  logic        clk, reset,
                input  logic        PCWrite,
                input  logic        AdrSrc,
                input  logic        IRWrite,
                input  logic        RegWrite,
                input  logic [1:0]  ResultSrc,
                input  logic [2:0]  ALUControl,
                input  logic [1:0]  ALUSrcA,
                input  logic [1:0]  ALUSrcB,
                input  logic [1:0]  ImmSrc,
                input  logic [31:0] ReadData,

                output logic        Zero,
                output logic [6:0]  op,
                output logic [2:0]  funct3,
                output logic        funct7b5,
                output logic [31:0] Adr,
                output logic [31:0] WriteData);

    logic [31:0] PC, OldPC;
    logic [31:0] Instr;
    logic [31:0] Data;
    logic [31:0] RD1, RD2;
    logic [31:0] ImmExt;
    logic [31:0] SrcA, SrcB;
    logic [31:0] ALUResult;
    logic [31:0] ALUOut;
    logic [31:0] Result;

    // PC register
    flopenr #(32) pcreg(
        .clk(clk),
        .reset(reset),
        .en(PCWrite),
        .d(Result),
        .q(PC)
    );

    // OldPC register
    flopenr #(32) oldpcreg(
        .clk(clk),
        .reset(reset),
        .en(IRWrite),
        .d(PC),
        .q(OldPC)
    );

    // Instruction register
    flopenr #(32) instrreg(
        .clk(clk),
        .reset(reset),
        .en(IRWrite),
        .d(ReadData),
        .q(Instr)
    );

    // Data register
    flopr #(32) datareg(
        .clk(clk),
        .reset(reset),
        .d(ReadData),
        .q(Data)
    );

    // Output instruction fields
    assign op       = Instr[6:0];
    assign funct3   = Instr[14:12];
    assign funct7b5 = Instr[30];

    // Memory address mux
    mux2 #(32) adrmux(
        .d0(PC),
        .d1(Result),
        .s(AdrSrc),
        .y(Adr)
    );

    // Register file
    regfile rf(
        .clk(clk),
        .we3(RegWrite),
        .a1(Instr[19:15]),
        .a2(Instr[24:20]),
        .a3(Instr[11:7]),
        .wd3(Result),
        .rd1(RD1),
        .rd2(RD2)
    );

    assign WriteData = RD2;

    // Immediate extender
    extend ext(
        .instr(Instr[31:7]),
        .immsrc(ImmSrc),
        .immext(ImmExt)
    );

    // ALU source A mux
    mux3 #(32) srcamux(
        .d0(PC),
        .d1(OldPC),
        .d2(RD1),
        .s(ALUSrcA),
        .y(SrcA)
    );

    // ALU source B mux
    mux3 #(32) srcbmux(
        .d0(RD2),
        .d1(ImmExt),
        .d2(32'd4),
        .s(ALUSrcB),
        .y(SrcB)
    );

    // ALU
    alu alu(
        .a(SrcA),
        .b(SrcB),
        .alucontrol(ALUControl),
        .result(ALUResult),
        .zero(Zero)
    );

    // ALUOut register
    flopr #(32) aluoutreg(
        .clk(clk),
        .reset(reset),
        .d(ALUResult),
        .q(ALUOut)
    );

    // Result mux
    mux3 #(32) resultmux(
        .d0(ALUOut),
        .d1(Data),
        .d2(ALUResult),
        .s(ResultSrc),
        .y(Result)
    );

endmodule