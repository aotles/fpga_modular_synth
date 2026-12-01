module dds_tb (
    input logic clk,
    input logic rst_n,
    input logic [23:0] multiplier_i,
    input logic mult_valid_i,
    input logic [23:0] base_mult_i,
    input logic base_mult_valid_i,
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

    wavetable_synth u_dds (
        .clk(clk),
        .rst_n(rst_n),
        .fs_pls(fs_pls),
        .multiplier_i(multiplier_i),
        .mult_valid_i(mult_valid_i),
        .base_mult_i(base_mult_i),
        .base_mult_valid_i(base_mult_valid_i),
        .wr_en(wr_en),
        .fifo_full(fifo_full),
        .wr_data(wr_data)
    );
endmodule
