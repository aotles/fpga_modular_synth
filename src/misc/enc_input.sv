// Takes a fifo input (usually from an i2s input) and takes an encoder input
// operates in two modes set by the parameters
// Mode 1: Overrite - the fifo input overrides the encoder input
// Mode 2: Offset - the encoder input controls an offset applied to the fifo input

module enc_input #(
    parameter MODE = 2, // 1: TODO Overwrite, 2: Offset 
    parameter BIT_WIDTH = 16
) (
    input  logic clk,
    input  logic rst_n,
    input  logic                 fs_pls,
    input  logic [BIT_WIDTH-1:0] fifo_data,
    input  logic                 fifo_empty,
    output logic                 fifo_rd_en,
    input  logic                 enc_up,
    input  logic                 enc_down,
    output logic [BIT_WIDTH-1:0] out_data,
    output logic                 out_valid
);

localparam signed [BIT_WIDTH-1:0] MAX_POS_VAL = {1'b0, {BIT_WIDTH-1{1'b1}}};
localparam signed [BIT_WIDTH-1:0] MAX_NEG_VAL = {1'b1, {BIT_WIDTH-1{1'b0}}};
localparam        [BIT_WIDTH-1:0] COUNT_INC = BIT_WIDTH'(1'b1 << 4);
localparam signed [BIT_WIDTH-1:0] MAX_COUNTER_VAL = {1'b0, {BIT_WIDTH-1{1'b1}}} - COUNT_INC;
localparam signed [BIT_WIDTH-1:0] MIN_COUNTER_VAL = $signed({1'b1, {BIT_WIDTH-1{1'b0}}}) + $signed(COUNT_INC);

logic [BIT_WIDTH-1:0] encoder_count;
logic [BIT_WIDTH:0]   sum;

//encoder count logic
always_ff @(posedge clk or negedge rst_n) begin
  if (!rst_n) begin
    encoder_count <= 0;
  end else begin
    if (enc_up) begin
      if ($signed(encoder_count) >= MAX_COUNTER_VAL)
        encoder_count <= MAX_COUNTER_VAL;
      else
        encoder_count <= encoder_count + (1'b1 << 4);
    end else if (enc_down) begin
      if ($signed(encoder_count) <= MIN_COUNTER_VAL)
        encoder_count <= MIN_COUNTER_VAL;
      else
        encoder_count <= encoder_count - (1'b1 << 4);
    end
  end
end

always_comb begin
  sum = fifo_data + encoder_count;
end


// output logic based on mode and fifo/encoder inputs
always_ff @(posedge clk or negedge rst_n) begin
  if (!rst_n) begin
    fifo_rd_en <= 0;
    out_data <= 0;
    out_valid <= 0;
  end else begin
    fifo_rd_en <= 0;
    out_valid <= 0;
    case (MODE)
    //TODO implement i2s interface such that this can actually work
      //1: begin // Overwrite mode
      //  if (!fifo_empty & fs_pls) begin
      //    fifo_rd_en <= 1;
      //    out_data   <= fifo_data;
      //    out_valid  <= 1;
      //  end else if (fs_pls) begin
      //    fifo_rd_en <= 0;
      //    out_data   <= encoder_count;
      //    out_valid  <= 1;
      //  end
      //end
      2: begin // Offset mode
        if (!fifo_empty & fs_pls) begin
          fifo_rd_en <= 1;
          // check if fifo_data + encoder_count overflowed
          // negative overflow check
          if (~sum[BIT_WIDTH] & fifo_data[BIT_WIDTH-1] & encoder_count[BIT_WIDTH-1]) begin
            out_data   <= MAX_NEG_VAL;
          // positive overflow check
          end else if (sum[BIT_WIDTH] & ~fifo_data[BIT_WIDTH-1] & ~encoder_count[BIT_WIDTH-1]) begin
            out_data   <= MAX_POS_VAL;
          end else begin
            out_data   <= sum[BIT_WIDTH-1:0];
          end
          out_valid  <= 1;
        end else if (fs_pls) begin
          fifo_rd_en <= 0;
          out_data   <= encoder_count;
          out_valid  <= 1;
        end
      end
      default: begin
        fifo_rd_en <= 0;
        out_valid <= 0;
      end
    endcase
  end
end


endmodule