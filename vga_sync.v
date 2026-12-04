module vga_sync(
	
	input clk,
	input rst,
	input ce,
	output reg hsync,
	output reg vsync,
	output reg video_on,
	output reg [9:0] h_count, v_count
);

always@(posedge clk)begin

if (rst)begin
h_count<= 10'd0;
v_count<= 10'd0;

end

else if(ce)begin

	if(h_count==10'd799) begin
		h_count<=10'd0;
		v_count<=v_count + 1'd1;
	end
	
	else begin
		h_count<=h_count + 1'd1;
	end
	
	if(v_count==10'd524 && h_count== 10'd799) begin
		v_count<= 10'd0;
	end		

end

end

always@(*)begin

	if(h_count > 10'd655 && h_count < 10'd752) begin
	
		hsync=1'b0;
	
	end
	
	else begin
	
		hsync=1'b1;
	
	end
	
	if(v_count > 10'd489 && v_count < 10'd492) begin
	
		vsync=1'b0;
	
	end
	
	else begin
	
		vsync=1'b1;
	
	end
	
	if(h_count < 10'd640 && v_count < 10'd480)begin
	
		video_on=1'b1;
	
	end
	
	else begin
		video_on=1'b0;
	end
end

endmodule