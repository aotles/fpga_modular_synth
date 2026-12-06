# This file is public domain, it can be freely copied without restrictions.
# SPDX-License-Identifier: CC0-1.0
import cocotb
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge, RisingEdge, Timer


@cocotb.test()
async def proto1_smoke(dut):
    """Reset proto1 and check its LEDs and outgoing I2S clocks."""
    dut.sys_rst_n.value = 0
    dut.enc_A.value = 0b11
    dut.enc_B.value = 0b11
    dut.enc_C.value = 0b11
    dut.jack_in_i2s_bclk.value = 0
    dut.jack_in_i2s_lrck.value = 0
    dut.jack_in_i2s_din.value = 0
    cocotb.start_soon(Clock(dut.sys_clk, 37, unit="ns").start(start_high=False))

    for _ in range(5):
        await RisingEdge(dut.sys_clk)
    await Timer(1, unit="ns")
    assert int(dut.led.value) == 0x3F
    await FallingEdge(dut.sys_clk)
    dut.sys_rst_n.value = 1

    previous_bclk = int(dut.i2s_bclk.value)
    previous_lrck = int(dut.i2s_lrck.value)
    bclk_edges = 0
    lrck_edges = 0
    for _ in range(10_000):
        await RisingEdge(dut.sys_clk)
        await Timer(1, unit="ns")
        bclk = int(dut.i2s_bclk.value)
        lrck = int(dut.i2s_lrck.value)
        bclk_edges += bclk != previous_bclk
        lrck_edges += lrck != previous_lrck
        previous_bclk, previous_lrck = bclk, lrck
    assert bclk_edges > 10, f"only {bclk_edges} I2S bit-clock edges"
    assert lrck_edges > 0, "I2S word clock did not toggle"
    assert dut.led.value.is_resolvable, f"unresolved LEDs: {dut.led.value}"
