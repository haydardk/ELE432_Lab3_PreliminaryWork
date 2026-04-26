module controller(input  logic       clk, reset,
                  input  logic [6:0] op,
                  input  logic [2:0] funct3,
                  input  logic       funct7b5,
                  input  logic       Zero,

                  output logic       PCWrite,
                  output logic       AdrSrc,
                  output logic       MemWrite,
                  output logic       IRWrite,
                  output logic [1:0] ResultSrc,
                  output logic [2:0] ALUControl,
                  output logic [1:0] ALUSrcA,
                  output logic [1:0] ALUSrcB,
                  output logic [1:0] ImmSrc,
                  output logic       RegWrite);

    typedef enum logic [3:0] {
        S0_FETCH,
        S1_DECODE,
        S2_MEMADR,
        S3_MEMREAD,
        S4_MEMWB,
        S5_MEMWRITE,
        S6_EXECUTER,
        S7_ALUWB,
        S8_EXECUTEI,
        S9_JAL,
        S10_BEQ
    } statetype;

    statetype state, nextstate;

    logic Branch;
    logic [1:0] ALUOp;

    // State register
    always_ff @(posedge clk, posedge reset) begin
        if (reset)
            state <= S0_FETCH;
        else
            state <= nextstate;
    end

    // Next-state logic
    always_comb begin
        case (state)
            S0_FETCH: nextstate = S1_DECODE;

            S1_DECODE: begin
                case (op)
                    7'b0000011: nextstate = S2_MEMADR;    // lw
                    7'b0100011: nextstate = S2_MEMADR;    // sw
                    7'b0110011: nextstate = S6_EXECUTER;  // R-type
                    7'b0010011: nextstate = S8_EXECUTEI;  // I-type ALU
                    7'b1101111: nextstate = S9_JAL;       // jal
                    7'b1100011: nextstate = S10_BEQ;      // beq
                    default:    nextstate = S0_FETCH;
                endcase
            end

            S2_MEMADR: begin
                if (op == 7'b0000011)
                    nextstate = S3_MEMREAD;   // lw
                else
                    nextstate = S5_MEMWRITE;  // sw
            end

            S3_MEMREAD:  nextstate = S4_MEMWB;
            S4_MEMWB:    nextstate = S0_FETCH;
            S5_MEMWRITE: nextstate = S0_FETCH;
            S6_EXECUTER: nextstate = S7_ALUWB;
            S7_ALUWB:    nextstate = S0_FETCH;
            S8_EXECUTEI: nextstate = S7_ALUWB;
            S9_JAL:      nextstate = S7_ALUWB;
            S10_BEQ:     nextstate = S0_FETCH;

            default:     nextstate = S0_FETCH;
        endcase
    end

    // Control output logic
    always_comb begin
        // Default values
        PCWrite   = 1'b0;
        AdrSrc    = 1'b0;
        MemWrite  = 1'b0;
        IRWrite   = 1'b0;
        ResultSrc = 2'b00;
        ALUSrcA   = 2'b00;
        ALUSrcB   = 2'b00;
        ALUOp     = 2'b00;
        RegWrite  = 1'b0;
        Branch    = 1'b0;

        // Immediate source decoding
        case (op)
            7'b0100011: ImmSrc = 2'b01; // S-type: sw
            7'b1100011: ImmSrc = 2'b10; // B-type: beq
            7'b1101111: ImmSrc = 2'b11; // J-type: jal
            default:    ImmSrc = 2'b00; // I-type: lw, addi
        endcase

        case (state)
            S0_FETCH: begin
                AdrSrc    = 1'b0;    // Adr = PC
                IRWrite   = 1'b1;    // Instr = ReadData
                ALUSrcA   = 2'b00;   // SrcA = PC
                ALUSrcB   = 2'b10;   // SrcB = 4
                ALUOp     = 2'b00;   // Add
                ResultSrc = 2'b10;   // Result = ALUResult
                PCWrite   = 1'b1;    // PC = PC + 4
            end

            S1_DECODE: begin
                ALUSrcA = 2'b01;     // SrcA = OldPC
                ALUSrcB = 2'b01;     // SrcB = ImmExt
                ALUOp   = 2'b00;     // Add
            end

            S2_MEMADR: begin
                ALUSrcA = 2'b10;     // SrcA = RD1
                ALUSrcB = 2'b01;     // SrcB = ImmExt
                ALUOp   = 2'b00;     // Address = base + offset
            end

            S3_MEMREAD: begin
                AdrSrc = 1'b1;       // Adr = Result / ALUOut path
            end

            S4_MEMWB: begin
                ResultSrc = 2'b01;   // Result = Data
                RegWrite  = 1'b1;    // write load data to register
            end

            S5_MEMWRITE: begin
                AdrSrc   = 1'b1;     // Adr = calculated address
                MemWrite = 1'b1;     // memory write enable
            end

            S6_EXECUTER: begin
                ALUSrcA = 2'b10;     // SrcA = RD1
                ALUSrcB = 2'b00;     // SrcB = RD2
                ALUOp   = 2'b10;     // R-type ALU operation
            end

            S7_ALUWB: begin
                ResultSrc = 2'b00;   // Result = ALUOut
                RegWrite  = 1'b1;    // write ALU result to register
            end

            S8_EXECUTEI: begin
                ALUSrcA = 2'b10;     // SrcA = RD1
                ALUSrcB = 2'b01;     // SrcB = ImmExt
                ALUOp   = 2'b10;     // I-type ALU operation
            end

            S9_JAL: begin
                ALUSrcA   = 2'b01;   // SrcA = OldPC
                ALUSrcB   = 2'b10;   // SrcB = 4
                ALUOp     = 2'b00;   // calculate return address
                ResultSrc = 2'b00;   // Result = ALUOut
                PCWrite   = 1'b1;    // PC = jump target
            end

            S10_BEQ: begin
                ALUSrcA = 2'b10;     // SrcA = RD1
                ALUSrcB = 2'b00;     // SrcB = RD2
                ALUOp   = 2'b01;     // subtract
                Branch  = 1'b1;      // conditional PC update
            end
        endcase

        // Conditional branch PC write
        if (Branch && Zero)
            PCWrite = 1'b1;
    end

    // ALU decoder
    always_comb begin
        case (ALUOp)
            2'b00: ALUControl = 3'b000; // add
            2'b01: ALUControl = 3'b001; // subtract

            default: begin
                case (funct3)
                    3'b000: begin
                        if (funct7b5 && op[5])
                            ALUControl = 3'b001; // sub
                        else
                            ALUControl = 3'b000; // add, addi
                    end

                    3'b010: ALUControl = 3'b101; // slt, slti
                    3'b100: ALUControl = 3'b100; // xor, xori
                    3'b110: ALUControl = 3'b011; // or, ori
                    3'b111: ALUControl = 3'b010; // and, andi

                    default: ALUControl = 3'bxxx;
                endcase
            end
        endcase
    end

endmodule