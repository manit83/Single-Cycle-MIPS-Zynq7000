//===============================================================================
//
//			Name & Student ID
//
//			Implemented Instructions are:
//			R format:  add(u), sub(u), and, or, xor, nor, slt, sltu;
//			I format:  beq, bne, lw, sw, addi(u), slti, sltiu, andi, ori, xori, lui.
//
//===============================================================================

`timescale 1ns/1ns

   `define ADD  4'h0
   `define SUB  4'h1
   `define SLT  4'h2
   `define SLTU 4'h3
   `define AND  4'h4
   `define OR   4'h5
   `define NOR  4'h6
   `define XOR  4'h7
   `define LUI  4'h8

module single_cycle_mips 
(
	input clk,
	input reset,
   input [3:0] A_dip_lsb,
   input [3:0] B_dip_msb,
   input [4:0] C_button,
   output reg [14:0] D_led,
   output reg[11:0] E_7seg
);
 
	initial begin
		$display("Single Cycle MIPS Implemention");
		$display("Mani Tavajohi 402170408");
	end

	reg [31:0] PC;          // Keep PC as it is, its name is used in higher level test bench

   wire [31:0] instr;
   wire [ 5:0] op   = instr[31:26];
   wire [ 5:0] func = instr[ 5: 0];

   wire [31:0] RD1, RD2, AluResult, MemReadData;

   wire AluZero;

   // Control Signals

   wire PCSrc;

   reg SZEn, ALUSrc, RegDst, MemtoReg, RegWrite, MemWrite, PCSrcReg, lw_flag;
   reg [31:0] ReadData;
   reg EN_D_led, EN_E_7seg, WEM;
   reg [1:0] RDsel;

   assign PCSrc = PCSrcReg;

   reg [3:0] AluOP;

	
	// CONTROLLER COMES HERE

   always @(*) begin
      SZEn = 1'bx;
      AluOP = 4'hx;
      ALUSrc = 1'bx;
      RegDst = 1'bx;
      MemtoReg = 1'bx;
      RegWrite = 1'b0;
      MemWrite = 1'b0;
      PCSrcReg = 1'b0;
      lw_flag = 1'b0;
      
      case(op)
      6'b000000: begin RegWrite = 1'b1; RegDst = 1'b1; ALUSrc = 1'b0; MemWrite = 1'b0; PCSrcReg = 1'b0; MemtoReg = 1'b0; case (func)
         6'b100000: AluOP = `ADD;
         6'b100010: AluOP = `SUB;
         6'b100001: AluOP = `ADD;
         6'b100011: AluOP = `SUB;
         6'b100100: AluOP = `AND;
         6'b100101: AluOP = `OR;
         6'b100110: AluOP = `XOR;
         6'b100111: AluOP = `NOR;
         6'b101010: AluOP = `SLT;
         6'b101011: AluOP = `SLTU;
      endcase end // R-type
      6'b100011: begin RegWrite = 1'b1; RegDst = 1'b0; ALUSrc = 1'b1; MemWrite = 1'b0; PCSrcReg = 1'b0; MemtoReg = 1'b1; SZEn = 1'b1; lw_flag = 1'b1; AluOP = `ADD; end //lw
      6'b101011: begin RegWrite = 1'b0; RegDst = 1'bx; ALUSrc = 1'b1; MemWrite = 1'b1; PCSrcReg = 1'b0; MemtoReg = 1'bx; SZEn = 1'b1; AluOP = `ADD; end //sw
      6'b001000: begin RegWrite = 1'b1; RegDst = 1'b0; ALUSrc = 1'b1; MemWrite = 1'b0; PCSrcReg = 1'b0; MemtoReg = 1'b0; SZEn = 1'b1; AluOP = `ADD; end //addi
      6'b001001: begin RegWrite = 1'b1; RegDst = 1'b0; ALUSrc = 1'b1; MemWrite = 1'b0; PCSrcReg = 1'b0; MemtoReg = 1'b0; SZEn = 1'b0; AluOP = `ADD; end //addiu
      6'b001010: begin RegWrite = 1'b1; RegDst = 1'b0; ALUSrc = 1'b1; MemWrite = 1'b0; PCSrcReg = 1'b0; MemtoReg = 1'b0; SZEn = 1'b1; AluOP = `SLT; end //slti
      6'b001011: begin RegWrite = 1'b1; RegDst = 1'b0; ALUSrc = 1'b1; MemWrite = 1'b0; PCSrcReg = 1'b0; MemtoReg = 1'b0; SZEn = 1'b0; AluOP = `SLTU; end //sltiu
      6'b001100: begin RegWrite = 1'b1; RegDst = 1'b0; ALUSrc = 1'b1; MemWrite = 1'b0; PCSrcReg = 1'b0; MemtoReg = 1'b0; SZEn = 1'b0; AluOP = `AND; end //andi
      6'b001101: begin RegWrite = 1'b1; RegDst = 1'b0; ALUSrc = 1'b1; MemWrite = 1'b0; PCSrcReg = 1'b0; MemtoReg = 1'b0; SZEn = 1'b0; AluOP = `OR; end //ori
      6'b001110: begin RegWrite = 1'b1; RegDst = 1'b0; ALUSrc = 1'b1; MemWrite = 1'b0; PCSrcReg = 1'b0; MemtoReg = 1'b0; SZEn = 1'b0; AluOP = `XOR; end //xori
      6'b001111: begin RegWrite = 1'b1; RegDst = 1'b0; ALUSrc = 1'b1; MemWrite = 1'b0; PCSrcReg = 1'b0; MemtoReg = 1'bx; SZEn = 1'b0; AluOP = `LUI; end //lui
      6'b000100: begin RegWrite = 1'b0; RegDst = 1'bx; ALUSrc = 1'b0; MemWrite = 1'b0; PCSrcReg = AluZero; MemtoReg = 1'bx; SZEn = 1'b0; AluOP = `SUB; end //beq
      6'b000101: begin RegWrite = 1'b0; RegDst = 1'bx; ALUSrc = 1'b0; MemWrite = 1'b0; PCSrcReg = ~AluZero; MemtoReg = 1'bx; SZEn = 1'b0; AluOP = `SUB; end //bne
      
      
      
      
