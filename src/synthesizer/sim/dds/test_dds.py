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

# smoke test written by AI, veracity not checked
@cocotb.test()
async def dds_smoke(dut):
    """Run the DDS with the real clock divider and exercise FIFO backpressure."""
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
    dut.mult_valid_i.value = 1
    await FallingEdge(dut.clk)
    dut.mult_valid_i.value = 0

    samples = []
    write_cycles = []
    for cycle in range(FS_PERIOD_CYCLES * 5):
        await RisingEdge(dut.clk)
        await Timer(1, unit="ns")
        if int(dut.wr_en.value):
            samples.append(int(dut.wr_data.value))
            write_cycles.append(cycle)

    assert len(samples) >= 4, f"only {len(samples)} samples written"
    assert all(b - a == FS_PERIOD_CYCLES for a, b in zip(write_cycles, write_cycles[1:]))
    assert len(set(samples)) > 1, f"DDS output did not change: {samples}"

    await FallingEdge(dut.clk)
    dut.fifo_full.value = 1
    for _ in range(FS_PERIOD_CYCLES * 2):
        await RisingEdge(dut.clk)
        await Timer(1, unit="ns")
        assert int(dut.wr_en.value) == 0, "write asserted while FIFO is full"

    await FallingEdge(dut.clk)
    dut.fifo_full.value = 0
    for _ in range(FS_PERIOD_CYCLES + 4):
        await RisingEdge(dut.clk)
        await Timer(1, unit="ns")
        if int(dut.wr_en.value):
            break
    else:
        raise AssertionError("DDS did not resume writing after FIFO was unblocked")
