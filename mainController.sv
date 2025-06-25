module mainController (clk, reset, startKEY, clearOn, subKEY, addKEY,
						play, screen, HEX5, HEX4, HEX3, HEX2, HEX1, HEX0);
	input logic				clk, reset, startKEY, clearOn;
	input logic				subKEY, addKEY;
	output logic			play, screen;
	output logic	[6:0] 	HEX5, HEX4, HEX3, HEX2, HEX1, HEX0;
	
	logic 			prev_startKEY, start;
		
	// control signals
	logic [1: 0]	hexDisplay;
	logic				resetCount;
	logic				modifyCount;
	logic				countDown;
	
	// status signal
	logic				countZero; 
	

	enum {S_load, S_idle, S_cont, S_tik} ps, ns;
	
	always_comb begin
		case (ps)
				S_load:		ns = clearOn ? S_load : S_idle;
				S_idle:		ns = start ? (countZero ? S_cont : S_tik) : S_idle;
				S_cont:		ns = start ? S_idle : S_cont;
				S_tik:		ns = countZero ? S_idle : (start ? S_idle : S_tik);
		endcase
	end
	
	always_ff @(posedge clk) begin
		if (reset)
			ps <= S_load;
		else
			ps <= ns;		
		
		// start
		prev_startKEY <= startKEY;
		start <= prev_startKEY & ~startKEY;
		
		// moore outputs for screen control signal
		if (ps == S_load)begin
			screen <= 1'b0;
		end
		else if (ps == S_cont) begin
			screen <= 1'b1;
		end
		else if (ps == S_tik) begin
			screen <= 1'b1;
		end
	end
	
	// plays only when in an active (tik or continuous) state
	assign play =  (ps == S_tik) | (ps == S_cont);
	
	// hexDisplay control signal
	// 2'b00 - displays count for countdown
	// 2'b01 - displays the key to press to exit continuous draw
	// 2'b10 - displays the set count message
	assign hexDisplay[0] = (ps == S_cont);
	assign hexDisplay[1] = (ps == S_idle);
	
	// control signals for count datapath
	assign modifyCount	= ps == S_idle;
	assign resetCount 	= ps == S_load;
	assign countDown		= ps == S_tik;
	
	// count datapath
	datapath_count count_Datapath (clk, subKEY, addKEY, countDown, resetCount, modifyCount, 
												hexDisplay,	countZero, HEX5, HEX4, HEX3, HEX2, HEX1, HEX0);
	
endmodule

module mainController_tb ();
	logic				clk, reset, startKEY, clearOn;
	logic				subKEY, addKEY;
	logic				play, screen;
	logic	[6:0] 	HEX5, HEX4, HEX3, HEX2, HEX1, HEX0;
	
	mainController dut (.*);
	
	// Set up a simulated clock.
	parameter CLOCK_PERIOD=100;
	initial begin
		clk <= 0;
		forever #(CLOCK_PERIOD/2) clk <= ~clk; // Forever toggle the clock
	end
	
	int i;
	
	initial begin
		clearOn = 0;
		reset = 0; 								@(posedge clk);
		reset = 1; 								@(posedge clk);
		reset = 0; 								@(posedge clk);
							startKEY = 0;		@(posedge clk);
							startKEY = 1;		@(posedge clk);
							startKEY = 0;		@(posedge clk);
								repeat(5)		@(posedge clk);
								
		for (i = 0; i < 3; i++) begin
			addKEY = 0;							@(posedge clk);
			addKEY = 1;							@(posedge clk);
		end
		
							startKEY = 1;		@(posedge clk);
							startKEY = 0;		@(posedge clk);

								repeat(5)		@(posedge clk);
		
		for (i = 0; i < 5; i++) begin
			addKEY = 0;							@(posedge clk);
			addKEY = 1;							@(posedge clk);
		end
		
		for (i = 0; i < 3; i++) begin
			subKEY = 0;							@(posedge clk);
			subKEY = 1;							@(posedge clk);
		end
		
							startKEY = 1;		@(posedge clk);
							startKEY = 0;		@(posedge clk);
								repeat(4)		@(posedge clk);
								
		for (i = 0; i < 3; i++) begin
			subKEY = 0;							@(posedge clk);
			subKEY = 1;							@(posedge clk);
		end
								
		reset = 0; 								@(posedge clk);
		reset = 1; 	clearOn = 1;				@(posedge clk);
		reset = 0; 			repeat(2)		@(posedge clk);
		$stop;
	end
endmodule
