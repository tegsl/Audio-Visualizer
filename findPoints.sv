module findPoints (reset, play, clock, newSample, bounce, amplitudeIn, cutOff_amp, x_load, y_load, loadRGB);
	input logic 	clock, play, reset, newSample, bounce;
	input logic		[23:0] cutOff_amp;
	input logic		[23:0] amplitudeIn;
	output logic	[9:0] x_load;
	output logic 	[8:0] y_load;
	output logic 	[8:0] loadRGB;
	
	logic [10:0] sampleCount;
	
	logic [23:0] prev_val;
	// always possibly to do stuff with direction
	
	// bounce mode activated
	logic 		reverseX, reverseY;
	
	always_ff @(posedge clock) begin
		if (reset) begin
			prev_val = amplitudeIn;
			x_load = 320;
			y_load = 240;
			sampleCount = 11'd999;
			reverseX = 0;
			reverseY = 0;
			loadRGB = 1'b0;
		end
		else if (newSample & play) begin
			sampleCount = sampleCount + 1'b1;
			
			if (sampleCount > 5) begin // default 5, set to skip a given amount of samples
				sampleCount = 10'd0;
				loadRGB = loadRGB + 1'b1;
				// each of the 4 cases for different behavior based on amplitudes
				if ((amplitudeIn[23] == cutOff_amp[23]) ? (amplitudeIn > cutOff_amp) : (amplitudeIn < cutOff_amp)) begin
					if (amplitudeIn > prev_val) begin
						if (bounce) reverseX = (((x_load == 639) | (x_load == 0)) ? ~reverseX : reverseX);
						x_load = (reverseX ? ((x_load == 639) ? 10'd0 : x_load + 1'b1) : ((x_load == 0) ? 10'd639 : x_load - 1'b1));
					end
					else begin
						if (bounce) reverseY = (((y_load == 479) | (y_load == 0)) ? ~reverseY : reverseY);
						y_load = (reverseY ? ((y_load == 0) ? 9'd479 : y_load - 1'b1) : ((y_load == 479) ? 9'd0 : y_load + 1'b1));
					end
				end
				else begin
					if (amplitudeIn > prev_val) begin
						if (bounce) reverseY = (((y_load == 479) | (y_load == 0)) ? ~reverseY : reverseY);
						y_load = (reverseY ? ((y_load == 479) ? 9'd0 : y_load + 1'b1) : ((y_load == 0) ? 9'd479 : y_load - 1'b1));
					end
					else begin
						if (bounce) reverseX = (((x_load == 639) | (x_load == 0)) ? ~reverseX : reverseX);
						x_load = (reverseX ? ((x_load == 0) ? 10'd639 : x_load - 1'b1) : ((x_load == 639) ? 10'd0 : x_load + 1'b1));
					end
				end
				
				prev_val = amplitudeIn;
			end
		end
	end
	
endmodule

module findPoints_tb ();
	logic 	clock, play, reset, newSample, bounce;
	logic		[23:0] cutOff_amp;
	logic		[23:0] amplitudeIn;
	logic		[9:0] x_load;
	logic 	[8:0] y_load;
	logic 	[8:0] loadRGB;
	
	findPoints dut (.*);
	
	logic clk;
	
	// Set up a simulated clock.
	parameter CLOCK_PERIOD=100;
	initial begin
		clk <= 0;
		forever #(CLOCK_PERIOD/2) clk <= ~clk; // Forever toggle the clock
	end
	
	assign clock = clk;
	
	int i;
	
	initial begin
		reset = 1;		@(posedge clk);
		reset = 0;		
		play = 1;
		bounce = 0;
		for (i = 0; i<2; i++) begin
			cutOff_amp = i ? 0 : 24'b0100_00000_00000_00000_00000;
			newSample = 1;
			amplitudeIn = 0;					@(posedge clk);
			amplitudeIn = 1;					@(posedge clk);
			amplitudeIn = 2;					@(posedge clk);
			amplitudeIn = 1;					@(posedge clk);
			amplitudeIn = 0;					@(posedge clk);
			amplitudeIn = -1;					@(posedge clk);
			amplitudeIn = -2;					@(posedge clk);
			amplitudeIn = -1;					@(posedge clk);
			newSample = 0;
			amplitudeIn = 0;					@(posedge clk);
			// repeat(2)
		end
		
		$stop;
	end
endmodule