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
		// square wave: toggle every 0.5 s
		if (test_count == 25'd24999999) begin
			test_count <= 25'd0;
			test_square <= ~test_square;
		end
		else
			test_count <= test_count + 1'b1;

		// sine wave: 64 steps per second, 781250 cycles per step
		if (step_count == 20'd781249) begin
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
