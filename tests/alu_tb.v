`timescale 1ns/1ps
module alu_tb;
 reg [7:0] op;
 reg [15:0] a,b;
 wire [15:0] y;
 integer i,k,j,expected,lane,value;
 alu dut(op,a,b,y);
 task check;
 input [7:0] opcode;
 input [15:0] lhs,rhs,want;
 begin
  op=opcode; a=lhs; b=rhs; #1;
  if(y!==want) $fatal(1,"op=%h a=%h b=%h y=%h expected=%h",op,a,b,y,want);
 end
 endtask
 initial begin
  check(1,16'hffff,1,0); check(2,0,1,16'hffff);
  check(3,16'hacac,16'h0ff0,16'h0ca0);
  check(4,16'hacac,16'h0ff0,16'haffc);
  check(5,16'hacac,16'h0ff0,16'ha35c);
  check(6,16'hacac,0,16'h5353);
  check(7,1,15,16'h8000); check(8,16'h8000,15,1);
  check(9,16'hffff,0,1); check(9,0,16'hffff,0);
  for(i=0;i<4096;i=i+1) for(k=0;k<16;k=k+1) begin
   expected=0;
   for(j=0;j<3;j=j+1) begin
    lane=(i>>(j*4))&15;
    value=lane>k ? lane-k : 0;
    expected=expected | (value<<(j*4));
   end
   check(23,i[15:0],k[15:0],expected[15:0]);
  end
  $display("PASS ALU, STAT_DECAY 65536 vectors");
  $finish;
 end
endmodule
