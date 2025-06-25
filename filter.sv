module filter #(parameter N = 16, parameter DATAWIDTH = 24) 
	(reset, CLOCK_50, writeready, readdata, writedata_filtered);
	
	input logic					CLOCK_50, reset, writeready;
	input logic 	[(DATAWIDTH-1):0]	readdata;
	output logic 	[(DATAWIDTH-1):0]	writedata_filtered;
	
	// Averages 2**N values, N corresponds to address/sel bits
	
	logic [(DATAWIDTH-1):0] 	regs [2**N - 1:0];
	logic [(DATAWIDTH-1):0] 	Acc, unroundedData, currentData;
	logic [N-1:0] 	address;
	logic				start;	// signal that allows output once buffer is full
	
	assign unroundedData = {{N{readdata[(DATAWIDTH-1)]}}, readdata[(DATAWIDTH-1):N]}; // divide by N**2
	
	assign currentData = (readdata[N-1] == 1) ? unroundedData + 1'b1 : unroundedData;
	
	always_ff @(posedge CLOCK_50) begin
		if (reset) begin
			address <= 0;
			start <= 0;				// buffer is reset / not full/valid
			Acc <= 0;
		end
		else if (writeready) begin
		
			if (address == (2**N - 1)) begin
				address <= 0;
				start <= 1;			// all buffer values are now valid/full, can output sound
			end
			else	
				address <= address + 1'b1;
			
			if (start) 
				Acc <= Acc + currentData + regs[address];
			else 
				Acc <= Acc + currentData;
			
			regs[address] <= currentData * -1;
		end
	end


	assign writedata_filtered = (start ? Acc : 1'b0);
	
endmodule

