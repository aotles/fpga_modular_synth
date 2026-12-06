# This file is public domain, it can be freely copied without restrictions.
# SPDX-License-Identifier: CC0-1.0
import cocotb
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge, RisingEdge, Timer

FS_PERIOD_CYCLES = 576

#define function for toggling encoder inputs
async def toggle_encoder(dut, enc_up, enc_press, enc_down):
    await FallingEdge(dut.clk)
    dut.mult_enc_up.value = enc_up
    dut.mult_enc_press.value = enc_press
    dut.mult_enc_down.value = enc_down
    await FallingEdge(dut.clk)
    dut.mult_enc_up.value = 0
    dut.mult_enc_press.value = 0
    dut.mult_enc_down.value = 0

@cocotb.test()
async def wavetable_no_fifo_input(dut):
    """Test the wavetable encoder input."""
    dut.rst_n.value = 0
    dut.fifo_full.value = 0
    dut.mult_fifo_empty.value = 1
    dut.mult_fifo_data.value = 0
    dut.base_fifo_empty.value = 1
    dut.base_fifo_data.value = 0
    dut.mult_enc_up.value = 0
    dut.mult_enc_press.value = 0
    dut.mult_enc_down.value = 0
    dut.base_enc_up.value = 0
    dut.base_enc_press.value = 0
    dut.base_enc_down.value = 0

    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start(start_high=False))

    for _ in range(3):
        await RisingEdge(dut.clk)
    await Timer(1, unit="ns")
    dut.rst_n.value = 1

    await RisingEdge(dut.clk)
    await Timer(1, unit="ns")

    await RisingEdge(dut.fs_pls)
    #assert int(dut.u_wavetable.u_dds_inst.phase_inc.value) == 157482, f"Expected phase_inc to be 157482, got {int(dut.u_wavetable.u_dds_inst.phase_inc.value)}"
    for i in range(10):
        await RisingEdge(dut.fs_pls)
    for i in range(100):
        await RisingEdge(dut.fs_pls)
        assert int(dut.u_wavetable.u_dds_inst.phase_inc.value) == 157482, f"Expected phase_inc to be 157482, got {int(dut.u_wavetable.u_dds_inst.phase_inc.value)}"


#@cocotb.test()
#async def wavetable_encoder_test(dut):
#    """Test the wavetable encoder input."""
#    dut.rst_n.value = 0
#    dut.fifo_full.value = 0
#    dut.mult_fifo_empty.value = 0
#    dut.mult_fifo_data.value = 0
#    dut.base_fifo_empty.value = 0
#    dut.base_fifo_data.value = 0
#    dut.mult_enc_up.value = 0
#    dut.mult_enc_press.value = 0
#    dut.mult_enc_down.value = 0
#    dut.base_enc_up.value = 0
#    dut.base_enc_press.value = 0
#    dut.base_enc_down.value = 0
#
#    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start(start_high=False))
#
#    for _ in range(3):
#        await RisingEdge(dut.clk)
#    await Timer(1, unit="ns")
#    dut.rst_n.value = 1
#
#    await RisingEdge(dut.clk)
#    await Timer(1, unit="ns")
#
#    for i in range(10):
#        await toggle_encoder(dut, 1, 0, 0)
#    assert int(dut.u_wavetable.enc_mult_inst.encoder_count.value) == 10*16, f"Expected encoder count to be {10*16}, got {int(dut.u_wavetable.enc_mult_inst.encoder_count.value)}"
#
#    for i in range(4900):
#        await toggle_encoder(dut, 1, 0, 0)
#    assert int(dut.u_wavetable.enc_mult_inst.encoder_count.value) == 32767-16, f"Expected encoder count to be {32767-16}, got {int(dut.u_wavetable.enc_mult_inst.encoder_count.value)}"
#
#    for i in range(10000):
#        await toggle_encoder(dut, 0, 0, 1)
#    signed_16bit_value = int(dut.u_wavetable.enc_mult_inst.encoder_count.value) & 0xFFFF
#    if signed_16bit_value & 0x8000:
#        signed_16bit_value -= 0x10000
#    assert signed_16bit_value == -32768+16, f"Expected encoder count to be {-32768+16}, got {signed_16bit_value}"


#@cocotb.test()
#async def wavetable_values(dut):
#    """Run the wavetable with default settings and check output values."""
#    dut.rst_n.value = 0
#    dut.fifo_full.value = 0
#    dut.mult_fifo_empty.value = 0
#    dut.mult_fifo_data.value = 0
#    dut.base_fifo_empty.value = 0
#    dut.base_fifo_data.value = 0
#    dut.mult_enc_up.value = 0
#    dut.mult_enc_press.value = 0
#    dut.mult_enc_down.value = 0
#    dut.base_enc_up.value = 0
#    dut.base_enc_press.value = 0
#    dut.base_enc_down.value = 0
#    input_vector = []
#    phase_inc_vector = []
#    with open("../../pow_2/sw/input_vector.txt", "r") as f:
#        for line in f:
#            input_vector.append(int(line.strip()))
#    
#    with open("../../pow_2/sw/phase_inc_vector.txt", "r") as f:
#        for line in f:
#            phase_inc_vector.append(float(line.strip()))
#
#    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start(start_high=False))
#
#    for _ in range(3):
#        await RisingEdge(dut.clk)
#    await Timer(1, unit="ns")
#    dut.rst_n.value = 1
#
#    await RisingEdge(dut.clk)
#    await Timer(1, unit="ns")
#    #assert int(dut.wr_en.value) == 0
#
#    await RisingEdge(dut.fs_pls)
#    # pull multiply values from the sw simulation and test their output phase accumulator values
#    for i in range(len(input_vector)):
#        dut.mult_fifo_data.value = input_vector[i] << 2
#        await RisingEdge(dut.fs_pls)
#        # if it fails print i
#        assert int(dut.u_wavetable.u_dds_inst.phase_inc.value) == int(phase_inc_vector[i]), f"Mismatch at index {i}"
#        