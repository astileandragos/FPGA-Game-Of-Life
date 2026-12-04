module vga_renderer (
    input  wire [255:0] grid,
    input  wire [9:0]   h_count,
    input  wire [9:0]   v_count,
    input  wire         video_on,
    input  wire [1:0]   sel,
    output reg  [3:0]   red,
    output reg  [3:0]   green,
    output reg  [3:0]   blue
);

    wire [3:0] col = h_count / 40;
    wire [3:0] row = v_count / 30;
    wire [7:0] cel = row * 16 + col;

    always @(*) begin
        red   = 4'h0;
        green = 4'h0;
        blue  = 4'h0;

        if (video_on && grid[cel]) begin
            case (sel)
                2'd0:    red   = 4'hF;
                2'd1:    green = 4'hF;
                2'd2:    blue  = 4'hF;
                default: begin
                    red   = 4'hF;
                    green = 4'hF;
                    blue  = 4'hF;
                end
            endcase
        end
    end

endmodule