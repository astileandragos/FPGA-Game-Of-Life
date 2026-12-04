// Self-checking testbench for the VGA timing (clk_enable4M.v + vga_sync.v).
// Measures the real sync waveforms against the 640x480 @ 60 Hz standard
// at a 25 MHz pixel tick (40 ns per pixel).
module tb_vga_sync;

    reg        clk = 1'b0;
    reg        rst = 1'b1;
    wire       ce;
    wire       hsync, vsync, video_on;
    wire [9:0] h_count, v_count;

    always #5 clk = ~clk;   // 100 MHz

    clk_enable4M u_ce  (.clk(clk), .rst(rst), .en(ce));
    vga_sync     dut   (.clk(clk), .rst(rst), .ce(ce),
                        .hsync(hsync), .vsync(vsync), .video_on(video_on),
                        .h_count(h_count), .v_count(v_count));

    integer errors = 0;

    task expect_time(input [8*40-1:0] name, input real got, input real want);
        begin
            if (got == want)
                $display("PASS: %0s = %0.0f ns", name, got);
            else begin
                $display("FAIL: %0s = %0.0f ns, expected %0.0f ns", name, got, want);
                errors = errors + 1;
            end
        end
    endtask

    // ---- Pixel-enable period: one pulse every 40 ns ----
    real ce_t0, ce_t1;
    initial begin
        @(negedge rst);
        @(posedge clk); while (!ce) @(posedge clk);  ce_t0 = $realtime;
        @(posedge clk); while (!ce) @(posedge clk);  ce_t1 = $realtime;
        expect_time("pixel tick period", ce_t1 - ce_t0, 40.0);
    end

    // ---- Counter ranges ----
    integer h_max = 0, v_max = 0;
    always @(posedge clk) if (!rst) begin
        if (h_count > h_max) h_max = h_count;
        if (v_count > v_max) v_max = v_count;
    end

    // ---- Visible pixels in one frame (counted once per pixel tick) ----
    integer visible = 0;
    reg     counting = 1'b0;
    always @(posedge clk) if (ce && counting && video_on) visible = visible + 1;

    real h_fall0, h_fall1, h_rise, v_fall0, v_fall1, v_rise;

    initial begin
        repeat (4) @(posedge clk);
        rst = 1'b0;

        // hsync: period and pulse width
        @(negedge hsync); h_fall0 = $realtime;
        @(posedge hsync); h_rise  = $realtime;
        @(negedge hsync); h_fall1 = $realtime;
        expect_time("hsync period (800 px)",    h_fall1 - h_fall0, 800 * 40.0);
        expect_time("hsync low width (96 px)",  h_rise  - h_fall0,  96 * 40.0);

        // vsync: period and pulse width, and visible-area count for one frame
        @(negedge vsync); v_fall0 = $realtime; counting = 1'b1;
        @(posedge vsync); v_rise  = $realtime;
        @(negedge vsync); v_fall1 = $realtime; counting = 1'b0;
        expect_time("vsync period (525 lines)",  v_fall1 - v_fall0, 525 * 800 * 40.0);
        expect_time("vsync low width (2 lines)", v_rise  - v_fall0,   2 * 800 * 40.0);
        $display("INFO: frame rate = %0.2f Hz", 1.0e9 / (v_fall1 - v_fall0));

        if (visible == 640 * 480)
            $display("PASS: visible pixels per frame = %0d", visible);
        else begin
            $display("FAIL: visible pixels per frame = %0d, expected %0d", visible, 640 * 480);
            errors = errors + 1;
        end

        if (h_max == 799 && v_max == 524)
            $display("PASS: counters wrap at h=799, v=524");
        else begin
            $display("FAIL: counter maxima h=%0d v=%0d, expected 799 / 524", h_max, v_max);
            errors = errors + 1;
        end

        if (errors == 0) $display("\n*** ALL VGA TESTS PASSED ***");
        else             $display("\n*** %0d VGA TEST(S) FAILED ***", errors);
        $finish;
    end

endmodule
