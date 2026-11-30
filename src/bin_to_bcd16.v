module bin_to_bcd16 (bin, bcd);

	input [15:0] bin;
	output reg [19:0] bcd; // {ten-thousands, thousands, hundreds, tens, ones}
	integer k;

	always @ (*) begin
		bcd = 20'd0;
		for (k = 15; k >= 0; k = k - 1) begin //ripple combinational circuit
			// add 3 to any digit that is 5 or more, before shifting
			if (bcd[3:0]   >= 4'd5) bcd[3:0]   = bcd[3:0]   + 4'd3;
			if (bcd[7:4]   >= 4'd5) bcd[7:4]   = bcd[7:4]   + 4'd3;
			if (bcd[11:8]  >= 4'd5) bcd[11:8]  = bcd[11:8]  + 4'd3;
			if (bcd[15:12] >= 4'd5) bcd[15:12] = bcd[15:12] + 4'd3;
			if (bcd[19:16] >= 4'd5) bcd[19:16] = bcd[19:16] + 4'd3;
			// shift in the next bit, MSB first
			bcd = {bcd[18:0], bin[k]};
		end
	end

endmodule