//      YOU COMPLETE THE REST
   endcase
   
   end

   // Added control unit (address decoder)
   always @(*) begin
      RDsel = 2'bxx;
      WEM = 1'b0;
      EN_D_led = 1'b0;
      EN_E_7seg = 1'b0;
      if (lw_flag) begin
         case (AluResult)
            32'd4076: RDsel = 2'b01; // A_dip_lsb 4-bits
            32'd4080: RDsel = 2'b10; // B_dip_lsb 4-bits
            32'd4084: RDsel = 2'b11; // C_button 5-bits
            default: RDsel = 2'b00;
         endcase
      end

      if (MemWrite) begin
         case (AluResult)
            32'd4088: EN_D_led = 1'b1; // D_led 15-bits
            32'd4092: EN_E_7seg = 1'b1; // E_7seg 12-bits
            default: WEM = 1'b1;
         endcase
      end
   end
   


	// DATA PATH STARTS HERE

   wire [31:0] PCplus4 = PC + 4'h4;

   wire [31:0] WD = MemtoReg ? ReadData : AluResult;

   wire [4:0] WR = RegDst ? instr[15:11] : instr[20:16];

   wire [31:0] Imm32 = SZEn ? {{16{instr[15]}},instr[15:0]} : {16'h0, instr[15:0]};
                    // SZEn: 1 sign extend, 0 zero extend

   wire [31:0] PCbranch = PCplus4 + (Imm32 << 2);


   always @(posedge clk)
      if(reset)
         PC <= 32'h0;
      else
         PC <= PCSrc ? PCbranch : PCplus4;

   always @(posedge clk) begin
      if (reset) begin
         D_led  <= 15'b0;
         E_7seg <= 12'b0;
      end
      else begin
         if ( EN_D_led )
            D_led  <= RD2[14:0]; // The output register "D_led" with "EN_D_led" as the enable, described here
         if ( EN_E_7seg )
            E_7seg <= RD2[11:0]; // The output register "E_7seg" with "EN_E_7seg" as the enable, described here
      end
   end

   always @(*) begin
      case (RDsel)
         2'b00: ReadData = MemReadData;
         2'b01: ReadData = {28'b0, A_dip_lsb};
         2'b10: ReadData = {28'b0, B_dip_msb};
         2'b11: ReadData = {27'b0, C_button};
         default: ReadData = 32'hxxxx_xxxx;
      endcase
   end

//==========================================================//
//	instantiated modules
//==========================================================//

// Register File

   reg_file rf
   (
      .write ( RegWrite ),
      .RR1   ( instr[25:21] ),
      .RR2   ( instr[20:16] ),
      .*
	);

   my_alu alu
   (
      .Op( AluOP ),
      .A ( RD1 ),
      .B ( ALUSrc ? Imm32 : RD2),
      .X ( AluResult ),
      .Z ( AluZero )
   );
   
//	Instruction Memory
	async_mem_i imem			// keep the exact instance name
	(
		.clk		   (1'b0),
		.write		(1'b0),		// no write for instruction memory
		.address	   ( PC ),		   // address instruction memory with pc
		.write_data	(32'bx),
		.read_data	( instr )
	);
	
// Data Memory
	async_mem dmem			// keep the exact instance name
	(
		.clk		   ( clk ),
		.write		( WEM ),
		.address	   ( AluResult ),
		.write_data	( RD2 ),
		.read_data	( MemReadData )
	);

endmodule


//===============================================================================

module my_alu(
   input  [3:0] Op,
   input  [31:0] A,
   input  [31:0] B,
   output [31:0] X,
   output        Z
   );

   wire sub = Op != `ADD;
   wire [31:0] bb = sub ? ~B : B;
   wire [32:0] sum = A + bb + sub;
   wire sltu = ! sum[32];

   wire v = sub ?
            ( A[31] != B[31] && A[31] != sum[31] )
          : ( A[31] == B[31] && A[31] != sum[31] );

   wire slt = v ^ sum[31];

   reg [31:0] x;

   always @( * )
      case( Op )
         `ADD : x = sum;
         `SUB : x = sum;
         `SLT : x = slt;
         `SLTU: x = sltu;
         `AND : x = A & B;
         `OR  : x = A | B;
         `NOR : x = ~(A | B);
         `XOR : x = A ^ B;
         `LUI : x = {B[15:0], 16'h00};
         default : x = 32'hxxxxxxxx;
      endcase

   assign X = x;
   assign Z = x == 32'h00000000;

endmodule

//===============================================================================

