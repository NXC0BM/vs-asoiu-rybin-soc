module register_file(input clk,reset,we,input [3:0] ra,rb,rd,
 input [15:0] wd,output [15:0] a,b);
 reg [15:0] regs[0:15];
 integer i;
 always @(posedge clk)
   if(reset) for(i=0;i<16;i=i+1) regs[i]<=0;
   else if(we && rd!=0) regs[rd]<=wd;
 assign a=ra==0 ? 16'd0 : regs[ra];
 assign b=rb==0 ? 16'd0 : regs[rb];
endmodule
