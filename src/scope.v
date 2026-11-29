// Milestone 2: reading input from the ADC module + DC measuring mode (scrolling graph)

module scope (CLOCK_50, KEY, LEDR, SW, HEX0, HEX1, HEX2, HEX3, ADC_SCLK, ADC_CS_N, ADC_DOUT, ADC_DIN,VGA_R, VGA_G, VGA_B,VGA_HS, VGA_VS, VGA_BLANK_N, VGA_SYNC_N, VGA_CLK);
	
	input CLOCK_50;
	input [1:0] KEY;
	input [1:0] SW;
	
	output [0:0] LEDR;
	output [6:0] HEX0, HEX1, HEX2, HEX3;
	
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
	
	assign reset = ~KEY[0]; // active high reset for the ADC
	
	// SW[0] selects DC measuring mode, LEDR[0] shows that the mode is active
	assign dc_mode = SW[0];
	assign LEDR[0] = dc_mode;
	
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

	hex_decoder u1 (bcd[3:0],   HEX0); // ones
	hex_decoder u2 (bcd[7:4],   HEX1); // tens
	hex_decoder u3 (bcd[11:8],  HEX2); // hundreds
	hex_decoder u4 (bcd[15:12], HEX3); // thousands
	
	// scrolling voltage graph, only active in DC mode
	dc_graph g1 (CLOCK_50, KEY[0], dc_mode, ch0, vga_x, vga_y, vga_color, vga_write);
	
	vga_adapter VGA (
		.resetn(KEY[0]),
		.clock(CLOCK_50),
		.color(vga_color),
		.x(vga_x),
		.y(vga_y),
		.write(vga_write),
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
		defparam VGA.BACKGROUND_IMAGE = "mif/background.mif"; // custom 640x480 3-bit .mif (307200 words)
	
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

	// clock cycles steps time window shown = 600 * SHIFT_TICKS / 50 MHz is 10ms per step
	
	parameter SHIFT_TICKS = 24'd500000;

	localparam MARGIN = 10'd40; // columns 0, 39 hold the voltage labels, graph columns are x = 40, 639

	input clock, resetn, enable;
	input [11:0] sample;
	output reg [9:0] x;
	output reg [8:0] y;
	output reg [2:0] color;
	output reg write;

	reg [8:0] hist [0:599]; // hist[0] = oldest (left), hist[599] = newest (right)
	reg [9:0] gx;           // pixel currently being drawn (x,y) = (gx, gy)
	reg [8:0] gy;
	reg [23:0] timer;
	reg shift_pending;
	integer k;

	// map the 12 bit sample to get a range of 0-479
	wire [15:0] scaled = sample * 4'd15;		// 480 = 4096 *15/2^7 (same as shift btw)
	wire [8:0] new_y = 9'd479 - (scaled >> 7);      // Flip so larger voltage is higher on the screen


	// Is it a trace pixel?
	
	// trace this column's sample and the one to its left, joined by a vertical segment (to account for sudden jumps)
	wire [9:0] i = gx - MARGIN;                     // history index of this column
	wire [8:0] cur_y = hist[i];
	wire [8:0] p_y = (i == 10'd0) ? cur_y : hist[i - 10'd1]; // check if its the left most col
	wire [8:0] lo = (p_y < cur_y) ? p_y : cur_y;
	wire [8:0] hi = (p_y < cur_y) ? cur_y : p_y;
	wire in_span = (gx >= MARGIN) && (gy >= lo) && (gy <= hi); // Connect the two points



	// Is it a gridline pixel?
	// (rows for 1V 2V 3V 4V = 479 - (mV * 15 / 128) = 362, 245, 128, 11)
	
	wire is_grid = (gy == 9'd362) || (gy == 9'd245) || (gy == 9'd128) || (gy == 9'd11);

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
		if (gy >= 9'd352 && gy <= 9'd371) begin label_digit = 3'd1; label_row = (gy - 9'd352) >> 2; end // bottom label 
		else if (gy >= 9'd235 && gy <= 9'd254) begin label_digit = 3'd2; label_row = (gy - 9'd235) >> 2; end 
		else if (gy >= 9'd118 && gy <= 9'd137) begin label_digit = 3'd3; label_row = (gy - 9'd118) >> 2; end
		else if (gy >= 9'd1 && gy <= 9'd20) begin label_digit = 3'd4; label_row = (gy - 9'd1) >> 2; end // top label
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
	wire [4:0] idx_d = label_row * 3 + ((gx - 10'd4) >> 2); // digit occupies x 4-15
	wire [4:0] idx_v = label_row * 3 + ((gx - 10'd20) >> 2); // V occupies x 20-31

	
	reg label_pix;
	
	// if gx is at a label spot, loop through the digit pattern found above
	always @ (*) begin
		label_pix = 1'b0;
		if (label_here) begin
			if (gx >= 10'd4 && gx <= 10'd15) label_pix = digit_pat[14 - idx_d];
			else if (gx >= 10'd20 && gx <= 10'd31) label_pix = v_pat[14 - idx_v];
		end
	end

	// this basically makes priority for margin labels W, then trace G, then gridlines B, then blank
	wire [2:0] pix_color = (gx < MARGIN) ? (label_pix ? 3'b111 : 3'b000) : in_span ? 3'b010 : is_grid ? 3'b001 : 3'b000;

	// copy of the background image, so the graph can redraw it behind the trace
	(* ram_init_file = "mif/background.mif" *) reg [2:0] bg [0:307199];

	wire [18:0] bg_addr = gy * 19'd640 + gx;

	// first pipeline stage, lines up with the 1 cycle memory read
	reg [2:0] bg_q, fg_q;
	reg [9:0] x_q;
	reg [8:0] y_q;
	reg write_q;

	always @ (posedge clock) begin
		bg_q <= bg[bg_addr];
	end

	always @ (posedge clock) begin
		if (!resetn) begin
			for (k = 0; k < 600; k = k + 1)
				hist[k] <= 9'd479; // start flat at 0 V
			gx <= 10'd0;
			gy <= 9'd0;
			timer <= 24'd0;
			shift_pending <= 1'b0;
			write_q <= 1'b0;
			write <= 1'b0;
		end
		else begin
			// stage 1: line up with the memory read
			x_q <= gx;
			y_q <= gy;
			fg_q <= pix_color;
			write_q <= enable;

			// stage 2: registered outputs to the VGA adapter
			// black in fg_q means "show the background"
			x <= x_q;
			y <= y_q;
			color <= (fg_q != 3'b000) ? fg_q : bg_q;
			write <= write_q;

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
							for (k = 0; k < 599; k = k + 1)
								hist[k] <= hist[k + 1];
							hist[599] <= new_y;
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
