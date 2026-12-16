module control_unit(input clk,reset,input [7:0] op,input equal,fetch_ready,
 output reg fetch,advance,jump,alu_write,imm_write,read_data,write_data,load_write,
 output halted,fault,prefetch);
`include "isa.vh"
 localparam FETCH=0, EXEC=1, LOAD_WB=2, STOP=3, BAD=4;
 reg [2:0] state,next;
 assign halted=state==STOP || state==BAD;
 assign fault=state==BAD;
 assign prefetch=state==EXEC;
 always @(posedge clk) if(reset) state<=FETCH; else state<=next;
 always @* begin
  fetch=0; advance=0; jump=0; alu_write=0; imm_write=0;
  read_data=0; write_data=0; load_write=0;
  if(!reset) case(state)
   FETCH: fetch=1;
   EXEC: begin
    advance=1; fetch=1;
    case(op)
     NOP: ;
     ADD,SUB,AND_,OR_,XOR_,NOT_,SHL,SHR,SLT,DECAY: alu_write=1;
     LDI: imm_write=1;
     LOAD: begin read_data=1; fetch=0; end
     STORE: write_data=1;
     JMP: begin jump=1; fetch=0; end
     BEQ: begin jump=equal; fetch=!equal; end
     BNE: begin jump=!equal; fetch=equal; end
     default: begin advance=0; fetch=0; end
    endcase
   end
   LOAD_WB: begin load_write=1; fetch=1; end
   default: ;
  endcase
 end
 always @* begin
  next=state;
  case(state)
   FETCH, LOAD_WB: next=fetch_ready ? EXEC : FETCH;
   EXEC: begin
    if(op==HALT) next=STOP;
    else if(!advance) next=BAD;
    else if(read_data) next=LOAD_WB;
    else next=fetch && fetch_ready ? EXEC : FETCH;
   end
   default: ;
  endcase
 end
endmodule
