module resetScreen (reset, xReset, yReset, clk, clearOn);
	input logic reset, clk;
	output logic [9:0] xReset;
	output logic [8:0] yReset;
	output logic clearOn;
	
	logic [9:0] counterX;
	logic [8:0] counterY;
	
	always_ff @(posedge clk) begin
      if (reset & ~clearOn) begin
			counterX <= 10'b0;
			counterY <= 9'b0;
			clearOn <= 1'b1;
		end
		else if (clearOn) begin
			if (counterX == 639 & counterY == 479) begin
			    if (~reset)
				    clearOn <= 1'b0;
			end
			else if (counterX  == 639) begin
				counterY <= counterY + 9'b1;
				counterX <= 10'b0;
			end
			else counterX <= counterX + 10'b1;
		end
		else begin
			clearOn <= 1'b0;
			counterX <= 10'b0;
			counterY <= 9'b0;
		end
	end
	
	assign xReset = counterX;
	assign yReset = counterY;
	
endmodule
	
module resetScreen_tb ();
	logic reset, clk;
	logic [9:0] xReset;
	logic [8:0] yReset;
	logic clearOn;
	
	resetScreen dut (.*);
	
	// Set up a simulated clock.
	parameter CLOCK_PERIOD=100;
	initial begin
		clk <= 0;
		forever #(CLOCK_PERIOD/2) clk <= ~clk; // Forever toggle the clock
	end
	
	initial begin
		reset = 0; 								@(posedge clk);
		reset = 1; 								@(posedge clk);
		reset = 0; 				repeat(3)	@(posedge clk);
		reset = 1; 								@(posedge clk);
		reset = 0; 								@(posedge clk);
		repeat(50)		@(posedge clk);

		$stop;
	end
endmodule
