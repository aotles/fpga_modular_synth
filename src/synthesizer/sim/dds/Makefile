# This file is public domain, it can be freely copied without restrictions.
# SPDX-License-Identifier: CC0-1.0

TOPLEVEL_LANG ?= verilog
HDL = $(abspath ../../hdl)
VERILOG_SOURCES = $(HDL)/oscillator_pkgs/wavetable_pkg.sv
VERILOG_SOURCES += $(abspath ../../../misc/pROM.sv)
VERILOG_SOURCES += $(abspath ../../../clk_div/clk_div.sv)
VERILOG_SOURCES += $(HDL)/dds.sv $(abspath dds_tb.sv)
VERILOG_INCLUDE_DIRS = $(HDL)/oscillator_pkgs

COCOTB_TOPLEVEL = dds_tb
COCOTB_TEST_MODULES = test_dds
SIM ?= verilator
TRACE ?= 1
ifeq ($(SIM),verilator)
COMPILE_ARGS += -Wno-WIDTHEXPAND
ifeq ($(TRACE),1)
SIM_BUILD ?= sim_build/traced/build
COMPILE_ARGS += --trace --trace-structs
SIM_ARGS += --trace
endif
endif
COCOTB_HDL_TIMEUNIT = 1ns
COCOTB_HDL_TIMEPRECISION = 1ps
include $(shell cocotb-config --makefiles)/Makefile.sim
