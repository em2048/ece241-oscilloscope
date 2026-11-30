`timescale 1ns / 1ps

module testbench ( );

	parameter CLOCK_PERIOD = 20; //20 ns clock period = CLOCK_50

	reg CLOCK_50, resetn, manual, freeze, SW7;
	reg [1:0] tb, sel;
	reg [11:0] ch0;
	wire tick, crossing, trigd;
	wire [11:0] level, max_l, min_l, rd_data;
	wire [15:0] vpp_mv, freq, value;

	real wave; //used to calculate sine

	initial begin
		CLOCK_50 <= 1'b0;
	end // initial
	always @ (*)
	begin : Clock_Generator
		#((CLOCK_PERIOD) / 2) CLOCK_50 <= ~CLOCK_50;
	end

	// 1 kHz sine, 0 to 3000 codes (3V)
	always @ (negedge CLOCK_50) begin
		//1 kHz sine (T=1ms)
		wave = 1500.0 + 1500.0 * $sin(2.0 * 3.14159265 * 1000.0 * $realtime * 1.0e-9); //scale sine wave to 0-3V (0-15V at front end)
		ch0 <= $rtoi(wave); //real to integer
	end

	col_tick U1 (CLOCK_50, resetn, tb, tick);
	trig_level U2 (manual, sel, max_l, min_l, level);
	edge_detect U3 (CLOCK_50, resetn, tick, ch0, level, crossing);
	capture U4 (CLOCK_50, resetn, tick, ch0, crossing, freeze, 10'd0, rd_data, trigd, max_l, min_l); //max/min now come from capture
	vpp_calc U5 (max_l, min_l, vpp_mv);
	freq_counter U6 (CLOCK_50, resetn, crossing, freeze, freq);

	// shorten freq_counter's 1 s gate to 10 ms (freq = Hz / 100)
	always @ (negedge CLOCK_50)
		if (resetn && (U6.gate == 26'd0)) //hierarchical reference or something, overrides U6
			U6.gate = 26'd49499999; //50k counts instead of 50M for 10 ms limit instead

	// HEX value: SW7 = 1 shows freq, SW7 = 0 shows Vpp in mV
	assign value = SW7 ? freq : vpp_mv;
	always #5000000 SW7 = ~SW7; //flips SW7 every 5 ms

	initial begin
		resetn <= 1'b0;
		tb <= 2'b00;
		manual <= 1'b0;
		sel <= 2'b00;
		freeze <= 1'b0;
		SW7 = 1'b0;

		// Shows col_tick, trig_level, edge_detect, capture, vpp_calc and freq_counter working together
		// on a 1 kHz sine (0-3V)
		//expect Vpp about 15000 mV and freq 10 (1 kHz/100)
		// beforefirst capture finishes, max/min are 0/4095, so Vpp = 0 and the auto level is 2047
		// 0 - 2 ms    0.5 ms/div, auto level
		// 2 - 3 ms    manual level 1200 (sel = 01)
		// 3 - 4 ms    manual level 1800 (sel = 10)
		// 4 - 6 ms    auto level, 1 ms/div (ticks twice as far apart)
		// 6 - 9 ms    5 ms/div --> expect acc to count to 250,000
		// 9 - 20 ms   back to 0.5 ms/div --> testing edge case: goes back to 25000 mod
		// 20 - 25 ms  freeze on: capture stays in HOLD, value holds
		// 25 - 40 ms  freeze off --> note that the waveof
		#40 resetn <= 1'b1;
		#2000000 manual <= 1'b1; sel <= 2'b01;
		#1000000 sel <= 2'b10;
		#1000000 manual <= 1'b0; tb <= 2'b01;
		#2000000 tb <= 2'b11;
		#3000000 tb <= 2'b00;
		#11000000 freeze <= 1'b1;
		#5000000 freeze <= 1'b0;
	end // initial

endmodule
