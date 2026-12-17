# This file is public domain, it can be freely copied without restrictions.
# SPDX-License-Identifier: CC0-1.0

TOPLEVEL_LANG ?= verilog
VERILOG_SOURCES = $(abspath ../sequencer.sv)
COCOTB_TOPLEVEL = sequencer
COCOTB_TEST_MODULES = test_sequencer

SIM ?= verilator
TRACE ?= 1
ifeq ($(SIM),verilator)
COMPILE_ARGS += -Wno-fatal
ifeq ($(TRACE),1)
SIM_BUILD ?= sim_build/traced/build
COMPILE_ARGS += --trace --trace-structs
SIM_ARGS += --trace
else
SIM_BUILD ?= sim_build/untraced/build
endif
endif
COCOTB_HDL_TIMEUNIT = 1ns
COCOTB_HDL_TIMEPRECISION = 1ps
include $(shell cocotb-config --makefiles)/Makefile.sim
