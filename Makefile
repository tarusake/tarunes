VERILATOR := verilator
VERILATOR_FLAGS := -Wall --trace-fst --Wno-fatal

RTL_DIR := target
TOP := tarunes_top
TB_CPP := src/tb_top.cpp
ROM ?= helloworld
ROM_HEX ?= $(ROM)_prg.hex
CROM_HEX ?= $(ROM)_chr.hex
SDL_CFLAGS := $(shell sdl2-config --cflags)
SDL_LIBS := $(shell sdl2-config --libs)

all: build

veryl-fmt:
	veryl fmt

veryl-build: veryl-fmt
	veryl build

build: veryl-build
	$(VERILATOR) $(VERILATOR_FLAGS) \
		--cc -f tarunes.f \
		--top-module $(TOP) \
		--exe $(TB_CPP) \
		-GPROM_PATH='"$(ROM_HEX)"' \
		-GCROM_PATH='"$(CROM_HEX)"' \
		-I$(RTL_DIR) \
		-CFLAGS "-std=c++17 $(SDL_CFLAGS)" \
		-LDFLAGS "$(SDL_LIBS)"
	$(MAKE) -C obj_dir -f V$(TOP).mk

run: build
	./obj_dir/V$(TOP) $(ARGS)

clean:
	rm -rf obj_dir *.fst tb_top

.PHONY: all build run clean veryl-fmt veryl-build
