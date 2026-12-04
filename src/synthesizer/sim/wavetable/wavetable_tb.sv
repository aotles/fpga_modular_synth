module wavetable_tb (
    input logic clk,
    input logic rst_n,
    input logic mult_fifo_empty,
    input logic [15:0] mult_fifo_data,
    output logic mult_fifo_rd_en,
    input logic mult_enc_up,
    input logic mult_enc_press,
    input logic mult_enc_down,
    input logic base_fifo_empty,
    input logic [15:0] base_fifo_data,
    output logic base_fifo_rd_en,
    input logic base_enc_up,
    input logic base_enc_press,
    input logic base_enc_down,
    input logic fifo_full,
    output logic clk_fs,
    output logic clk_1ms,
    output logic fs_pls,
    output logic wr_en,
    output logic [15:0] wr_data
);
    clk_div u_clk_div (
        .clk(clk),
        .rst_n(rst_n),
        .clk_1ms(clk_1ms),
        .clk_fs(clk_fs),
        .fs_pls(fs_pls)
    );

    wavetable_synth u_wavetable (
        .clk(clk),
        .rst_n(rst_n),
        .fs_pls(fs_pls),
        .mult_fifo_empty(mult_fifo_empty),
        .mult_fifo_data(mult_fifo_data),
        .mult_fifo_rd_en(mult_fifo_rd_en),
        .mult_enc_up(mult_enc_up),
        .mult_enc_press(mult_enc_press),
        .mult_enc_down(mult_enc_down),
        .base_fifo_empty(base_fifo_empty),
        .base_fifo_data(base_fifo_data),
        .base_fifo_rd_en(base_fifo_rd_en),
        .base_enc_up(base_enc_up),
        .base_enc_press(base_enc_press),
        .base_enc_down(base_enc_down),
        .wr_en(wr_en),
        .fifo_full(fifo_full),
        .wr_data(wr_data)
    );
endmodule
