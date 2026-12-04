module top_life (
    input  wire       clk,        
    input  wire       rst,       
    input  wire [3:0] sel,       
    input  wire [1:0] color_sel,  
    input  wire       load_sw,    
    output wire [3:0] red,
    output wire [3:0] green,
    output wire [3:0] blue,
    output wire       hsync,
    output wire       vsync
);

    wire [255:0] grid_out;
    wire [255:0] q;
    wire         ce_25mhz;
    wire         ce_4hz;
    wire [9:0]   h_count;
    wire [9:0]   v_count;
    wire         video_on;

    reg [3:0] sel_meta, sel_sync, sel_prev;
    reg [1:0] load_meta_sync;
    always @(posedge clk) begin
        sel_meta       <= sel;
        sel_sync       <= sel_meta;
        sel_prev       <= sel_sync;
        load_meta_sync <= {load_meta_sync[0], load_sw};
    end
    wire seed_changed = (sel_sync != sel_prev);
    wire load         = load_meta_sync[1] | seed_changed;

    seed_rom u_rom (
        .sel(sel_sync),
        .grid_out(grid_out)
    );

    clk_enable4M u_ce_25m (
        .clk(clk),
        .rst(rst),
        .en(ce_25mhz)
    );

    clk_enable4Hz u_ce_4hz (
        .clk(clk),
        .rst(rst),
        .en(ce_4hz)
    );

    life u_life (
        .clk(clk),
        .rst(rst),
        .ce(ce_4hz),
        .load(load),
        .data(grid_out),
        .q(q)
    );

    vga_sync u_sync (
        .clk(clk),
        .rst(rst),
        .ce(ce_25mhz),
        .hsync(hsync),
        .vsync(vsync),
        .video_on(video_on),
        .h_count(h_count),
        .v_count(v_count)
    );

    vga_renderer u_vga (
        .grid(q),
        .h_count(h_count),
        .v_count(v_count),
        .video_on(video_on),
        .sel(color_sel),
        .red(red),
        .green(green),
        .blue(blue)
    );

endmodule
