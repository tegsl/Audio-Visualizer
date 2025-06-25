module DE1_SoC (CLOCK_50, CLOCK2_50, FPGA_I2C_SCLK, FPGA_I2C_SDAT,
	AUD_XCK, AUD_DACLRCK, AUD_ADCLRCK, AUD_BCLK, AUD_ADCDAT, AUD_DACDAT,
	VGA_R, VGA_G, VGA_B, VGA_BLANK_N, VGA_CLK, VGA_HS, VGA_SYNC_N, VGA_VS,
	KEY, SW, LEDR, HEX5, HEX4, HEX3, HEX2, HEX1, HEX0);
	
	input CLOCK_50, CLOCK2_50;
	input [3:0] KEY;
	// I2C Audio/Video config interface
	output FPGA_I2C_SCLK;
	inout FPGA_I2C_SDAT;
	// Audio CODEC
	output AUD_XCK;
	input AUD_DACLRCK, AUD_ADCLRCK, AUD_BCLK;
	input AUD_ADCDAT;
	output AUD_DACDAT;
	// VGA
	output [7:0] VGA_R;
	output [7:0] VGA_G;
	output [7:0] VGA_B;
	output VGA_BLANK_N;
	output VGA_CLK;
	output VGA_HS;
	output VGA_SYNC_N;
	output VGA_VS;
	// KEYs, SWs, HEXs
	input [9:0] 	SW;
	output [6:0]	HEX5, HEX4, HEX3, HEX2, HEX1, HEX0;
	output [9:0] 	LEDR;
	
	// Local logic
	// audio
	logic read_ready, write_ready, read, write;
	logic [23:0] readdata_left, readdata_right;
	logic [23:0] writedata_left, writedata_right;
	
	// control signals
	logic resetKEY;	
	logic clearOn; // indicates a clear in progress
	logic startKEY;
	logic subKEY;
	logic addKEY;
	
	logic resetKEY_prev;
	
	logic reset;
	logic play;
	logic screen;
	
	
	always_ff @(posedge CLOCK_50) begin
		// metastability DFFs
		startKEY <= KEY[3];
		resetKEY <= KEY[2];
		subKEY <= KEY[1];
		addKEY <= KEY[0];
		
		// edge trigger reset	
		resetKEY_prev <= resetKEY;
		reset <= resetKEY_prev & ~resetKEY;
	end
	
	// vga / RAM
	logic [9:0] x, x_load, xReset;
	logic [8:0] y, y_load, yReset;
	logic [7:0] r, g, b;
	logic [18:0] wraddressDraw, rdaddress, wraddressReset, loadAddress;
	logic [7:0] cutoff;
	logic [8:0] rgb;
	logic [8:0] loadRGB;
	
	// logic [16:0] meanAmp_short; // comment out if not using meanAmp_short
	logic [23:0] meanAmp, filteredAmp;
	logic [23:0] cutOff_amp, cutOff_SW;
	
	// replaced write with readready for these purposes
	assign read = read_ready & write_ready;
	assign write = read_ready & write_ready;
	
	assign wraddressReset 	= 	xReset + yReset*640;
	assign wraddressDraw 	= 	x_load + y_load*640;
	assign rdaddress 			= 	x + y*640;
	
	logic [639:0] instr;

	assign r = screen ? {rgb[8], 1'b0, rgb[7], 1'b0, rgb[6], 3'b0} : {8{~instr[639-x]}}; // {rgb[8:6], 5'b0};
	assign g = screen ? {rgb[5], 1'b0, rgb[4], 1'b0, rgb[3], 3'b0} : {8{~instr[639-x]}}; // {rgb[5:3], 5'b0};
	assign b = screen ? {rgb[2], 1'b0, rgb[1], 1'b0, rgb[0], 3'b0} : {8{instr[639-x]}}; // {rgb[2:0], 5'b0};

	mainController mainControl (.clk(CLOCK_50), .reset, .startKEY, .clearOn, .subKEY, .addKEY, 
											.play, .screen, .HEX5, .HEX4, .HEX3, .HEX2, .HEX1, .HEX0);
	
	// Takes in audio amplitudes and then plots a new pixel
	findPoints drawer 	(.reset, .play, .clock(CLOCK_50), .newSample(read), .bounce(SW[9]),
								.amplitudeIn(filteredAmp), .cutOff_amp, 
								.x_load, .y_load, .loadRGB);
	
	// Resets the screen to black
	resetScreen resetter (.reset, .xReset, .yReset, .clk(CLOCK_50), .clearOn);
	
	// Write/read pixel values to/from memory
	vgaRAM displayRAM 	(.clock(CLOCK_50), .data(clearOn ? 9'b0 : loadRGB), 
								.rdaddress, .wraddress(clearOn ? wraddressReset : wraddressDraw),
								.wren(1'b1), .q(rgb));
	
	// displays the instruction screen
	loadScreen instrROM	(.address(y), .clock(CLOCK_50), .q(instr));
								
	// assign meanAmp = {meanAmp_short, 8'b0}; // comment out if not using meanAmp_short

	// Assigns the cutOff_amp used by findPoints, based on SW values and running mean amplitude
	assign cutOff_amp = (SW[8] ? meanAmp : cutOff_SW);
	
	genvar i;
	generate 
		for (i = 0; i<8; i++) begin : LEDRAssign
			assign LEDR[i] = meanAmp[i+16];
			assign cutOff_SW[i+16] = SW[i];
			assign cutOff_SW[i+8] = SW[i]; // to make it span highest amplitude when all SW toggled
			assign cutOff_SW[i] = SW[i];
	   end
	endgenerate
		
	
	// parameters: N, DATAWIDTH
	// DATAWIDTH has a max val of 24, shrinking it will loose some data
	// N determines samples being averaged
	// ideally N < 5 for LPF as it will filter all freq above 48,000/(2^N)
	filter #(4, 24) 	lowPassFilt (.reset, .CLOCK_50(CLOCK_50), .writeready(read), 
											.readdata(readdata_left), .writedata_filtered(filteredAmp));
	
	// ideally N is relatively large (it will span time = (2^N)/48,000 seconds)
	filter #(13, 24) runningMean (.reset(reset), .CLOCK_50(CLOCK_50), .writeready(read), 								
											 .readdata(filteredAmp), .writedata_filtered(meanAmp)); // not shortened
											 
											//.readdata(filteredAmp[23:8]), .writedata_filtered(meanAmp_short));
											// comment out if not using meanAmp_short
	
/////////////////////////////////////////////////////////////////////////////////
// Audio CODEC interface. 
//
// The interface consists of the following wires:
// read_ready, write_ready - CODEC ready for read/write operation 
// readdata_left, readdata_right - left and right channel data from the CODEC
// read - send data from the CODEC (both channels)
// writedata_left, writedata_right - left and right channel data to the CODEC
// write - send data to the CODEC (both channels)
// AUD_* - should connect to top-level entity I/O of the same name.
//         These signals go directly to the Audio CODEC
// I2C_* - should connect to top-level entity I/O of the same name.
//         These signals go directly to the Audio/Video Config module
/////////////////////////////////////////////////////////////////////////////////
	clock_generator my_clock_gen(
		// inputs
		CLOCK2_50,
		reset,

		// outputs
		AUD_XCK
	);

	audio_and_video_config cfg(
		// Inputs
		CLOCK_50,
		reset,

		// Bidirectionals
		FPGA_I2C_SDAT,
		FPGA_I2C_SCLK
	);

	audio_codec codec(
		// Inputs
		CLOCK_50,
		reset,

		read,	write,
		writedata_left, writedata_right,

		AUD_ADCDAT,

		// Bidirectionals
		AUD_BCLK,
		AUD_ADCLRCK,
		AUD_DACLRCK,

		// Outputs
		read_ready, write_ready,
		readdata_left, readdata_right,
		AUD_DACDAT
	);
	
	video_driver #(.WIDTH(640), .HEIGHT(480))
		v1 (.CLOCK_50, .reset, .x, .y, .r, .g, .b,
			 .VGA_R, .VGA_G, .VGA_B, .VGA_BLANK_N,
			 .VGA_CLK, .VGA_HS, .VGA_SYNC_N, .VGA_VS);
	
// 	logic [31:0] div_clk;
// 	parameter whichClock = 25; // 0.75 Hz clock
// 	clock_divider cdiv (.clock(CLOCK_50), .Reset(reset), .divided_clocks(div_clk));
// 	// Clock selection; allows for easy switching between simulation and board clocks
// 	logic clkSelect;
// 	// Uncomment ONE of the following two lines depending on intention
// 	//assign clkSelect = CLOCK_50; // for simulation
// 	assign clkSelect = div_clk[whichClock]; // for board
	
endmodule


