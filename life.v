module life(
    input clk,
    input rst,
    input ce,
    input load,
    input [255:0] data,
    output reg [255:0] q
);

    reg [255:0] next;
    always @(posedge clk) begin
        if (rst || load)
            q <= data;
        else if (ce)
            q <= next;
    end

    integer r, c;
    reg [3:0] above, below, left, right;
    reg [3:0] count;

    always @(*) begin
        for (r = 0; r < 16; r = r + 1) begin
            for (c = 0; c < 16; c = c + 1) begin
                above = r[3:0] - 4'd1;
                below = r[3:0] + 4'd1;
                left  = c[3:0] - 4'd1;
                right = c[3:0] + 4'd1;

                count = q[above*16 + left]  + q[above*16 + c[3:0]] + q[above*16 + right] +
                        q[r[3:0]*16 + left]                         + q[r[3:0]*16 + right] +
                        q[below*16 + left] + q[below*16 + c[3:0]] + q[below*16 + right];

                case (count)
                    4'd2:    next[r*16 + c] = q[r*16 + c];
                    4'd3:    next[r*16 + c] = 1'b1;
                    default: next[r*16 + c] = 1'b0;
                endcase
            end
        end
    end

endmodule