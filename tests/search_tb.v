`timescale 1ns/1ps
module search_tb;
 parameter ROM_FILE="search_manual.hex";
 reg clk=0, reset=1;
 always #5 clk=~clk;
 wire event_ready,frame,halted,fault,z,n,v;
 wire [7:0] pc;
 wire [15:0] status,aux;
 wire [63:0] pixels;
 reg [15:0] expected;
 integer cases,fd,rc,k,j,cycles;
 reg [15:0] data;
 soc_top #(ROM_FILE,"search_data.hex") dut(clk,reset,16'd0,1'b0,event_ready,
  pixels,status,aux,frame,halted,fault,pc,z,n,v);
 initial begin
  if($test$plusargs("trace")) begin $dumpfile("search.vcd"); $dumpvars(0,search_tb); end
  fd=$fopen("search_cases.txt","r");
  if(fd==0) $fatal(1,"missing search_cases.txt");
  rc=$fscanf(fd,"%d",cases);
  for(k=0;k<cases;k=k+1) begin
   @(negedge clk); reset=1;
   rc=$fscanf(fd,"%h",expected);
   for(j=0;j<23;j=j+1) begin
    rc=$fscanf(fd,"%h",data);
    if(rc!=1) $fatal(1,"invalid fixture");
    dut.mem.ram[j<20 ? j : 32+j-20]=data;
   end
   dut.mem.ram[48]=16'hf00d;
   @(negedge clk); reset=0;
   cycles=0;
   while(!halted && cycles<600) begin @(negedge clk); cycles=cycles+1; end
   if(!halted || fault || dut.mem.ram[48]!==expected)
    $fatal(1,"case %0d result %h expected %h",k,dut.mem.ram[48],expected);
   if(k<4) $display("search case %0d index=%h cycles=%0d",k,expected,cycles);
  end
  $display("PASS search %0d cases",cases);
  $finish;
 end
endmodule
