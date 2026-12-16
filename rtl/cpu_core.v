module cpu_core(input clk,reset,input [23:0] fetched_word,input fetch_ready,input [15:0] read_value,
 output [7:0] pc,fetch_address,output fetch,read_data,write_data,output [15:0] address,write_value,
 output halted,fault,output reg z,n,v);
`include "isa.vh"
 reg [23:0] instruction;
 wire prefetch;
 assign fetch_address=prefetch ? pc+8'd1 : pc;
 always @(posedge clk)
  if(reset) instruction<=0;
  else if(fetch && fetch_ready) instruction<=fetched_word;
 wire [7:0] op=instruction[23:16];
 wire [3:0] rd=instruction[15:12], ra=instruction[11:8], rb=instruction[7:4];
 wire advance,jump,alu_write,imm_write,load_write;
 wire [15:0] a,b,y;
 wire [15:0] wd=load_write ? read_value : imm_write ? {{4{instruction[11]}},instruction[11:0]} : y;
 assign address=a+{{12{instruction[3]}},instruction[3:0]};
 assign write_value=b;
 control_unit ctrl(clk,reset,op,a==b,fetch_ready,fetch,advance,jump,alu_write,imm_write,
                   read_data,write_data,load_write,halted,fault,prefetch);
 program_counter counter(clk,reset,advance,jump,instruction[7:0],pc);
 wire branch=(op==BEQ || op==BNE);
 register_file rf(clk,reset,alu_write|imm_write|load_write,branch ? rd : ra,
                  branch ? ra : rb,rd,wd,a,b);
 alu datapath(op,a,b,y);
 always @(posedge clk)
  if(reset) begin z<=0; n<=0; v<=0; end
  else if(alu_write) begin
   z<=y==0; n<=y[15];
   v<=((op==ADD)&&(a[15]==b[15])&&(y[15]!=a[15])) ||
      ((op==SUB)&&(a[15]!=b[15])&&(y[15]!=a[15]));
  end
endmodule
