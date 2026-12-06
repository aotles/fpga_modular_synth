# This file is public domain, it can be freely copied without restrictions.
# SPDX-License-Identifier: CC0-1.0

TOPLEVEL_LANG ?= verilog

SRC = $(abspath ../src)
VERILOG_SOURCES = $(SRC)/synthesizer/hdl/oscillator_pkgs/wavetable_pkg.sv \
                  $(SRC)/misc/pROM.sv \
                  $(SRC)/misc/enc_input.sv \
                  $(SRC)/misc/fifo.sv \
                  $(SRC)/clk_div/clk_div.sv \
                  $(SRC)/encoder/encoder.sv \
                  $(SRC)/enc_mux/enc_mux.sv \
                  $(SRC)/i2s/i2s_tx.sv \
                  $(SRC)/i2s/i2s_rx.sv \
                  $(SRC)/synthesizer/pow_2/hdl/pow_2.sv \
                  $(SRC)/synthesizer/hdl/dds.sv \
                  $(SRC)/synthesizer/hdl/wavetable_synth.sv \
                  $(SRC)/top/protoboard_1.sv
VERILOG_INCLUDE_DIRS = $(SRC)/synthesizer/hdl/oscillator_pkgs \
                       $(SRC)/synthesizer/pow_2/hdl

COCOTB_TEST_MODULES = test_top
COCOTB_TOPLEVEL = top

SIM ?= verilator
TRACE ?= 1
ifeq ($(SIM),verilator)
COMPILE_ARGS += -Wno-fatal
ifeq ($(TRACE),1)
SIM_BUILD ?= sim_build/proto1/traced/build
COMPILE_ARGS += --trace --trace-structs
SIM_ARGS += --trace
else
SIM_BUILD ?= sim_build/proto1/build
endif
endif
COCOTB_HDL_TIMEUNIT = 1ns
COCOTB_HDL_TIMEPRECISION = 1ps
include $(shell cocotb-config --makefiles)/Makefile.sim
