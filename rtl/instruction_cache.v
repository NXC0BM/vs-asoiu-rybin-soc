module instruction_cache #(parameter ROM_FILE="search_manual.hex")(
 input clk, reset, request,
 input [7:0] address,
 output ready, hit, miss,
 output [23:0] data);
 reg [23:0] rom[0:255];
 reg [23:0] lines[0:7];
 reg [4:0] tags[0:7];
 reg [7:0] valid;
 reg refill;
 reg [7:0] refill_address;
 reg [23:0] refill_word;
 wire [2:0] index=address[2:0];
 wire match=valid[index] && tags[index]==address[7:3];
 assign ready=refill || match;
 assign hit=request && !reset && !refill && match;
 assign miss=request && !reset && !refill && !match;
 assign data=refill ? refill_word : lines[index];
 initial $readmemh(ROM_FILE,rom);
 // ROM has a synchronous read. Forward the fetched word while filling the cache.
 always @(posedge clk) if(miss) refill_word<=rom[address];
 always @(posedge clk) begin
  if(reset) begin
   valid<=0;
   refill<=0;
  end else if(refill) begin
   lines[refill_address[2:0]]<=refill_word;
   tags[refill_address[2:0]]<=refill_address[7:3];
   valid[refill_address[2:0]]<=1;
   refill<=0;
  end else if(miss) begin
   refill_address<=address;
   refill<=1;
  end
 end
endmodule
