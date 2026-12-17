# This file is public domain, it can be freely copied without restrictions.
# SPDX-License-Identifier: CC0-1.0
import cocotb
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge, RisingEdge, Timer


async def tick(dut):
    await RisingEdge(dut.clk)
    await Timer(1, unit="ns")


async def setup(dut):
    dut.reset.value = 1
    dut.clk_trig.value = 0
    dut.fifo_full.value = 0
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start(start_high=False))
    for _ in range(3):
        await tick(dut)
    assert int(dut.trig_a.value) == 0
    assert int(dut.trig_r.value) == 0
    assert int(dut.fifo_wr_en.value) == 0
    assert int(dut.fifo_wr_data.value) == 0
    await FallingEdge(dut.clk)
    dut.reset.value = 0


async def set_inputs(dut, **values):
    await FallingEdge(dut.clk)
    for name, value in values.items():
        getattr(dut, name).value = value
    await tick(dut)


# test made by AI
@cocotb.test()
async def sequence_and_trigger_edges(dut):
    """Check initial notes, single-clock triggers, and rising-edge detection."""
    await setup(dut)
    await tick(dut)
    assert int(dut.fifo_wr_en.value) == 1
    assert int(dut.fifo_wr_data.value) == 0x0000

    # Each edge loads the next step; the FIFO observes it on the next clock.
    for next_note, attack in ((0x0000, 0), (0x1000, 0), (0x03AA, 1)):
        await set_inputs(dut, clk_trig=1)
        assert int(dut.trig_a.value) == attack
        await tick(dut)
        assert int(dut.trig_a.value) == 0
        assert int(dut.fifo_wr_data.value) == next_note
        # A sustained high level must not advance the sequence again.
        await tick(dut)
        assert int(dut.fifo_wr_data.value) == next_note
        await set_inputs(dut, clk_trig=0)

    await set_inputs(dut, clk_trig=1)
    assert int(dut.trig_r.value) == 1
    await tick(dut)
    assert int(dut.trig_r.value) == 0


# test made by AI
@cocotb.test()
async def fifo_backpressure_and_reset(dut):
    """FIFO writes pause when full, resume with the current note, and reset."""
    await setup(dut)
    await set_inputs(dut, fifo_full=1)
    assert int(dut.fifo_wr_en.value) == 0

    for _ in range(2):
        await set_inputs(dut, clk_trig=1)
        assert int(dut.fifo_wr_en.value) == 0
        await set_inputs(dut, clk_trig=0)
    assert int(dut.fifo_wr_data.value) == 0

    await set_inputs(dut, fifo_full=0)
    assert int(dut.fifo_wr_en.value) == 1
    assert int(dut.fifo_wr_data.value) == 0x1000

    await set_inputs(dut, reset=1)
    assert int(dut.fifo_wr_en.value) == 0
    assert int(dut.fifo_wr_data.value) == 0
    assert int(dut.trig_a.value) == 0
    assert int(dut.trig_r.value) == 0

    await set_inputs(dut, reset=0)
    assert int(dut.fifo_wr_en.value) == 1
    assert int(dut.fifo_wr_data.value) == 0

# test of overal sequence
@cocotb.test()
async def overall_sequence(dut):
    await setup(dut)
    await tick(dut)

    # Each edge loads the next step; the FIFO observes it on the next clock.
    for _ in range(48):
        await set_inputs(dut, clk_trig=1)
        await tick(dut)
        await tick(dut)
        await set_inputs(dut, clk_trig=0)

