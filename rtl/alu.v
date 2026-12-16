module alu(input [7:0] op,input [15:0] a,b,output reg [15:0] y);
`include "isa.vh"
function [3:0] sat;
 input [3:0] value, amount;
 begin sat = value < amount ? 4'd0 : value - amount; end
endfunction
always @* begin
 case(op)
 ADD:y=a+b;
 SUB:y=a-b;
 AND_:y=a&b;
 OR_:y=a|b;
 XOR_:y=a^b;
 NOT_:y=~a;
 SHL:y=a<<b[3:0];
 SHR:y=a>>b[3:0];
 SLT:y={15'b0,($signed(a)<$signed(b))};
 DECAY:y={4'b0,sat(a[11:8],b[3:0]),sat(a[7:4],b[3:0]),sat(a[3:0],b[3:0])};
 default:y=0;
 endcase
end
endmodule
