VERILATOR      := verilator
GOWIN_SH       ?= gw_sh
ROM            ?= helloworld
ENABLE_APU     ?= 1
OPT_FAST       ?= -O3
JOBS           ?= $(shell nproc)
NES_ROM        := $(ROM).nes
PRG_HEX        := $(ROM)_prg.hex
CHR_HEX        := $(ROM)_chr.hex
VERILATOR_FLAGS := -Wall --trace-fst --Wno-fatal -GPROM_PATH=\"$(PRG_HEX)\" -GCROM_PATH=\"$(CHR_HEX)\" -GENABLE_APU=$(ENABLE_APU)
VERILATOR_FAST_FLAGS := -O3 --x-assign fast --x-initial fast --no-assert
MAPPER_MMC3 = $(shell python3 -c 'import sys; h=open(sys.argv[1], "rb").read(16); print(int((h[6] >> 4 | h[7] & 240) == 4))' "$(NES_ROM)")
VERILATOR_COMPILE_FLAGS := --output-split 20000 --output-split-cfuncs 20000

RTL_DIR  := target
VERYL_PROJ:= tarunes
TB_CPP := src/tb_top.cpp
TOP    := $(VERYL_PROJ)_top
VERYL_SOURCES := $(wildcard src/*.veryl) Veryl.toml Veryl.lock
VERYL_STAMP := $(RTL_DIR)/.veryl-build.stamp

SDL_CFLAGS := $(shell sdl2-config --cflags)
SDL_LDFLAGS := $(shell sdl2-config --libs)
SDL_IMAGE_CFLAGS := $(shell pkg-config --cflags SDL2_image 2>/dev/null)
SDL_IMAGE_LDFLAGS := $(shell pkg-config --libs SDL2_image 2>/dev/null)

all: build

veryl-fmt:
	veryl fmt

veryl-build: $(VERYL_STAMP)

$(VERYL_STAMP): $(VERYL_SOURCES)
	veryl build
	perl -0pi -e 's/\)\s*;\n    typedef struct packed/\) \/\*synthesis syn_ramstyle="registers"\*\/ ;\n    typedef struct packed/' target/ppu.sv
	touch $@

test:
	veryl test

test-controller:
	veryl test --test test_controller_serial_read --no-capture

test-oam-dma:
	veryl test --test test_oam_dma_transfer --no-capture

test-bus-cpu:
	veryl test --test test_bus_cpu_decode --no-capture

test-cpu:
	veryl test --test test_cpu_program_execution --no-capture

test-cpu-hex:
	veryl test --test test_cpu_program_from_hex --no-capture

test-cpu-alu:
	veryl test --test test_cpu_alu_and_flags --no-capture

test-cpu-addressing:
	veryl test --test test_cpu_addressing_modes --no-capture

test-cpu-branch:
	veryl test --test test_cpu_branch_conditions --no-capture

test-cpu-stack:
	veryl test --test test_cpu_stack_and_subroutine --no-capture

test-cpu-interrupt:
	veryl test --test test_cpu_interrupts --no-capture

test-cpu-rmw:
	veryl test --test test_cpu_read_modify_write --no-capture

test-cpu-jmp-indirect:
	veryl test --test test_cpu_jmp_indirect_wrap --no-capture

test-cpu-pause:
	veryl test --test test_cpu_stall_and_halt --no-capture

test-cpu-acc-shift:
	veryl test --test test_cpu_accumulator_shift_rotate --no-capture

test-cpu-register:
	veryl test --test test_cpu_register_transfer_increment --no-capture

test-cpu-bit:
	veryl test --test test_cpu_bit_flags --no-capture

test-cpu-store:
	veryl test --test test_cpu_store_addressing --no-capture

test-cpu-zp-wrap:
	veryl test --test test_cpu_zero_page_wrap --no-capture

test-cpu-page-cross:
	veryl test --test test_cpu_page_crossing --no-capture

test-cpu-interrupt-detail:
	veryl test --test test_cpu_interrupt_details --no-capture

test-cpu-write-pause:
	veryl test --test test_cpu_write_pause --no-capture

test-bus-ppu:
	veryl test --test test_bus_ppu_decode --no-capture

test-cartridge-bus:
	veryl test --test test_cartridge_bus --no-capture

test-memory:
	veryl test --test test_memory_read_write --no-capture

test-i2s:
	veryl test --test test_i2s_frame --no-capture

test-sfc-controller:
	veryl test --test test_sfc_controller_poll --no-capture

test-hdmi-scaler:
	veryl test --test test_hdmi_480p_timing_and_scaling --no-capture

test-apu:
	veryl test --test test_apu_registers_and_status --no-capture

test-apu-pulse:
	veryl test --test test_apu_pulse_timing_and_duty --no-capture

rom: $(PRG_HEX) $(CHR_HEX)

$(PRG_HEX) $(CHR_HEX): $(NES_ROM) nes2hex.py
	./nes2hex.py $(NES_ROM)

build: veryl-build rom
	$(VERILATOR) $(VERILATOR_FLAGS) -GMAPPER_MMC3=$(MAPPER_MMC3) $(VERILATOR_COMPILE_FLAGS) \
		--cc \
		-f $(VERYL_PROJ).f \
		--top-module $(TOP) \
		--exe $(TB_CPP) \
		-I$(RTL_DIR) \
		-CFLAGS "-std=c++17 -DMAPPER_MMC3=$(MAPPER_MMC3) $(SDL_CFLAGS) $(SDL_IMAGE_CFLAGS)" \
		-LDFLAGS "$(SDL_LDFLAGS) $(SDL_IMAGE_LDFLAGS)"

	$(MAKE) -j$(JOBS) -C obj_dir -f V$(TOP).mk OPT_FAST="$(OPT_FAST)"

run: build
	./obj_dir/V$(TOP) $(ARGS)

fast-build: veryl-build rom
	$(VERILATOR) $(filter-out --trace-fst,$(VERILATOR_FLAGS)) -GMAPPER_MMC3=$(MAPPER_MMC3) $(VERILATOR_FAST_FLAGS) $(VERILATOR_COMPILE_FLAGS) \
		--cc \
		--Mdir obj_dir_fast \
		-f $(VERYL_PROJ).f \
		--top-module $(TOP) \
		--exe $(TB_CPP) \
		-I$(RTL_DIR) \
		-CFLAGS "-std=c++17 -DMAPPER_MMC3=$(MAPPER_MMC3) $(SDL_CFLAGS) $(SDL_IMAGE_CFLAGS)" \
		-LDFLAGS "$(SDL_LDFLAGS) $(SDL_IMAGE_LDFLAGS)"

	$(MAKE) -j$(JOBS) -C obj_dir_fast -f V$(TOP).mk OPT_FAST="$(OPT_FAST)"

run-fast: fast-build
	./obj_dir_fast/V$(TOP) --fast $(ARGS)

# Veryl生成、ROM変換、Gowin合成・配置配線をまとめて実行する。
tangnano20k: veryl-build rom
	ROM=$(ROM) $(GOWIN_SH) tarunes_TangNano20k/gowin_build.tcl

# SDカードの初期化とLBA 0読み出しを実機で検証する。
tangnano20k-sd-probe: veryl-build
	$(GOWIN_SH) tarunes_TangNano20k/sd_probe/gowin_build.tcl

.PHONY: tangnano20k-sd-probe

# FAT32上のmario3.nesを最後まで読み出して確認する。
tangnano20k-sd-file-probe: veryl-build
	$(GOWIN_SH) tarunes_TangNano20k/sd_file_probe/gowin_build.tcl

.PHONY: tangnano20k-sd-file-probe

# SDカードからSDRAMへROMを転送し、読み戻しCRCを確認する。
tangnano20k-sd-sdram-probe: veryl-build
	$(GOWIN_SH) tarunes_TangNano20k/sd_sdram_probe/gowin_build.tcl

.PHONY: tangnano20k-sd-sdram-probe

# SDカード上のMMC3 ROMからNESコアを起動する。
tangnano20k-sd: veryl-build
	$(GOWIN_SH) tarunes_TangNano20k/sd_nes/gowin_build.tcl

.PHONY: tangnano20k-sd

# Veryl生成、ROM変換、Gowin合成・配置配線をまとめて実行する。
tangprimer20k: veryl-build rom
	ROM=$(ROM) $(GOWIN_SH) tarunes_TangPrimer20k/gowin_build.tcl

# SDカードからDDR3へROMを転送し、読み戻しCRCを確認する。
tangprimer20k-sd-ddr3-probe: veryl-build
	$(GOWIN_SH) tarunes_TangPrimer20k/sd_ddr3_probe/gowin_build.tcl

# SDカード上のMMC3 ROMからNESコアを起動する。
tangprimer20k-sd: veryl-build
	$(GOWIN_SH) tarunes_TangPrimer20k/sd_nes/gowin_build.tcl

.PHONY: tangprimer20k-sd-ddr3-probe tangprimer20k-sd

clean:
	rm -rf obj_dir obj_dir_fast target *.vcd *.fst *.fst.hier

.PHONY: all build run fast-build run-fast tangnano20k tangprimer20k clean veryl-fmt veryl-build test test-controller test-oam-dma test-bus-cpu test-cpu test-cpu-hex test-cpu-alu test-cpu-addressing test-cpu-branch test-cpu-stack test-cpu-interrupt test-cpu-rmw test-cpu-jmp-indirect test-cpu-pause test-cpu-acc-shift test-cpu-register test-cpu-bit test-cpu-store test-cpu-zp-wrap test-cpu-page-cross test-cpu-interrupt-detail test-cpu-write-pause test-bus-ppu test-cartridge-bus test-memory test-i2s test-sfc-controller test-hdmi-scaler test-apu test-apu-pulse rom
