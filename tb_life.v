// Self-checking testbench for the Game of Life engine (life.v + seed_rom.v).
// The 4 Hz enable is replaced by single-cycle ce pulses driven by the
// testbench, so each generation takes one clock instead of 250 ms.
module tb_life;

    reg          clk = 1'b0;
    reg          rst = 1'b1;
    reg          ce  = 1'b0;
    reg          load = 1'b0;
    reg  [3:0]   sel = 4'd0;
    wire [255:0] seed;
    wire [255:0] q;

    integer errors = 0;
    integer i;
    reg [255:0] start;

    always #5 clk = ~clk;   // 100 MHz

    seed_rom u_rom (.sel(sel), .grid_out(seed));
    life     dut   (.clk(clk), .rst(rst), .ce(ce), .load(load), .data(seed), .q(q));

    // ---- Board view for the waveform window ----
    // One 16-bit signal per row, bit-reversed so that column 0 is on the
    // left, like on the monitor. Shown in binary, the 16 rows stacked on
    // top of each other draw the board: every 1 is a live cell.
    function [15:0] row_view(input [15:0] r);
        integer k;
        for (k = 0; k < 16; k = k + 1) row_view[15 - k] = r[k];
    endfunction

    wire [15:0] row00 = row_view(q[  0 +: 16]);
    wire [15:0] row01 = row_view(q[ 16 +: 16]);
    wire [15:0] row02 = row_view(q[ 32 +: 16]);
    wire [15:0] row03 = row_view(q[ 48 +: 16]);
    wire [15:0] row04 = row_view(q[ 64 +: 16]);
    wire [15:0] row05 = row_view(q[ 80 +: 16]);
    wire [15:0] row06 = row_view(q[ 96 +: 16]);
    wire [15:0] row07 = row_view(q[112 +: 16]);
    wire [15:0] row08 = row_view(q[128 +: 16]);
    wire [15:0] row09 = row_view(q[144 +: 16]);
    wire [15:0] row10 = row_view(q[160 +: 16]);
    wire [15:0] row11 = row_view(q[176 +: 16]);
    wire [15:0] row12 = row_view(q[192 +: 16]);
    wire [15:0] row13 = row_view(q[208 +: 16]);
    wire [15:0] row14 = row_view(q[224 +: 16]);
    wire [15:0] row15 = row_view(q[240 +: 16]);

    // Bit index of cell (row, col)
    function integer idx(input integer r, input integer c);
        idx = r * 16 + c;
    endfunction

    // Load the seed selected by s into the board
    task load_seed(input [3:0] s);
        begin
            sel  = s;
            load = 1'b1;
            @(posedge clk); #1;
            load = 1'b0;
        end
    endtask

    // Advance n generations (one ce pulse each)
    task step(input integer n);
        integer k;
        begin
            for (k = 0; k < n; k = k + 1) begin
                ce = 1'b1;
                @(posedge clk); #1;
                ce = 1'b0;
                @(posedge clk); #1;
            end
        end
    endtask

    task check(input [255:0] expected, input [8*48-1:0] name);
        begin
            if (q === expected)
                $display("PASS: %0s", name);
            else begin
                $display("FAIL: %0s\n  expected %h\n  got      %h", name, expected, q);
                errors = errors + 1;
            end
        end
    endtask

    reg [255:0] blinker_h, blinker_v;

    initial begin
        blinker_h = 256'd0;
        blinker_h[idx(6,7)] = 1'b1; blinker_h[idx(6,8)] = 1'b1; blinker_h[idx(6,9)] = 1'b1;
        blinker_v = 256'd0;
        blinker_v[idx(5,8)] = 1'b1; blinker_v[idx(6,8)] = 1'b1; blinker_v[idx(7,8)] = 1'b1;

        // ---- Reset loads the seed ----
        repeat (3) @(posedge clk); #1;
        rst = 1'b0;
        check(blinker_h, "reset loads seed 0 (blinker)");

        // ---- Without ce the board must not change ----
        repeat (20) @(posedge clk); #1;
        check(blinker_h, "board holds while ce = 0");

        // ---- Blinker oscillates with period 2 ----
        step(1); check(blinker_v, "blinker gen 1 is vertical");
        step(1); check(blinker_h, "blinker gen 2 is horizontal again");

        // ---- load has priority over ce ----
        load = 1'b1; ce = 1'b1;
        @(posedge clk); #1;
        load = 1'b0; ce = 1'b0;
        check(blinker_h, "load wins over ce");

        // ---- Glider moves (+1 row, +1 col) every 4 generations ----
        load_seed(4'd1);
        start = q;
        step(4);
        check(start << 17, "glider moved down-right after 4 gens");

        // ---- Glider wraps around the torus and returns after 64 ----
        step(60);
        check(start, "glider back at start after 64 gens (wrap-around)");

        // ---- Diehard vanishes after exactly 130 generations ----
        load_seed(4'd14);
        step(129);
        if (q === 256'd0) begin
            $display("FAIL: diehard died too early");
            errors = errors + 1;
        end else
            $display("PASS: diehard still alive at gen 129");
        step(1);
        check(256'd0, "diehard empty at gen 130");

        // ---- Every still life / oscillator seed survives 100 gens ----
        for (i = 6; i <= 12; i = i + 1) begin
            load_seed(i);
            step(100);
            if (q === 256'd0) begin
                $display("FAIL: seed %0d died", i);
                errors = errors + 1;
            end else
                $display("PASS: seed %0d still alive after 100 gens", i);
        end

        if (errors == 0) $display("\n*** ALL LIFE TESTS PASSED ***");
        else             $display("\n*** %0d LIFE TEST(S) FAILED ***", errors);
        $finish;
    end

endmodule
