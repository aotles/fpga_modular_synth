# This file is public domain, it can be freely copied without restrictions.
# SPDX-License-Identifier: CC0-1.0
import cocotb
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge, RisingEdge, Timer

FS_PERIOD_CYCLES = 576

@cocotb.test()
async def wavetable_values(dut):
    """Run the wavetable with default settings and check output values."""
    dut.rst_n.value = 0
    dut.fifo_full.value = 0
    dut.mult_fifo_empty.value = 0
    dut.mult_fifo_data.value = 0
    dut.base_fifo_empty.value = 0
    dut.base_fifo_data.value = 0
    dut.freq_enc_up.value = 0
    dut.freq_enc_press.value = 0
    dut.freq_enc_down.value = 0
    dut.base_enc_up.value = 0
    dut.base_enc_press.value = 0
    dut.base_enc_down.value = 0
    input_vector = []
    phase_inc_vector = []
    with open("../../pow_2/sw/input_vector.txt", "r") as f:
        for line in f:
            input_vector.append(int(line.strip()))
    
    with open("../../pow_2/sw/phase_inc_vector.txt", "r") as f:
        for line in f:
            phase_inc_vector.append(float(line.strip()))

    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start(start_high=False))

    for _ in range(3):
        await RisingEdge(dut.clk)
    await Timer(1, unit="ns")
    dut.rst_n.value = 1

    await RisingEdge(dut.clk)
    await Timer(1, unit="ns")
    #assert int(dut.wr_en.value) == 0

    await RisingEdge(dut.fs_pls)
    # pull multiply values from the sw simulation and test their output phase accumulator values
    for i in range(len(input_vector)):
        dut.mult_fifo_data.value = input_vector[i] << 2
        await RisingEdge(dut.fs_pls)
        # if it fails print i
        assert int(dut.u_wavetable.u_dds_inst.phase_inc.value) == phase_inc_vector[i], f"Mismatch at index {i}"
        


#@cocotb.test()
#async def wavetable_smoke(dut):
#    """Run the wavetable with both controls connected and exercise backpressure."""
#    dut.rst_n.value = 0
#    dut.fifo_full.value = 0
#    dut.mult_fifo_empty.value = 0
#    dut.mult_fifo_data.value = 0
#    dut.base_fifo_empty.value = 0
#    dut.base_fifo_data.value = 0
#    dut.freq_enc_up.value = 0
#    dut.freq_enc_press.value = 0
#    dut.freq_enc_down.value = 0
#    dut.base_enc_up.value = 0
#    dut.base_enc_press.value = 0
#    dut.base_enc_down.value = 0
#    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start(start_high=False))
#
#    for _ in range(3):
#        await RisingEdge(dut.clk)
#    await Timer(1, unit="ns")
#    assert int(dut.wr_en.value) == 0
#    await FallingEdge(dut.clk)
#    dut.rst_n.value = 1
#    write_cycles = []
#    samples = []
#    for cycle in range(FS_PERIOD_CYCLES * 5):
#        await RisingEdge(dut.clk)
#        await Timer(1, unit="ns")
#        if int(dut.wr_en.value):
#            write_cycles.append(cycle)
#            samples.append(int(dut.wr_data.value))
#
#    assert len(samples) >= 4, f"only {len(samples)} samples written"
#    assert all(b - a == FS_PERIOD_CYCLES for a, b in zip(write_cycles, write_cycles[1:]))
#    assert len(set(samples)) > 1, f"wavetable output did not change: {samples}"
#
#    await FallingEdge(dut.clk)
#    dut.fifo_full.value = 1
#    for _ in range(FS_PERIOD_CYCLES * 2):
#        await RisingEdge(dut.clk)
#        await Timer(1, unit="ns")
#        assert int(dut.wr_en.value) == 0, "write asserted while FIFO is full"
#
#    await FallingEdge(dut.clk)
#    dut.fifo_full.value = 0
#    for _ in range(FS_PERIOD_CYCLES + 4):
#        await RisingEdge(dut.clk)
#        await Timer(1, unit="ns")
#        if int(dut.wr_en.value):
#            break
#    else:
#        raise AssertionError("wavetable did not resume writing after FIFO was unblocked")
#