module memory_top #(parameter RAM_FILE="search_data.hex")
 (input clk,reset,
 input rd,wr,input [15:0] address,write_value,output [15:0] read_value,
 input [15:0] event_data,input event_valid,output event_ready,
 output reg [63:0] pixels,output reg [15:0] status,aux,output reg frame);
 reg [15:0] ram[0:255];
 reg [15:0] mailbox;
 reg pending;
 reg [63:0] staging;
 reg [12:0] prescale;
 reg [15:0] timer;
 reg [15:0] ram_out, mmio_out;
 reg ram_selected;
 integer i;
 initial begin
  for(i=0;i<256;i=i+1) ram[i]=0;
  $readmemh(RAM_FILE,ram);
 end
 assign event_ready=!pending && !reset;
 assign read_value=ram_selected ? ram_out : mmio_out;
 // Separate synchronous memory output permits block RAM inference.
 always @(posedge clk) begin
  if(rd && address[15:8]==0) ram_out<=ram[address[7:0]];
  if(wr && address[15:8]==0) ram[address[7:0]]<=write_value;
 end
 always @(posedge clk) begin
  if(rd) begin
   ram_selected<=address[15:8]==0;
   case(address)
    16'hff00:mmio_out<={15'b0,pending};
    16'hff01:mmio_out<=mailbox;
    16'hff02:mmio_out<=timer;
    default:mmio_out<=0;
   endcase
  end
  if(reset) begin
   mailbox<=0; pending<=0; pixels<=0; staging<=0; status<=0; aux<=0; frame<=0;
   prescale<=0; timer<=0;
  end else begin
   frame<=0;
   prescale<=prescale+13'd1;
   if(&prescale) timer<=timer+16'd1;
   if(event_valid && event_ready) begin mailbox<=event_data; pending<=1; end
   if(rd && address==16'hff01) pending<=0;
   if(wr) case(address)
    16'hff10:staging[7:0]<=write_value[7:0];
    16'hff11:staging[15:8]<=write_value[7:0];
    16'hff12:staging[23:16]<=write_value[7:0];
    16'hff13:staging[31:24]<=write_value[7:0];
    16'hff14:staging[39:32]<=write_value[7:0];
    16'hff15:staging[47:40]<=write_value[7:0];
    16'hff16:staging[55:48]<=write_value[7:0];
    16'hff17:staging[63:56]<=write_value[7:0];
    16'hff18:status<=write_value;
    16'hff19:begin pixels<=staging; frame<=1; end
    16'hff1a:aux<=write_value;
    default: ;
   endcase
  end
 end
endmodule
