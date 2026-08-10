   /*
   Parsa Nikookalam
   Moein Yousefinia
   Mojtaba Pour Ali Mohammadi
   @ Computer Architecture course of Prof. MohammadReza Movahedin
   */

   // Your main version to be completed (just complete the address decoder)

   ////////////////////////////////////////////////////////////////////////////////////////////////////////////
   reg lw_flag;
   reg [31:0] ReadData;
   reg EN_D_led, EN_E_7seg, WEM;
   reg [1:0] RDsel;
   ////////////////////////////////////////////////////////////////////////////////////////////////////////////

   // Other parts of your cpu...

   ////////////////////////////////////////////////////////////////////////////////////////////////////////////
   // Added control unit (address decoder)
   always @(*) begin
      ...
   end

   // Added datapath:
   // registers for output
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

   // muxes for inputs and the data memory
   always @(*) begin
      case (RDsel)
         2'b00: ReadData = MemReadData;
         2'b01: ReadData = {28'b0, A_dip_lsb};
         2'b10: ReadData = {28'b0, B_dip_msb};
         2'b11: ReadData = {27'b0, C_button};
         default: ReadData = 32'hxxxx_xxxx;
      endcase
   end

   ////////////////////////////////////////////////////////////////////////////////////////////////////////////
   