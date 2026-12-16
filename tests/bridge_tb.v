`timescale 1ns/1ps
// Bounded batches driven by the host. RTL owns computation and display state.
module bridge_tb;
 parameter ROM_FILE="pet.hex";
 reg clk=0, reset=1;
 reg [15:0] event_data=0;
 reg event_valid=0;
 wire event_ready,frame,halted,fault,z,n,v;
 wire [7:0] pc;
 wire [15:0] status,aux;
 wire [63:0] pixels;
 integer rc, steps, ev, j, cycles=0;
 soc_top #(ROM_FILE,"search_data.hex") dut(clk,reset,event_data,event_valid,event_ready,
   pixels,status,aux,frame,halted,fault,pc,z,n,v);
 task tick;
 begin #5 clk=1; #5 clk=0; cycles=cycles+1; end
 endtask
 initial begin
  if($test$plusargs("trace")) begin $dumpfile("trace.vcd"); $dumpvars(0,bridge_tb); end
  tick; tick; reset=0;
  $display("READY"); $fflush();
  forever begin
   rc=$fscanf(32'h80000000,"%d %d",steps,ev);
   if(rc!=2 || steps<0) $finish;
   if(ev>=0) begin
    if(!event_ready) $fatal(1,"mailbox full");
    event_data=ev[15:0]; event_valid=1; tick; event_valid=0;
   end
   for(j=0;j<steps;j=j+1) tick;
   $display("STATE %04h %04h %016h %02h %0d %0d %0d %0d",
    status,aux,pixels,pc,cycles,halted,fault,event_ready);
   $fflush();
  end
 end
endmodule
