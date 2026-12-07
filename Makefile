VERILATOR      := verilator
GOWIN_SH       ?= gw_sh
ROM            ?= helloworld
NES_ROM        := $(ROM).nes
PRG_HEX        := $(ROM)_prg.hex
CHR_HEX        := $(ROM)_chr.hex
VERILATOR_FLAGS := -Wall --trace --Wno-fatal -GPROM_PATH=\"$(PRG_HEX)\" -GCROM_PATH=\"$(CHR_HEX)\"

RTL_DIR  := target
VERYL_PROJ:= tarunes
TB_CPP := src/tb_top.cpp
TOP    := $(VERYL_PROJ)_top

SDL_CFLAGS := $(shell sdl2-config --cflags)
SDL_LDFLAGS := $(shell sdl2-config --libs)

all: build

veryl-fmt:
	veryl fmt

veryl-build:
	veryl build

rom: $(PRG_HEX) $(CHR_HEX)

$(PRG_HEX) $(CHR_HEX): $(NES_ROM) nes2hex.py
	./nes2hex.py $(NES_ROM)

build: veryl-build rom
	$(VERILATOR) $(VERILATOR_FLAGS) \
		--cc \
		-f $(VERYL_PROJ).f \
		--top-module $(TOP) \
		--exe $(TB_CPP) \
		-I$(RTL_DIR) \
		-CFLAGS "-std=c++17 $(SDL_CFLAGS)" \
		-LDFLAGS "$(SDL_LDFLAGS)"

	make -C obj_dir -f V$(TOP).mk

run: build
	./obj_dir/V$(TOP)

tangnano20k: veryl-build rom
	ROM=$(ROM) $(GOWIN_SH) tarunes_TangNano20k/gowin_build.tcl

clean:
	rm -rf obj_dir target *.vcd

.PHONY: all build run tangnano20k clean veryl-fmt veryl-build rom
