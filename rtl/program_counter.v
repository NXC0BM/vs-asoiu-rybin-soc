module program_counter(input clk,reset,advance,jump,input [7:0] target,output reg [7:0] pc);
 always @(posedge clk)
   if(reset) pc<=0;
   else if(advance) pc<=jump ? target : pc+8'd1;
endmodule
