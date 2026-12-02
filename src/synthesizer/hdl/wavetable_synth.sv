// Simple wave table oscillator: reads samples from a ROM and pushes each into a FIFO
import wavetable_pkg::*;

module wavetable_synth #(
    parameter int BIT_DEPTH   = wavetable_pkg::BIT_DEPTH,
    parameter int PHASE_W     = 24
) (
    input  logic clk,
    input  logic fs_pls, //sampling pulse for the DDS
    input  logic rst_n,

    //enc/aux input for multiplier control
    //fifo input
    input  logic                 mult_fifo_empty,
    input  logic [BIT_DEPTH-1:0] mult_fifo_data,
    output logic                 mult_fifo_rd_en,
    //enc input for freq control //TODO
    input  logic                 freq_enc_up,
    input  logic                 freq_enc_press,
    input  logic                 freq_enc_down,


    //enc/aux input for base control
    //fifo input
    input  logic                 base_fifo_empty,
    input  logic [BIT_DEPTH-1:0] base_fifo_data,
    output logic                 base_fifo_rd_en,
    //enc input for base control //TODO
    input  logic                 base_enc_up,
    input  logic                 base_enc_press,
    input  logic                 base_enc_down,

    //FIFO value out
    output logic                 wr_en,
    input  logic                 fifo_full,
    output logic [BIT_DEPTH-1:0] wr_data
);

logic [PHASE_W-1:0] multiplier_i;
logic               mult_valid_i;
logic [PHASE_W-1:0] base_mult_i;
logic               base_mult_valid_i;

assign mult_fifo_rd_en = ~mult_fifo_empty & fs_pls; //just pop fifo values ever fs_pls
assign base_fifo_rd_en = ~base_fifo_empty & fs_pls;

pow_2 #( 
    .BIT_DEPTH(BIT_DEPTH)
) pow_2_mult_inst (
    .clk          (clk),
    .rst_n        (rst_n),

    .control      (mult_fifo_data),
    .control_valid(~mult_fifo_empty & fs_pls),
    .pow_2_valid  (mult_valid_i),
    .pow_2_result (multiplier_i)
);

pow_2 #( 
    .BIT_DEPTH(BIT_DEPTH)
) pow_2_base_inst (
    .clk          (clk),
    .rst_n        (rst_n),

    .control      (base_fifo_data),
    .control_valid(~base_fifo_empty & fs_pls),
    .pow_2_valid  (base_mult_valid_i),
    .pow_2_result (base_mult_i)
);

dds #(
    .BIT_DEPTH(BIT_DEPTH)
) u_dds_inst (
    .clk               (clk),
    .rst_n             (rst_n),
    .fs_pls            (fs_pls),
    .multiplier_i      (multiplier_i),
    .mult_valid_i      (mult_valid_i),
    .base_mult_i       (base_mult_i),
    .base_mult_valid_i (base_mult_valid_i),
    .wr_en             (wr_en),
    .fifo_full         (fifo_full),
    .wr_data           (wr_data)
);

endmodule
