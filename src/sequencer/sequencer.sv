module sequencer #(
  parameter BIT_DEPTH = 16
) (
	input  logic        clk,
	input  logic        reset,
	input  logic        clk_trig, //acts as the metronome which dictates length of a 16th note
  //fifo write interface
	output logic        trig_a,
	output logic        trig_r,
  output logic                 fifo_wr_en,
  output logic [BIT_DEPTH-1:0] fifo_wr_data,
  input  logic                 fifo_full
);

	logic [10:0] step_index;
	logic       trig_prev;
	logic [15:0] frequency, frequency_out;
	logic [6:0] duration_cnt;

	// 16-step C major melody (equal temperament, A4 = 440 Hz), loops back to C4.
	// wavetable_synth adds {rd_data, 2'b00} (= 4 * rd_data) to its phase increment,
	// so each value is the target phase increment divided by 4:
	//   phase_inc = f * 2^24 / 46875 Hz ; value = round(phase_inc / 4)
	// The oscillator being sequenced should use DEFAULT_PHASE_INC = 0.
	//Format 16 bit value
	// {sign, int[2:0], frac[9:0], 0, 0}
	// calculation for note value
	// D is 2 semitones above C so 2/12 * 2^10 = 170.6667  = 0x0AB
	// Note key below:
	// shift all of the values by 2 bits to account for lowest two bits being unused
	// 1.0:  C4  = 0x000 << 2  = 0x0000
	// 1.1:  C4# = 0x055 << 2  = 0x0154
	// 1.2:  D4  = 0x0AB << 2  = 0x02AC
	// 1.3:  D4# = 0x100 << 2  = 0x0400
	// 1.4:  E4  = 0x155 << 2  = 0x0554
	// 1.5:  F4  = 0x1AA << 2  = 0x06A8
	// 1.6:  F4# = 0x1FF << 2  = 0x07FC
	// 1.7:  G4  = 0x255 << 2  = 0x0954
	// 1.8:  G4# = 0x2AA << 2  = 0x0AA8
	// 1.9:  A4  = 0x2FF << 2  = 0x0BFC
	// 1.10: A4# = 0x355 << 2  = 0x0D54
	// 1.11: B4  = 0x3AA << 2  = 0x0EA8
	// 2.0:  C5  = 0x1000      = 0x1000

