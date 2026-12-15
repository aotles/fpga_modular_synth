/*
 * Generates envelope signals for controlling volume parameters
 *  - Supports multiple envelope stages (e.g., attack, decay, sustain, release)
 *  Inputs
 *  - sys_clk: System clock input
 *  - sys_rst_n: Active-low reset input
 *  - ms_pulse: a pulse signal that occurs every millisecond
 *  - trig : trigger input for the envelope generator (a pulse that initiates the envelope)
 *  - 6 encoder inputs (enc_up[7:0], enc_down[7:0], enc_press[7:0])
 *     - These are used to control the envelope parameters such as attack, decay, sustain, and release times, as well as their amplitudes
 *     - [3:0] ADSR - respective times (in ms)
 *     - [5:4] AS - respective amplitudes (16 bit values) TODO figure out exact range
 *  Outputs
 *  - FIFO interface for volume control signals
 *     - While envelope gen is within ADSR time frame, continually outputs a volume value, else 0
 */
`timescale 1ns / 1ps

module envelope_gen # (
    parameter SIMULATION = 0,
    parameter BIT_DEPTH = 16
)
(
    input logic sys_clk,          // clk input
    input logic sys_rst_n,        // reset input
    input logic fs_pulse,         // frame sync pulse input

    input logic trig_a,              // trigger input for the attack section of envelope generator
    input logic trig_r,              // trigger input for the release section of envelope generator
    input logic ms_pulse,         // millisecond pulse input
    // Encoder inputs
    // enc 0 - number of clks/attack increment
    // enc 1 - number of clks/decay increment
    // enc 2 - number of clks/release increment
    // enc 3 - attack max amplitude
    // enc 4 - sustain max amplitude
    input logic [4:0] enc_up,
    input logic [4:0] enc_press,
    input logic [4:0] enc_down,

    //FIFO outputs
    output logic                 wr_en,
    output logic [BIT_DEPTH-1:0] wr_data,
    input  logic                 fifo_full
);

// 16 volume values that we increment or decrement to
localparam [BIT_DEPTH-1:0] DEFAULT_ATTACK_MAX  = 16'h0FFF; // value of 4095 
localparam [BIT_DEPTH-1:0] DEFAULT_SUSTAIN_MAX   = 16'h00FF; // value of 255 

//66*4095/27e6 = 0.01 s = 10 ms
localparam [31:0] DEFAULT_ATTACK_CLK_INCR  = 32'd66; // if we increment volume by 1 every 66 sys clk cycles we get to 0x0FFF in 10ms 
//352*(4095-255)/27e6 = 50ms
localparam [31:0] DEFAULT_DECAY_CLK_DECR   = 32'd352; // 50 ms 
//5294*(255)/27e6 = 50ms
localparam [31:0] DEFAULT_RELEASE_CLK_DECR = 32'd5294; 

typedef enum logic [3:0] {
    IDLE    = 4'b0000,
    ATTACK  = 4'b0001,
    DECAY   = 4'b0010,
    SUSTAIN = 4'b0011,
    RELEASE = 4'b0100
} state;

state envelope_state, next_envelope_state;

localparam [2*BIT_DEPTH-1:0] DEFAULT_MAXES = {
    DEFAULT_SUSTAIN_MAX, DEFAULT_ATTACK_MAX
};
localparam [3*32-1:0] DEFAULT_CLK_INCRS = {DEFAULT_RELEASE_CLK_DECR, DEFAULT_DECAY_CLK_DECR,  DEFAULT_ATTACK_CLK_INCR};

logic [BIT_DEPTH-1:0] as_amp [1:0];
logic [31:0] clk_incr [2:0];
logic [31:0] clk_count, clk_count_r;
logic [BIT_DEPTH-1:0] current_amp, current_amp_r;

//handle encoders 1:0 for AS amplitude values
genvar i;
generate
for (i = 0; i < 2; i++) begin : adsr_time_gen
    always_ff @(posedge sys_clk or negedge sys_rst_n) begin
        if (!sys_rst_n) begin
            as_amp[i] <= DEFAULT_MAXES[i*BIT_DEPTH +: BIT_DEPTH];
        end else begin
            if(enc_up[i] && $unsigned(as_amp[i]) < 16'hFFFF) begin
                as_amp[i] <= as_amp[i] + 1;
            end else if(enc_down[i] && $unsigned(as_amp[i]) > 0) begin
                as_amp[i] <= as_amp[i] - 1;
            end
        end
    end
end
endgenerate

//handle encoders 4:2 for clk settings (attack clk, decay clk, release clk counts)
genvar j;
generate
for (j = 0; j < 3; j++) begin : as_amp_gen
    always_ff @(posedge sys_clk or negedge sys_rst_n) begin
        if (!sys_rst_n) begin
            clk_incr[j] <= DEFAULT_CLK_INCRS[j*32 +: 32];
        end else begin
            if(enc_up[j+2] && $unsigned(clk_incr[j]) < 32'hFFFFFFFF) begin
                clk_incr[j] <= clk_incr[j] + 1'b1;
            end else if(enc_down[j+2] && $unsigned(clk_incr[j]) > 32'h0) begin
                clk_incr[j] <= clk_incr[j] - 1'b1;
            end
        end
    end
end
endgenerate

//state machine processes
always_ff @(posedge sys_clk or negedge sys_rst_n) begin
    if (!sys_rst_n) begin
        envelope_state <= IDLE;
        clk_count_r  <= '0;
        current_amp_r <= '0;
    end else begin
        envelope_state <= next_envelope_state;
        clk_count_r <= clk_count;
        current_amp_r <= current_amp;
    end
end

always_comb begin
    next_envelope_state = envelope_state;
    clk_count = clk_count_r + 1'b1;
    current_amp = current_amp_r;
    case (envelope_state)
        IDLE: begin
            current_amp = 0; 
            if (trig_a) begin
                next_envelope_state = ATTACK;
                clk_count = 0;
            end
        end
        ATTACK: begin
            if (trig_a) begin
                next_envelope_state = ATTACK;
                clk_count = 0;
                current_amp = 0;
            end else if (trig_r) begin
                next_envelope_state = RELEASE;
                clk_count = 0;
            end else begin
                if ($unsigned(current_amp_r) >= $unsigned(as_amp[0])) begin
                    next_envelope_state = DECAY;
                    clk_count = 0;
                end else begin
                    if ($unsigned(clk_count) >= {clk_incr[0]}) begin
                        clk_count   = 0;
                        current_amp = current_amp_r + 1'b1;
                    end
                end
            end
        end
        DECAY: begin
            if (trig_a) begin
                next_envelope_state = ATTACK;
                clk_count = 0;
                current_amp = 0;
            end else if (trig_r) begin
                next_envelope_state = RELEASE;
                clk_count = 0;
            end else begin
                if (current_amp_r == as_amp[1]) begin
                    next_envelope_state = SUSTAIN;
                    clk_count = 0;
                end else begin
                    if ($unsigned(clk_count) >= {clk_incr[1]}) begin
                        clk_count   = 0;
                        current_amp = current_amp_r - 1'b1;
                    end
                end
            end
        end
        SUSTAIN: begin
            if (trig_a) begin
                next_envelope_state = ATTACK;
                clk_count   = 0;
                current_amp = 0;
            end else if (trig_r) begin
                next_envelope_state = RELEASE;
                clk_count           = 0;
            end
        end
        RELEASE: begin
            if (trig_a) begin
                next_envelope_state = ATTACK;
                clk_count = 0;
                current_amp = 0;
            end else if (trig_r) begin
                next_envelope_state = RELEASE;
                clk_count = 0;
            end else begin
                if (current_amp_r == 0) begin
                    next_envelope_state = IDLE;
                    clk_count = 0;
                end else begin
                    if ($unsigned(clk_count) >= {clk_incr[2]}) begin
                        clk_count   = 0;
                        current_amp = current_amp_r - 1'b1;
                    end
                end
            end
        end
        default: begin
            next_envelope_state = IDLE;
        end
    endcase
end

// process for taking current amp and outputting it to the fifo
always_ff @(posedge sys_clk or negedge sys_rst_n) begin
    if (!sys_rst_n) begin
        wr_en <= 1'b0;
        wr_data <= '0;
    end else begin
        wr_en   <= !fifo_full && fs_pulse;
        wr_data <= current_amp_r;
    end
end

endmodule
