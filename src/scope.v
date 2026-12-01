//dc_mode = running mode
//ac_mode = trigger
module scope (CLOCK_50, KEY, LEDR, SW, HEX0, HEX1, HEX2, HEX3, HEX4, ADC_SCLK, ADC_CS_N, ADC_DOUT, ADC_DIN,VGA_R, VGA_G, VGA_B,VGA_HS, VGA_VS, VGA_BLANK_N, VGA_SYNC_N, VGA_CLK, GPIO_0);
	
	input CLOCK_50;
	input [1:0] KEY;
	input [9:0] SW;
	
	output [9:0] LEDR;
	output [6:0] HEX0, HEX1, HEX2, HEX3, HEX4;
	
	// External ADC SPI lines
	output wire ADC_SCLK; // CLK
	output wire ADC_CS_N; // Chip select

	input wire ADC_DOUT; // MISO
	output wire ADC_DIN; // MOSI
	
	// VGA lines
	output [7:0] VGA_R, VGA_G, VGA_B;
	output VGA_HS, VGA_VS, VGA_BLANK_N, VGA_SYNC_N, VGA_CLK;
	
	wire reset; 
	wire dc_mode; // high when in DC measuring mode (LEDR[0] lit)
	
	wire [11:0] ch0, ch1, ch2, ch3, ch4, ch5, ch6, ch7; // for now ch1-7 are not used

	// pixel writes from the DC graph to the VGA adapter
	wire [9:0] vga_x; // 0-639
	wire [8:0] vga_y; // 0-479
	wire [2:0] vga_color;
	wire vga_write;

	// DC mode hex digits (ADC code in decimal)
	wire [6:0] dc_hex0, dc_hex1, dc_hex2, dc_hex3;

	// AC mode
	wire ac_resetn;
	reg [2:0] trig_sw_sync, trig_sw_prev; 
	wire trig_changed;
	wire tick, crossing, trigd, done, draw_done;
	wire [11:0] level, rd_data, max_l, min_l, mid;
	wire [12:0] mm_sum;
	wire [9:0] rd_col;
	wire [15:0] vpp_mv, freq, ac_value;
	wire [19:0] digits;
	wire [6:0] ac_hex0, ac_hex1, ac_hex2, ac_hex3, ac_hex4;
	wire [9:0] ac_x;
	wire [8:0] ac_y;
	wire [2:0] ac_color;
	wire ac_write;

	// pixel writes that go to the VGA adapter (DC graph or AC trace)
	wire [9:0] out_x;
	wire [8:0] out_y;
	wire [2:0] out_color;
	wire out_write;
	
	assign reset = ~KEY[0]; // active high reset for the ADC
	
	// SW[0] selects DC measuring mode, LEDR[0] shows that the mode is active
	assign dc_mode = SW[0];
	assign LEDR[0] = dc_mode;
	assign LEDR[1] = ~dc_mode & trigd;
	assign LEDR[8:2] = 7'b0000000;
	assign LEDR[9] = ~dc_mode & SW[9];
	
	ADC adc1 (CLOCK_50, ADC_SCLK, ADC_CS_N, ADC_DOUT, ADC_DIN,
				 ch0, ch1, ch2, ch3, ch4, ch5, ch6, ch7, reset);
	
	// update the displayed value about 6 times per second so it's readable
	reg [22:0] disp_timer = 23'd0;
	reg [11:0] disp_value;

	always @(posedge CLOCK_50) begin
		disp_timer <= disp_timer + 1'b1;
		if (disp_timer == 23'd0)
			disp_value <= ch0;
	end

	// show the ADC code in decimal (0000-4095)
	wire [15:0] bcd;
	bin_to_bcd b1 (disp_value, bcd);

	hex_decoder u1 (bcd[3:0],   dc_hex0); // ones
	hex_decoder u2 (bcd[7:4],   dc_hex1); // tens
	hex_decoder u3 (bcd[11:8],  dc_hex2); // hundreds
	hex_decoder u4 (bcd[15:12], dc_hex3); // thousands
	
	// scrolling voltage graph, only active in DC mode
	dc_graph g1 (CLOCK_50, KEY[0], dc_mode, ch0, vga_x, vga_y, vga_color, vga_write);

	// AC mode: held in reset while in DC mode
	assign ac_resetn = KEY[0] & ~dc_mode;

	col_tick ct (CLOCK_50, ac_resetn, SW[6:5], tick);
	trig_level tl (SW[8], SW[4:3], max_l, min_l, level);
	edge_detect ed (CLOCK_50, ac_resetn, tick, ch0, level, crossing);
	capture cap (CLOCK_50, ac_resetn, tick, ch0, crossing, SW[9], rd_col, rd_data, trigd, max_l, min_l, draw_done, done);
	vpp_calc vc (max_l, min_l, vpp_mv);

	// restart the frequency window whenever the trigger level switches change to fix freq count
	always @ (posedge CLOCK_50) begin
		trig_sw_sync <= {SW[8], SW[4:3]};
		trig_sw_prev <= trig_sw_sync;
	end
	assign trig_changed = (trig_sw_sync != trig_sw_prev);

	freq_counter fc (CLOCK_50, ac_resetn, crossing, SW[9], freq, trig_changed);

	assign mm_sum = {1'b0, max_l} + {1'b0, min_l};
	assign mid = mm_sum[12:1]; // middle of the held capture, drawn on the centre line
	trace_draw td (CLOCK_50, ac_resetn, done, rd_data, mid, rd_col, ac_x, ac_y, ac_color, ac_write, draw_done);

	assign ac_value = SW[7] ? freq : vpp_mv;
	bin_to_bcd16 bb (ac_value, digits); //16-bit bin2bcd
	//hex_decoders
	hex_decoder u5 (digits[3:0], ac_hex0);
	hex_decoder u6 (digits[7:4], ac_hex1);
	hex_decoder u7 (digits[11:8], ac_hex2);
	hex_decoder u8 (digits[15:12], ac_hex3);
	hex_decoder u9 (digits[19:16], ac_hex4);

	// with the ones above using dc_mode as the select.
	assign HEX0 = dc_mode ? dc_hex0 : ac_hex0;
	assign HEX1 = dc_mode ? dc_hex1 : ac_hex1;
	assign HEX2 = dc_mode ? dc_hex2 : ac_hex2;
	assign HEX3 = dc_mode ? dc_hex3 : ac_hex3;
	assign HEX4 = dc_mode ? 7'b1111111 : ac_hex4; // unused by dc_mode

	assign out_x = dc_mode ? vga_x : ac_x;
	assign out_y = dc_mode ? vga_y : ac_y;
	assign out_color = dc_mode ? vga_color : ac_color;
	assign out_write = dc_mode ? vga_write : ac_write;
	
	vga_adapter VGA (
		.resetn(KEY[0]),
		.clock(CLOCK_50),
		.color(out_color),
		.x(out_x),
		.y(out_y),
		.write(out_write),
		.VGA_R(VGA_R),
		.VGA_G(VGA_G),
		.VGA_B(VGA_B),
		.VGA_HS(VGA_HS),
		.VGA_VS(VGA_VS),
		.VGA_BLANK_N(VGA_BLANK_N),
		.VGA_SYNC_N(VGA_SYNC_N),
		.VGA_CLK(VGA_CLK));
		defparam VGA.RESOLUTION = "640x480";
		defparam VGA.COLOR_DEPTH = 3;
		defparam VGA.BACKGROUND_IMAGE = "border_640_3.mif"; // white border, shown when DC mode is off
		
		
	// 1 Hz test signal on GPIO_0[0]: SW[1] down = square wave, SW[1] up = sine wave
	output [0:0] GPIO_0;

	reg [7:0] sine_lut [0:63]; // one sine period, as PWM duty values
	initial begin
		sine_lut[0] = 8'd128; sine_lut[1] = 8'd140; sine_lut[2] = 8'd153; sine_lut[3] = 8'd165;
		sine_lut[4] = 8'd177; sine_lut[5] = 8'd188; sine_lut[6] = 8'd199; sine_lut[7] = 8'd209;
		sine_lut[8] = 8'd218; sine_lut[9] = 8'd226; sine_lut[10] = 8'd234; sine_lut[11] = 8'd240;
		sine_lut[12] = 8'd245; sine_lut[13] = 8'd250; sine_lut[14] = 8'd253; sine_lut[15] = 8'd254;
		sine_lut[16] = 8'd255; sine_lut[17] = 8'd254; sine_lut[18] = 8'd253; sine_lut[19] = 8'd250;
		sine_lut[20] = 8'd245; sine_lut[21] = 8'd240; sine_lut[22] = 8'd234; sine_lut[23] = 8'd226;
		sine_lut[24] = 8'd218; sine_lut[25] = 8'd209; sine_lut[26] = 8'd199; sine_lut[27] = 8'd188;
		sine_lut[28] = 8'd177; sine_lut[29] = 8'd165; sine_lut[30] = 8'd153; sine_lut[31] = 8'd140;
		sine_lut[32] = 8'd128; sine_lut[33] = 8'd116; sine_lut[34] = 8'd103; sine_lut[35] = 8'd91;
		sine_lut[36] = 8'd79; sine_lut[37] = 8'd68; sine_lut[38] = 8'd57; sine_lut[39] = 8'd47;
		sine_lut[40] = 8'd38; sine_lut[41] = 8'd30; sine_lut[42] = 8'd22; sine_lut[43] = 8'd16;
		sine_lut[44] = 8'd11; sine_lut[45] = 8'd6; sine_lut[46] = 8'd3; sine_lut[47] = 8'd2;
		sine_lut[48] = 8'd1; sine_lut[49] = 8'd2; sine_lut[50] = 8'd3; sine_lut[51] = 8'd6;
		sine_lut[52] = 8'd11; sine_lut[53] = 8'd16; sine_lut[54] = 8'd22; sine_lut[55] = 8'd30;
		sine_lut[56] = 8'd38; sine_lut[57] = 8'd47; sine_lut[58] = 8'd57; sine_lut[59] = 8'd68;
		sine_lut[60] = 8'd79; sine_lut[61] = 8'd91; sine_lut[62] = 8'd103; sine_lut[63] = 8'd116;
	end

	reg [24:0] test_count = 25'd0;
	reg test_square = 1'b0;

	reg [19:0] step_count = 20'd0;
	reg [5:0] phase = 6'd0;
	reg [7:0] pwm_count = 8'd0;
	reg test_out = 1'b0;

	always @(posedge CLOCK_50) begin
		// square wave: toggle every 10 ms (50 hz)
		if (test_count == 25'd499999) begin
			test_count <= 25'd0;
			test_square <= ~test_square;
		end
		else
			test_count <= test_count + 1'b1;

		// sine wave: 64 steps per 20 ms (50 Hz), 15625 cycles per step
		if (step_count == 20'd15624) begin
			step_count <= 20'd0;
			phase <= phase + 1'b1;
		end
		else
			step_count <= step_count + 1'b1;

		// PWM at about 195 kHz
		pwm_count <= pwm_count + 1'b1;
		test_out <= SW[1] ? (pwm_count < sine_lut[phase]) : test_square;
	end

	assign GPIO_0[0] = test_out;

	
endmodule

// 12-bit binary to 4-digit BCD (double dabble)
module bin_to_bcd (bin, bcd);

	input [11:0] bin;
	output reg [15:0] bcd;
	integer k;

	always @ (*) begin
		bcd = 16'd0;
		for (k = 11; k >= 0; k = k - 1) begin
			// add 3 to any digit that is 5 or more, before shifting
			if (bcd[3:0]   >= 4'd5) bcd[3:0]   = bcd[3:0]   + 4'd3;
			if (bcd[7:4]   >= 4'd5) bcd[7:4]   = bcd[7:4]   + 4'd3;
			if (bcd[11:8]  >= 4'd5) bcd[11:8]  = bcd[11:8]  + 4'd3;
			if (bcd[15:12] >= 4'd5) bcd[15:12] = bcd[15:12] + 4'd3;
			// shift in the next bit, MSB first
			bcd = {bcd[14:0], bin[k]};
		end
	end

endmodule

// DC scrolling strip chart on 640 x 480 at 6.1 ms at 50MHz

module dc_graph (clock, resetn, enable, sample, x, y, color, write);

	// time window shown = 565 * SHIFT_TICKS / 50 MHz, about 5.65 s (10 ms per step)
	
	parameter SHIFT_TICKS = 24'd500000;

	localparam MARGIN = 10'd56; // first graph column, labels are to the left of it
	localparam GRAPH_R = 10'd620; // last graph column (graph is x = 56-620)

	input clock, resetn, enable;
	input [11:0] sample;
	output reg [9:0] x;
	output reg [8:0] y;
	output reg [2:0] color;
	output reg write;

	reg [8:0] hist [0:564]; // hist[0] = oldest (left), hist[564] = newest (right)
	reg [9:0] gx;           // pixel currently being drawn (x,y) = (gx, gy)
	reg [8:0] gy;
	reg [23:0] timer;
	reg shift_pending;
	integer k;

	// map the 12 bit sample to rows 456 (0) up to 24 (4095), centred in the border
	wire [20:0] scaled = sample * 9'd433;           // 433 rows of height
	wire [8:0] new_y = 9'd456 - (scaled >> 12);     // Flip so larger voltage is higher on the screen


	// Is it a trace pixel?
	
	// trace this column's sample and the one to its left, joined by a vertical segment (to account for sudden jumps)
	wire [9:0] i = gx - MARGIN;                     // history index of this column
	wire [8:0] cur_y = hist[i];
	wire [8:0] p_y = (i == 10'd0) ? cur_y : hist[i - 10'd1]; // check if its the left most col
	wire [8:0] lo = (p_y < cur_y) ? p_y : cur_y;
	wire [8:0] hi = (p_y < cur_y) ? cur_y : p_y;
	wire in_span = (gx >= MARGIN) && (gx <= GRAPH_R) && (gy >= lo) && (gy <= hi); // Connect the two points



	// Is it a gridline pixel?
	// (rows for 1V 2V 3V 4V = 456 - (mV * 433 / 4096) = 351, 245, 139, 34)
	
	wire is_grid = (gx <= GRAPH_R) &&
	               ((gy == 9'd351) || (gy == 9'd245) || (gy == 9'd139) || (gy == 9'd34));

	// voltage labels 1V 2V 3V 4V in the left margin (3x5 height)
	// (each pixel of the 3x5 glyph is drawn as a 4x4 block, so a label is 12x20 pixels)
	reg label_here;
	reg [2:0] label_digit;
	reg [2:0] label_row; // relative to the labels (mini 5x3 box)

	// is gx and gy a label pixel? If so which one?
	
	always @ (*) begin
		label_here = 1'b1;
		label_digit = 3'd0;
		label_row = 3'd0;
		if (gy >= 9'd341 && gy <= 9'd360) begin label_digit = 3'd1; label_row = (gy - 9'd341) >> 2; end // bottom label 
		else if (gy >= 9'd235 && gy <= 9'd254) begin label_digit = 3'd2; label_row = (gy - 9'd235) >> 2; end 
		else if (gy >= 9'd129 && gy <= 9'd148) begin label_digit = 3'd3; label_row = (gy - 9'd129) >> 2; end
		else if (gy >= 9'd24 && gy <= 9'd43) begin label_digit = 3'd4; label_row = (gy - 9'd24) >> 2; end // top label
		else label_here = 1'b0; // no label 
	end

	// 3x5 bitmaps for each digit, determine the label code
	reg [14:0] digit_pat;
	always @ (*) begin
		case (label_digit)
			3'd1: digit_pat = 15'b010_110_010_010_111; // 1
			3'd2: digit_pat = 15'b111_001_111_100_111; // 2 
			3'd3: digit_pat = 15'b111_001_111_001_111; // 3 
			3'd4: digit_pat = 15'b101_101_111_001_001; // 4 
			default: digit_pat = 15'b000_000_000_000_000; // blank
		endcase
	end
	
	wire [14:0] v_pat = 15'b101_101_101_101_010; // the letter V

	// offset to account for the label width and height on the screen
	// (>> 2 turns a pixel offset into a glyph column, since each glyph pixel is 4 wide)
	wire [4:0] idx_d = label_row * 3 + ((gx - 10'd20) >> 2); // digit occupies x 20-31
	wire [4:0] idx_v = label_row * 3 + ((gx - 10'd36) >> 2); // V occupies x 36-47

	
	reg label_pix;
	
	// if gx is at a label spot, loop through the digit pattern found above
	always @ (*) begin
		label_pix = 1'b0;
		if (label_here) begin
			if (gx >= 10'd20 && gx <= 10'd31) label_pix = digit_pat[14 - idx_d];
			else if (gx >= 10'd36 && gx <= 10'd47) label_pix = v_pat[14 - idx_v];
		end
	end

	// white border, same pixels as border_640_3.mif
	wire is_border = (((gx == 10'd8) || (gx == 10'd632)) && (gy >= 9'd8) && (gy <= 9'd472)) ||
	                 (((gy == 9'd8) || (gy == 9'd472)) && (gx >= 10'd8) && (gx <= 10'd632));

	// priority: margin labels and border W, then trace G, then gridlines B, then border W, then blank
	wire [2:0] pix_color = (gx < MARGIN) ? ((label_pix || is_border) ? 3'b111 : 3'b000) :
	                       in_span ? 3'b010 : is_grid ? 3'b001 : is_border ? 3'b111 : 3'b000;

	always @ (posedge clock) begin
		if (!resetn) begin
			for (k = 0; k < 565; k = k + 1)
				hist[k] <= 9'd456; // start flat at 0 V
			gx <= 10'd0;
			gy <= 9'd0;
			timer <= 24'd0;
			shift_pending <= 1'b0;
			write <= 1'b0;
		end
		else begin
			// registered outputs to the VGA adapter
			x <= gx;
			y <= gy;
			color <= pix_color;
			write <= enable;

			// scroll step every SHIFT_TICKS cycles
			if (timer >= SHIFT_TICKS) begin
				timer <= 24'd0;
				shift_pending <= 1'b1;
			end
			else
				timer <= timer + 1'b1;

			if (enable) begin
				// walk over every pixel of the screen, column by column
				if (gy == 9'd479) begin
					gy <= 9'd0;
					if (gx == 10'd639) begin
						gx <= 10'd0;
						// finished a full redraw: apply the scroll now so the picture never changes mid-frame
						if (shift_pending) begin
							for (k = 0; k < 564; k = k + 1)
								hist[k] <= hist[k + 1];
							hist[564] <= new_y;
							shift_pending <= 1'b0;
						end
					end
					else
						gx <= gx + 1'b1;
				end
				else
					gy <= gy + 1'b1;
			end
			else begin
				gx <= 10'd0;
				gy <= 9'd0;
			end
		end
	end

endmodule

// seven segment decoder

module hex_decoder (in, out);

	input [3:0] in;
	output reg [6:0] out;

	always @ (*) begin
		case (in)
			4'h0: out = 7'b1000000;
			4'h1: out = 7'b1111001;
			4'h2: out = 7'b0100100;
			4'h3: out = 7'b0110000;
			4'h4: out = 7'b0011001;
			4'h5: out = 7'b0010010;
			4'h6: out = 7'b0000010;
			4'h7: out = 7'b1111000;
			4'h8: out = 7'b0000000;
			4'h9: out = 7'b0010000;
			4'hA: out = 7'b0001000;
			4'hB: out = 7'b0000011;
			4'hC: out = 7'b1000110;
			4'hD: out = 7'b0100001;
			4'hE: out = 7'b0000110;
			4'hF: out = 7'b0001110;
			default: out = 7'b1111111;
		endcase
	end
endmodule