// playing  fugue. no. 2 in 3 voices in C minor
// each step is 1/32 note
	function automatic logic [15:0] frequency_at(input logic [9:0] index);
		case (index)
			10'd0:   frequency_at = 16'h2000;  // C6
			10'd4:   frequency_at = 16'h2954;  // G6
			10'd6:   frequency_at = 16'h27FC;  // F#6
			10'd8:   frequency_at = 16'h2954;  // G6
			10'd12:  frequency_at = 16'h22AC;  // D6 
			10'd16:  frequency_at = 16'h2400;  // Eb6 
			10'd28:  frequency_at = 16'h2554;  // E6
			// second measure begins
			10'd32:  frequency_at = 16'h26A8;  
			10'd36:  frequency_at = 16'h26A8;  
			10'd38:  frequency_at = 16'h2554;  
			10'd40:  frequency_at = 16'h26A8;  
			10'd44:  frequency_at = 16'h2000;  
			10'd48:  frequency_at = 16'h22AC;  
			10'd60:  frequency_at = 16'h22AC;  
			// third measure begins
			10'd64:  frequency_at = 16'h2400;  
			10'd68:  frequency_at = 16'h2400;  
			10'd70:  frequency_at = 16'h22AC;  
			10'd72:  frequency_at = 16'h2400;  
			10'd76:  frequency_at = 16'h1D54;  
			10'd80:  frequency_at = 16'h2000;  
			10'd84:  frequency_at = 16'h2400;  
			10'd86:  frequency_at = 16'h22AC;  
			10'd88:  frequency_at = 16'h2400;  
			10'd92:  frequency_at = 16'h26A8;  
			// fourth measure begins
			10'd96:  frequency_at = 16'h1D54;  
			10'd100: frequency_at = 16'h2400;  
			10'd102: frequency_at = 16'h22AC;  
			10'd104: frequency_at = 16'h2400;  
			10'd108: frequency_at = 16'h26A8;  
			10'd112: frequency_at = 16'h1AA8;  
			10'd114: frequency_at = 16'h1D54;  
			10'd116: frequency_at = 16'h2000;  
			10'd124: frequency_at = 16'h1D54;  
			10'd126: frequency_at = 16'h1AA8;  
			default: ;
		endcase
	endfunction

	//max duration is 2^7 - 1 (127) 16th notes (or 8 measures in 4/4 time)
	function automatic logic [6:0] duration_at(input logic [9:0] index);
		case (index)
			10'd0:   duration_at = 7'd3;  // C6
			10'd4:   duration_at = 7'd1;  // G6
			10'd6:   duration_at = 7'd1;  // F#6
			10'd8:   duration_at = 7'd3;  // G6
			10'd12:  duration_at = 7'd3;  // D6 
			10'd16:  duration_at = 7'd7;  // Eb6 
			10'd28:  duration_at = 7'd3;  // E6
			// second measure begins
			10'd32:  duration_at = 7'd3;  
			10'd36:  duration_at = 7'd1;  
			10'd38:  duration_at = 7'd1;  
			10'd40:  duration_at = 7'd3;  
			10'd44:  duration_at = 7'd3;  
			10'd48:  duration_at = 7'd7;  
			10'd60:  duration_at = 7'd3;  
			// third measure begins
			10'd64:  duration_at = 7'd3;  
			10'd68:  duration_at = 7'd1;  
			10'd70:  duration_at = 7'd1;  
			10'd72:  duration_at = 7'd3;  
			10'd76:  duration_at = 7'd3;  
			10'd80:  duration_at = 7'd3;  
			10'd84:  duration_at = 7'd1;  
			10'd86:  duration_at = 7'd1;  
			10'd88:  duration_at = 7'd3;  
			10'd92:  duration_at = 7'd3;  
			// fourth measure begins
			10'd96:  duration_at = 7'd3;  
			10'd100: duration_at = 7'd1;  
			10'd102: duration_at = 7'd1;  
			10'd104: duration_at = 7'd3;  
			10'd108: duration_at = 7'd3;  
			10'd112: duration_at = 7'd1;  
			10'd114: duration_at = 7'd1;  
			10'd116: duration_at = 7'd7;  
			10'd124: duration_at = 7'd1;  
			10'd126: duration_at = 7'd1;  
			default: duration_at = 7'd0;
		endcase
	endfunction

	always_ff @(posedge clk) begin
		if (reset) begin
			step_index <= 10'd0;
			trig_prev  <= 1'b0;
			frequency  <= frequency_at(10'd0);
			trig_a     <= 1'b0;
			trig_r     <= 1'b0;
			duration_cnt <= 7'd0;
		end else begin
			trig_prev <= clk_trig;
      //RE detect trig
			trig_a <= 1'b0;
			trig_r <= 1'b0;

			if (clk_trig && !trig_prev) begin
				if (step_index < 10'd128) begin
					step_index <= step_index + 10'd1;
				end else begin
					step_index <= 10'd0;
				end
				if (duration_at(step_index) != 7'd0) begin
					trig_a <= 1'b1;
					frequency_out <= frequency_at(step_index);
					duration_cnt <= duration_at(step_index);
				end else begin
					trig_a <= 1'b0;
				end

        //Logic related to release trigger generation
				if ($unsigned(duration_cnt) > 7'd0) begin
					if (duration_cnt == 7'd1) begin
						trig_r <= 1'b1;
					end
					duration_cnt <= duration_cnt - 7'd1;
				end else begin
					trig_r <= 1'b0;
				end
			end
		end
	end

  //fifo write logic
  always_ff @(posedge clk) begin
    if (reset) begin
      fifo_wr_en   <= 1'b0;
      fifo_wr_data <= 16'd0;
    end else begin
      fifo_wr_en   <= 1'b0;
      if (!fifo_full) begin
          fifo_wr_en   <= 1'b1;
          fifo_wr_data <= frequency_out;
      end
    end
  end

endmodule
