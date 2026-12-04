module clk_enable4M(

input wire clk,
input wire rst,
output reg en
);

reg [1:0] count;

always@(posedge clk)begin

if(rst) begin
count<= 2'd0;
en<=0;
end
else if(count==2'd3)begin
	en<= 1;
	count<= 2'd0;
end
else begin
	count<=count + 1;
	en<=0;
end

end

endmodule