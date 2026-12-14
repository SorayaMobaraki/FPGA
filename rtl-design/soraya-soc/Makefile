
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

.PHONY: all test test-alu test-register-file test-decoder test-immediate test-control test-pc test-lsu clean

# Run all tests
all: test

test: test-register-file test-alu test-decoder test-immediate test-control test-pc test-lsu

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
# Immediate Generator Simulation
# ============================================================

test-immediate:
	mkdir -p $(BUILD_DIR)/immediate_generator
	$(VERILATOR) $(VERILATOR_FLAGS) \
		--top-module immediate_generator_tb \
		--Mdir $(BUILD_DIR)/immediate_generator \
		-MAKEFLAGS "CXX=$(CXX)" \
		$(RTL_DIR)/immediate_generator.sv \
		$(TB_DIR)/immediate_generator_tb.sv
	$(BUILD_DIR)/immediate_generator/Vimmediate_generator_tb

# ============================================================
# Control Unit Simulation
# ============================================================

test-control:
	mkdir -p $(BUILD_DIR)/control_unit
	$(VERILATOR) $(VERILATOR_FLAGS) \
		--top-module control_unit_tb \
		--Mdir $(BUILD_DIR)/control_unit \
		-MAKEFLAGS "CXX=$(CXX)" \
		$(RTL_DIR)/control_unit.sv \
		$(TB_DIR)/control_unit_tb.sv
	$(BUILD_DIR)/control_unit/Vcontrol_unit_tb

# ============================================================
# Program Counter Simulation
# ============================================================

test-pc:
	mkdir -p $(BUILD_DIR)/program_counter
	$(VERILATOR) $(VERILATOR_FLAGS) \
		--top-module program_counter_tb \
		--Mdir $(BUILD_DIR)/program_counter \
		-MAKEFLAGS "CXX=$(CXX)" \
		$(RTL_DIR)/program_counter.sv \
		$(TB_DIR)/program_counter_tb.sv
	$(BUILD_DIR)/program_counter/Vprogram_counter_tb

#================================================
# Compile and run the Load/Store Unit testbench.
#================================================

test-lsu:
	mkdir -p $(BUILD_DIR)/load_store_unit
	$(VERILATOR) $(VERILATOR_FLAGS) \
		--top-module load_store_unit_tb \
		--Mdir $(BUILD_DIR)/load_store_unit \
		-MAKEFLAGS "CXX=$(CXX)" \
		$(RTL_DIR)/load_store_unit.sv \
		$(TB_DIR)/load_store_unit_tb.sv
	./$(BUILD_DIR)/load_store_unit/Vload_store_unit_tb


# ============================================================
# Clean Generated Simulation Files
# ============================================================

clean:
	rm -rf $(BUILD_DIR)


