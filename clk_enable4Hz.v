module clk_enable4Hz (
    input  wire clk,
    input  wire rst,
    output reg  en
);

    reg [24:0] count;

    always @(posedge clk) begin
        if (rst) begin
            count <= 25'd0;
            en    <= 1'b0;
        end else if (count == 25'd24999999) begin
            en    <= 1'b1;
            count <= 25'd0;
        end else begin
            count <= count + 25'd1;
            en    <= 1'b0;
        end
    end

endmodule