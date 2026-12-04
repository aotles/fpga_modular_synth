/*
  This file implements a Direct Digital Synthesis (DDS) module in HDL.
  The phase accumulator advances the table address by a fraction of a step each sample.
  The full table plays back at the desired frequency, not the sample rate divided by the table depth.
  The phase increment can be adjusted to change the output frequency.
  See for explanation of DDS concept: https://www.digikey.com/en/articles/the-basics-of-direct-digital-synthesizers-ddss
*/
// Simple wave table oscillator: reads samples from a ROM and pushes each into a FIFO
import wavetable_pkg::*;

module dds #(
    parameter int BIT_DEPTH   = wavetable_pkg::BIT_DEPTH,
    parameter int TABLE_SIZE  = wavetable_pkg::TABLE_SIZE,
    parameter int WAVE_SIZE   = wavetable_pkg::WAVE_SIZE,
    parameter int FRAC_LUT_WIDTH   = wavetable_pkg::FRAC_LUT_WIDTH,
    parameter int PHASE_W     = 24,
    parameter logic [PHASE_W-1:0] DEFAULT_PHASE_INC = 24'd157482
    //how this is calculated: DEFAULT_PHASE_INC = (FREQ_HZ * 2^PHASE_W) / SAMPLE_RATE
) (
    input  logic clk,
    input  logic rst_n,

    input  logic fs_pls, //46.875 kHz sampling pulse
    input  logic [PHASE_W-1:0] multiplier_i,
    input  logic               mult_valid_i,
    input  logic [PHASE_W-1:0] base_mult_i,
    input  logic               base_mult_valid_i,

    // fifo output signals
    output logic                 wr_en,
    input  logic                 fifo_full,
    output logic [BIT_DEPTH-1:0] wr_data          
);

    localparam int ADDR_W = $clog2(TABLE_SIZE);
    localparam int WAVE_W = $clog2(WAVE_SIZE);
    localparam logic [PHASE_W-1:0] MAX_PHASE_INC = 24'd8388429;
    //todo make this an iput signal but for now, lock the phase increment to make a 440Hz tone
    //localparam int PHASE_INC = 24'd157482;
    

    // phase accumulator (DDS): advances the table address by a fraction of a
    // step each sample so the full table plays back at FREQ_HZ, not SAMPLE_RATE/DEPTH
    // this is accomplished by having the phase accumulator be 24 bits and truncate down to the table address width (8 bits)

    logic freq_enc_up_latch, freq_enc_press_latch, freq_enc_down_latch;
    logic [PHASE_W-1:0]   phase_acc;
    logic [PHASE_W-1:0]   base_phase_inc;
    logic                 base_phase_inc_update;
    logic                 base_phase_mult_valid;
    logic [PHASE_W*2-1:0] mult_x_base_result;
    logic                 mult_x_base_valid;
    logic [PHASE_W*2-1:0] phase_inc_long;
    logic [PHASE_W-1:0] phase_inc;
    logic [PHASE_W-1:0] phase_inc_enc;
    wire  [ADDR_W-1:0] addr = phase_acc[PHASE_W-1 -: WAVE_W]; 

    // TODO hook up multiple pROMs so that we can index across different wave tables
    // The best way to do this is just to have all of them hooked up providing data simultaneously and select the appropriate one based on the table index
    // just by muxing the output
    pROM #(
        .BIT_WIDTH(16),
        .RESET_MODE("SYNC"),
    `include "sine.svh"
    ) u_wavetable_rom (
        .CLK(clk),
        .CE(1'b1),
        .OCE(1'b1),
        .RESET(!rst_n),
        .AD({addr, 4'b0}), //14 bit address
        .DO(wr_data) //32 bit DO
    );

    // Process for calculating both base phase and the multiplied increment
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            phase_inc             <= '0;
            phase_inc_long        <= '0;
            base_phase_inc        <= '0; 
            base_phase_inc_update <= 1'b0;
        end else begin
            base_phase_inc_update <= 1'b0;
            if (base_mult_valid_i) begin
                //TODO change multiplication to use multiplication primitive from GOWIN
                base_phase_inc <= 24'( (48'(base_mult_i * DEFAULT_PHASE_INC)) >> FRAC_LUT_WIDTH );
                base_phase_inc_update <= 1'b1;
            end
            //a little hacky, but we want the phase inc to recalculate whenever either value is updated
            if (mult_valid_i || base_phase_inc_update) begin 
                //TODO change multiplication to use multiplication primitive from GOWIN
                phase_inc_long <= (48'(multiplier_i * base_phase_inc)) >> FRAC_LUT_WIDTH;
            end
            
            if ($unsigned(phase_inc_long) > MAX_PHASE_INC) begin
                phase_inc <= MAX_PHASE_INC;
            end else begin
                phase_inc <= phase_inc_long[PHASE_W-1:0];
            end

        end
    end

    // process for calculating the new phase accumulator value and write enable signal
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            phase_acc <= '0;
            wr_en     <= 1'b0;
        end else begin
            if (fs_pls & ~fifo_full) begin
                phase_acc <= phase_acc + phase_inc;
                wr_en <= 1'b1;
            end else begin
                wr_en <= 1'b0;
            end
        end
    end
endmodule
