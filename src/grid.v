// job: given x,y output the correct color for lines and borders
module grid (x, y, color);

	input [9:0] x;
	input [8:0] y;
	output [2:0] color;

	wire vline, hline, dot, border;

	assign vline = (x == 10'd60) | (x == 10'd112) | (x == 10'd164) | (x == 10'd216) |
		(x == 10'd268) | (x == 10'd320) | (x == 10'd372) | (x == 10'd424) |
		(x == 10'd476) | (x == 10'd528) | (x == 10'd580);

	assign hline = (y == 9'd66) | (y == 9'd124) | (y == 9'd182) | (y == 9'd240) |
		(y == 9'd298) | (y == 9'd356) | (y == 9'd414);

	assign dot = (vline & (y[1:0] == 2'd0)) | (hline & (x[1:0] == 2'd0));

	assign border = (x == 10'd8) | (y == 9'd8); // right/bottom border is in the .mif, but left gets overwritten

	assign color = (border | dot) ? 3'b111 : 3'b000; //white or black

endmodule
