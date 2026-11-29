// Converts a 16-bit binary value to 5 BCD digits (double dabble: add 3 to any digit >= 5, then shift left)
// digits only changes once a conversion is finished (18 clocks each)

module bin2bcd (clk, resetn, value, digits);

	input clk, resetn;
	input [15:0] value;
	output reg [19:0] digits; // {ten-thousands, thousands, hundreds, tens, ones}

	parameter LOAD = 2'd0, SHIFT = 2'd1, OUTPUT = 2'd2;

	reg [1:0] state;
	reg [15:0] bin; // copy of value, shifted out from the top
	reg [19:0] bcd; // digits being built
	reg [3:0] i;    // shift count 0-15

	wire [19:0] adj; // bcd with 3 added to every digit >= 5

	assign adj[3:0] = (bcd[3:0] >= 4'd5) ? bcd[3:0] + 4'd3 : bcd[3:0];
	assign adj[7:4] = (bcd[7:4] >= 4'd5) ? bcd[7:4] + 4'd3 : bcd[7:4];
	assign adj[11:8] = (bcd[11:8] >= 4'd5) ? bcd[11:8] + 4'd3 : bcd[11:8];
	assign adj[15:12] = (bcd[15:12] >= 4'd5) ? bcd[15:12] + 4'd3 : bcd[15:12];
	assign adj[19:16] = (bcd[19:16] >= 4'd5) ? bcd[19:16] + 4'd3 : bcd[19:16];

	always @ (posedge clk) begin
		if (!resetn) begin
			state <= LOAD;
			bin <= 16'd0;
			bcd <= 20'd0;
			i <= 4'd0;
			digits <= 20'd0;
		end
		else begin
			case (state)
				LOAD: begin
					bin <= value;
					bcd <= 20'd0;
					i <= 4'd0;
					state <= SHIFT;
				end
				SHIFT: begin
					bcd <= {adj[18:0], bin[15]}; // adjust, shift left, bring in the next bit
					bin <= {bin[14:0], 1'b0};
					if (i == 4'd15)
						state <= OUTPUT;
					else
						i <= i + 4'd1;
				end
				OUTPUT: begin
					digits <= bcd;
					state <= LOAD;
				end
				default: state <= LOAD;
			endcase
		end
	end

endmodule
