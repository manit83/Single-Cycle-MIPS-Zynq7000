   /*
   Parsa Nikookalam
   Moein Yousefinia
   Mojtaba Pour Ali Mohammadi
   @ Computer Architecture course of Prof. MohammadReza Movahedin
   */
   
   // A simple completed version for:
   /*
      module single_cycle_mips 
   (
      input clk,
      input reset,
      input button,
      output reg led
   );
   */

   ////////////////////////////////////////////////////////////////////////////////////////////////////////////
   reg lw_flag;
   wire [31:0] ReadData;
   reg ENled, WEM, RDsel;
   ////////////////////////////////////////////////////////////////////////////////////////////////////////////
 
   // Other parts of your cpu...

   ////////////////////////////////////////////////////////////////////////////////////////////////////////////
   // Added control unit (address decoder)
   always @(*) begin
      RDsel = 1'x;  // Muxes asre initialized as "x"s, to be treated as don't care as default while not given a value
      WEM   = 1'b0; // Write enables can never be "x"s or don't cares, and we want them to be "0"s as default when we don't want to write on them
      ENled = 1'b0; // Another write enable like WEM!
      if(lw_flag) begin // LW : either from memory, or from "button"
         case (AluResult)
            32'd4088 : RDsel = 1'b1; // LW from "button" @ "4088"
            default:   RDsel = 1'b0; // LW from data memory
         endcase
      end

      if(memWrite) begin // SW : either to memory, or to "led"
      case (AluResult)
         32'd4092 : ENled = 1'b1; // SW to "led"         @ "4092"
         default:   WEM   = 1'b1; // SW to data memory
      endcase
      end
   end

   // Added datapath:
   // registers for output
   always @(posedge clk) begin
      if(reset) begin
         led <= 1'b0;
      end
      else begin
      if ( ENled )
            led <= RD2[0]; // The output register "led" with "ENled" as the enable, described here
      end
   end

   // muxes for inputs and the data memory
   assign ReadData = RDsel ? {31'h0, button} : MemReadData ;
   ////////////////////////////////////////////////////////////////////////////////////////////////////////////
