# This file is public domain, it can be freely copied without restrictions.
# SPDX-License-Identifier: CC0-1.0
import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge

CLKS_PER_MS = 27027  
SAMPLE_RATE = 46875 #hz
CLKS_PER_FS = 27e6/46875  # number of system clocks per frame sync pulse

# power-on defaults of the DUT
A_TIME, D_TIME, S_TIME, R_TIME = 10, 100, 500, 100
A_AMP, S_AMP = 0x0FFF, 0x00FF
TOTAL_MS = A_TIME + D_TIME + S_TIME + R_TIME

#smoke test 
async def setup(dut):
    #clk of 27MHz
    Clock(dut.sys_clk, 37, unit="ns").start()
    dut.sys_rst_n.value = 0
    dut.trig_a.value = 0
    dut.trig_r.value = 0
    dut.enc_up.value = 0
    dut.enc_down.value = 0
    dut.enc_press.value = 0
    dut.fifo_full.value = 0
    for _ in range(4):
        await RisingEdge(dut.sys_clk)
    dut.sys_rst_n.value = 1

async def trigger_a(dut):
    dut.trig_a.value = 1
    await RisingEdge(dut.sys_clk)
    dut.trig_a.value = 0

async def trigger_r(dut):
    dut.trig_r.value = 1
    await RisingEdge(dut.sys_clk)
    dut.trig_r.value = 0

async def encoder_step(dut, bus, idx, n=1):
    for _ in range(n):
        bus.value = 1 << idx
        await RisingEdge(dut.sys_clk)
        bus.value = 0
        # real encoders are slow; the divider ignores starts while busy
        for _ in range(60):
            await RisingEdge(dut.sys_clk)
    for _ in range(200):  # divider recalculation
        await RisingEdge(dut.sys_clk)

# an async function to generate a frame sync pulse
async def fs_pulse(dut):
    while True:
        for _ in range(int(CLKS_PER_FS-1)):
            await RisingEdge(dut.sys_clk)
        dut.fs_pulse.value = 1
        await RisingEdge(dut.sys_clk)
        dut.fs_pulse.value = 0

# monitor process that watches the write enable signal and makes sure it occurs only after a frame sync pulse
async def monitor_wr_en(dut):
    while True:
        await RisingEdge(dut.fs_pulse)
        for _ in range(2):
            await RisingEdge(dut.sys_clk)  # wait one clock after fs pulse before checking wr_en
        assert dut.wr_en.value == 1, "Write enable not asserted after frame sync pulse"

async def generate_envelope(dut):
    await trigger_a(dut)
    # wait 60 ms should be in sustain state after this
    for _ in range(61 * CLKS_PER_MS):
        await RisingEdge(dut.sys_clk)
    assert dut.wr_data.value == S_AMP, "Expected sustain amplitude after 61 ms"
    await trigger_r(dut)
    # wait 50 ms should be back to idle
    for _ in range(51 * CLKS_PER_MS):
        await RisingEdge(dut.sys_clk)
    assert dut.wr_data.value == 0, "Expected zero amplitude after release"
    
# evaluate envelope writing to FIFO occurs after after each fs pls
@cocotb.test()
async def default_envelope_test(dut):
    await setup(dut)
    await trigger_a(dut)
    # kick off fs_pulse sequence on the side
    cocotb.start_soon(fs_pulse(dut))
    cocotb.start_soon(monitor_wr_en(dut))
    await generate_envelope(dut)
