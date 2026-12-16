`timescale 1ns/1ps
module pipeline_tb;
 reg clk=0, reset=1;
 always #5 clk=~clk;
 wire event_ready,frame,halted,fault,z,n,v;
 wire [7:0] pc;
 wire [15:0] status,aux;
 wire [63:0] pixels;
 integer hits,misses,overlap,writes,reads,conflicts,cycles,run;
 soc_top #("pipeline.hex","search_data.hex") dut(clk,reset,16'd0,1'b0,event_ready,
  pixels,status,aux,frame,halted,fault,pc,z,n,v);
 always @(posedge clk) begin
  if(reset) begin
   hits=0; misses=0; overlap=0; writes=0; reads=0; conflicts=0;
  end else begin
   if(dut.cache_hit) hits=hits+1;
   if(dut.cache_miss) begin
    misses=misses+1;
    if(dut.icache.valid[dut.fetch_address[2:0]]) conflicts=conflicts+1;
   end
   if(dut.cpu.alu_write && dut.cache_hit) overlap=overlap+1;
   if(dut.wr) writes=writes+1;
   if(dut.rd) reads=reads+1;
   if(dut.wr && dut.address==16'h0031) $fatal(1,"wrong-path STORE committed");
   if(dut.icache.refill && (!dut.fetch || dut.fetch_address!==dut.icache.refill_address))
    $fatal(1,"miss address changed before refill");
  end
 end
 initial begin
  for(run=0;run<2;run=run+1) begin
   @(negedge clk); reset=1;
   @(negedge clk); reset=0;
   cycles=0;
   while(!halted && cycles<200) begin @(negedge clk); cycles=cycles+1; end
   if(!halted || fault || dut.mem.ram[48]!==16'd14 || writes!=3 || reads!=1)
    $fatal(1,"RAW/LOAD/branch result=%h writes=%0d reads=%0d",dut.mem.ram[48],writes,reads);
   if(hits==0 || overlap==0 || conflicts==0)
    $fatal(1,"cache hit/miss/alias coverage incomplete");
   $display("PASS pipeline run %0d: %0d hits, %0d misses (%0d conflicts), %0d ALU/fetch overlaps, %0d cycles",run+1,hits,misses,conflicts,overlap,cycles);
  end
  $finish;
 end
endmodule
