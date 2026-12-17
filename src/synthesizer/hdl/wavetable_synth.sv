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
    //enc input for freq control 
    input  logic                 mult_enc_up,
    input  logic                 mult_enc_press,
    input  logic                 mult_enc_down,

    //enc/aux input for base control
    //fifo input
    input  logic                 base_fifo_empty,
    input  logic [BIT_DEPTH-1:0] base_fifo_data,
    output logic                 base_fifo_rd_en,
    //enc input for base control 
    input  logic                 base_enc_up,
    input  logic                 base_enc_press,
    input  logic                 base_enc_down,

    //FIFO value out
    output logic                 wr_en,
    input  logic                 fifo_full,
    output logic [BIT_DEPTH-1:0] wr_data
);

logic                 mult_control_valid;
logic [BIT_DEPTH-1:0] mult_control;
logic [PHASE_W-1:0]   multiplier;
logic                 mult_valid;

logic                 base_control_valid;
logic [BIT_DEPTH-1:0] base_control;
logic [PHASE_W-1:0]   base_mult;
logic                 base_mult_valid;

enc_input #(
    .MODE(2),
    .BIT_WIDTH(BIT_DEPTH)
) enc_mult_inst (
    .clk          (clk),
    .rst_n        (rst_n),
    .fs_pls       (fs_pls),
    .fifo_data    (mult_fifo_data),
    .fifo_empty   (mult_fifo_empty),
    .fifo_rd_en   (mult_fifo_rd_en),
    .enc_up       (mult_enc_up),
    .enc_down     (mult_enc_down),
    .out_data     (mult_control),
    .out_valid    (mult_control_valid)
);

enc_input #(
    .MODE(2),
    .BIT_WIDTH(BIT_DEPTH)
) enc_base_inst (
    .clk          (clk),
    .rst_n        (rst_n),
    .fs_pls       (fs_pls),
    .fifo_data    (base_fifo_data),
    .fifo_empty   (base_fifo_empty),
    .fifo_rd_en   (base_fifo_rd_en),
    .enc_up       (base_enc_up),
    .enc_down     (base_enc_down),
    .out_data     (base_control),
    .out_valid    (base_control_valid)
);

pow_2 #( 
    .BIT_DEPTH(BIT_DEPTH)
) pow_2_mult_inst (
    .clk          (clk),
    .rst_n        (rst_n),

    .control      (mult_control),
    .control_valid(mult_control_valid),
    .pow_2_valid  (mult_valid),
    .pow_2_result (multiplier)
);

pow_2 #( 
    .BIT_DEPTH(BIT_DEPTH)
) pow_2_base_inst (
    .clk          (clk),
    .rst_n        (rst_n),

    .control      (base_control),
    .control_valid(base_control_valid),
    .pow_2_valid  (base_mult_valid),
    .pow_2_result (base_mult)
);

dds #(
    .BIT_DEPTH(BIT_DEPTH),
    .DEFAULT_PHASE_INC(24'd93641)
) u_dds_inst (
    .clk               (clk),
    .rst_n             (rst_n),
    .fs_pls            (fs_pls),
    .multiplier_i      (multiplier),
    .mult_valid_i      (mult_valid),
    .base_mult_i       (base_mult),
    .base_mult_valid_i (base_mult_valid),
    .wr_en             (wr_en),
    .fifo_full         (fifo_full),
    .wr_data           (wr_data)
);

endmodule
