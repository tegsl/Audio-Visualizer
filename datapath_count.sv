module datapath_count (clk, subKEY, addKEY, countDown, resetCount, modifyCount, 
								hexDisplay,	countZero, HEX5, HEX4, HEX3, HEX2, HEX1, HEX0);
	input logic				clk;
	input logic				subKEY, addKEY;
	input logic				countDown, resetCount, modifyCount;
	input logic [1:0]		hexDisplay;
	output logic			countZero;
	output logic [6:0]	HEX5, HEX4, HEX3, HEX2, HEX1, HEX0;
	
	logic	[5:0]		count;
	logic [25:0]	quickCount;
	logic				prev_subKEY, prev_addKEY;
	logic 			subCount, addCount;
	
	always_ff @(posedge clk) begin
		
		// sub
		prev_subKEY <= subKEY;
		subCount <= prev_subKEY & ~ subKEY;
		// add
		prev_addKEY <= addKEY;
		addCount <= prev_addKEY & ~ addKEY;
		
		if (resetCount) count <= 6'b0;
		else if (modifyCount) begin
			quickCount <= 26'd50_000_000;
			if (subCount)
				count <= count - 1'b1;
			else if (addCount)
				count <= count + 1'b1;
		end
		else if (countDown) begin
			if (quickCount == 1'd0) begin
				quickCount <= 26'd50_000_000;
				count <= count - 1'b1;
			end
			else
				quickCount <= quickCount - 1'b1;
		end
	end
	
	// assigns status signal
	assign countZero = (count == 0);
	
	//  Hex displays
	logic [6:0] HEX1_time, HEX0_time;
	
	seg7 tens (.hex(count/10), .leds(HEX1_time));
   seg7 ones (.hex(count%10), .leds(HEX0_time));
	
	assign HEX5 = hexDisplay[0] ? 7'b0001100 : (hexDisplay[1] ? 7'b0010010 : 7'b1111111); // P or (S or __)
	assign HEX4 = hexDisplay[0] ? 7'b0101111 : (hexDisplay[1] ? 7'b0000110 : 7'b1111111); // r or (E or __)
	assign HEX3 = hexDisplay[0] ? 7'b0000110 : (hexDisplay[1] ? 7'b0000111 : 7'b1111111); // E or (t or __)
	assign HEX2 = hexDisplay[0] ? 7'b0010010 : 7'b1111111; // S or ___
	assign HEX1 = hexDisplay[0] ? 7'b0010010 : HEX1_time;	// S or Time
	assign HEX0 = hexDisplay[0] ? 7'b0110000 : HEX0_time; // 3 or Time
	
endmodule
