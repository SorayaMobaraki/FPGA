
# ============================================================
# SORAYA SoC - SystemVerilog Simulation Makefile
# Simulator: Verilator
# C++ Compiler: Homebrew LLVM Clang++
# ============================================================

VERILATOR := verilator
CXX := /opt/homebrew/opt/llvm/bin/clang++

SOC_DIR := rtl-design/soraya-soc
RTL_DIR := $(SOC_DIR)/rtl/cpu
TB_DIR := $(SOC_DIR)/tb
BUILD_DIR := $(SOC_DIR)/build

VERILATOR_FLAGS := --binary --timing --assert -Wall

.PHONY: all test test-alu test-register-file test-decoder clean

# Run all tests
all: test

test: test-register-file test-alu test-decoder

# ============================================================
# Register File Simulation
# ============================================================

test-register-file:
	mkdir -p $(BUILD_DIR)/register_file
	$(VERILATOR) $(VERILATOR_FLAGS) \
		--top-module register_file_tb \
		--Mdir $(BUILD_DIR)/register_file \
		-MAKEFLAGS "CXX=$(CXX)" \
		$(RTL_DIR)/register_file.sv \
		$(TB_DIR)/register_file_tb.sv
	$(BUILD_DIR)/register_file/Vregister_file_tb

# ============================================================
# ALU Simulation
# ============================================================

test-alu:
	mkdir -p $(BUILD_DIR)/alu
	$(VERILATOR) $(VERILATOR_FLAGS) \
		--top-module alu_tb \
		--Mdir $(BUILD_DIR)/alu \
		-MAKEFLAGS "CXX=$(CXX)" \
		$(RTL_DIR)/alu.sv \
		$(TB_DIR)/alu_tb.sv
	$(BUILD_DIR)/alu/Valu_tb


# ============================================================
# Instruction Decoder Simulation
# ============================================================

test-decoder:
	mkdir -p $(BUILD_DIR)/decoder
	$(VERILATOR) $(VERILATOR_FLAGS) \
		--top-module decoder_tb \
		--Mdir $(BUILD_DIR)/decoder \
		-MAKEFLAGS "CXX=$(CXX)" \
		$(RTL_DIR)/decoder.sv \
		$(TB_DIR)/decoder_tb.sv
	$(BUILD_DIR)/decoder/Vdecoder_tb

# ============================================================
# Clean Generated Simulation Files
# ============================================================

clean:
	rm -rf $(BUILD_DIR)


