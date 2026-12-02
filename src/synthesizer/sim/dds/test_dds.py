# This file is public domain, it can be freely copied without restrictions.
# SPDX-License-Identifier: CC0-1.0
import cocotb
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge, RisingEdge, Timer

FS_PERIOD_CYCLES = 576

@cocotb.test()
async def dds_default_value(dut):
    """Check the default value of the DDS output."""
    """Default mult and base phase multipliers are set."""
    dut.rst_n.value = 0
    dut.fifo_full.value = 0
    dut.multiplier_i.value = 1 << 16
    dut.mult_valid_i.value = 0
    dut.base_mult_i.value = 1 << 16
    dut.base_mult_valid_i.value = 0
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start(start_high=False))

    for _ in range(3):
        await RisingEdge(dut.clk)
    await Timer(1, unit="ns")
    assert int(dut.wr_en.value) == 0
    await FallingEdge(dut.clk)
    dut.rst_n.value = 1
    await FallingEdge(dut.clk)
    dut.mult_valid_i.value = 1
    dut.base_mult_valid_i.value = 1
    await FallingEdge(dut.clk)
    await RisingEdge(dut.fs_pls)
    await RisingEdge(dut.wr_en)
    for _ in range(10):
        await RisingEdge(dut.fs_pls)
    assert int(dut.u_dds.phase_inc) == 157482, "DDS phase increment is incorrect"

