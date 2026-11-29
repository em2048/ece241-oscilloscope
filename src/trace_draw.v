// draws on the grid area column by column
//area is x = 8..631, y = 8..471 
// The right and bottom border (x = 632, y = 472) come from the background .mif and are never written,
// the left and top border (x = 8, y = 8) are redrawn solid white by grid.v.
// each sample is joined to the previous column's with a vertical line
// pulses draw_done when the area is finished
// Vertical scale - 5 V/div = 58 px per 1000 codes(5V/5V = 1V), trace centred on y = 240 at mid = (max + min) / 2

module trace_draw (clk, resetn, done, rd_data, mid, rd_col, x, y, color, write, draw_done);

	input clk, resetn, done;
	input [11:0] rd_data, mid;
	output [9:0] rd_col;
	output [9:0] x;
	output [8:0] y;
	output [2:0] color;
	output write, draw_done;

	parameter IDLE = 3'd0, FETCH = 3'd1, CALC = 3'd2, SWEEP = 3'd3, NEXT = 3'd4, DONE = 3'd5;

	reg [2:0] state;
	reg [9:0] xx;// column being drawn (8-631)
	reg [8:0] yy;// row being written (8-471)
	reg [8:0] ny, prev_y; //cur row, prev row
	reg [8:0] top, bot;
	reg drew;

	wire signed [12:0] diff;
	wire signed [20:0] prod, row, crow;
	wire [8:0] y_new;
	wire [2:0] grid_color;
	wire in_span;

	// row = (rd_data - mid) x 119 / 2048 = 0.058 rows per code (58 px per 1000 codes), clamped inside the border
	assign diff = $signed({1'b0, rd_data}) - $signed({1'b0, mid});
	assign prod = diff * 8'sd119;
	assign row = prod >>> 11;
	assign crow = (row > 21'sd231) ? 21'sd231 : ((row < -21'sd231) ? -21'sd231 : row);
	assign y_new = 9'd240 - crow[8:0]; // higher voltage = higher on screen; 240 +- 231 = 9..471

	assign rd_col = xx - 10'd8; // capture columns 0-623

	always @ (posedge clk) begin
		if (!resetn) begin
			state <= IDLE;
			xx <= 10'd8;
			yy <= 9'd8;
			ny <= 9'd240;
			prev_y <= 9'd240;
			top <= 9'd0;
			bot <= 9'd0;
			drew <= 1'b0;
		end
		else begin
			if (!done)
				drew <= 1'b0; // capture moved on, so the next one can be drawn
			case (state)
				IDLE: begin
					xx <= 10'd8;
					yy <= 9'd8;
					if (done & ~drew)
						state <= FETCH;
				end
				FETCH: state <= CALC; // sample_ram reads rd_col's slot on this clock
				CALC: begin
					ny <= y_new;
					if (xx == 10'd8) begin // first column: nothing to join to
						top <= y_new;
						bot <= y_new;
					end
					else begin
						top <= (y_new < prev_y) ? y_new : prev_y;
						bot <= (y_new < prev_y) ? prev_y : y_new;
					end
					yy <= 9'd8;
					state <= SWEEP;
				end
				SWEEP: begin // one pixel per clock, top to bottom
					if (yy == 9'd471)
						state <= NEXT;
					else
						yy <= yy + 9'd1;
				end
				NEXT: begin
					prev_y <= ny;
					if (xx == 10'd631)
						state <= DONE;
					else begin
						xx <= xx + 10'd1;
						state <= FETCH;
					end
				end
				DONE: begin
					drew <= 1'b1;
					state <= IDLE;
				end
				default: state <= IDLE;
			endcase
		end
	end

	grid gr (xx, yy, grid_color);

	assign in_span = (yy >= top) & (yy <= bot);
	assign color = in_span ? 3'b010 : grid_color; // green trace over the grid
	assign x = xx;
	assign y = yy;
	assign write = (state == SWEEP);
	assign draw_done = (state == DONE);

endmodule
