module soc_top #(parameter ROM_FILE="search_manual.hex",RAM_FILE="search_data.hex")
 (input clk,reset,input [15:0] event_data,input event_valid,output event_ready,
 output [63:0] pixels,output [15:0] status,aux,output frame,halted,fault,
 output [7:0] pc,output z,n,v);
 wire [23:0] fetched_word;
 wire [7:0] fetch_address;
 wire fetch,rd,wr,fetch_ready,cache_hit,cache_miss;
 wire [15:0] address,write_value,read_value;
 instruction_cache #(ROM_FILE) icache(clk,reset,fetch,fetch_address,fetch_ready,cache_hit,cache_miss,fetched_word);
 cpu_core cpu(clk,reset,fetched_word,fetch_ready,read_value,pc,fetch_address,fetch,rd,wr,address,write_value,halted,fault,z,n,v);
 memory_top #(RAM_FILE) mem(clk,reset,rd,wr,address,
  write_value,read_value,event_data,event_valid,event_ready,pixels,status,aux,frame);
endmodule
