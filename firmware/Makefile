# Test firmware for the emulator, built with cc65.
#
# The usual way to build this is `zig build firmware` from the repo root,
# which does the same steps through the Zig build system. This Makefile is a
# standalone alternative for anyone who prefers make.
#
#   make            build ../src/test-bin/io_firmware.bin
#   make clean

CC65_TARGET = none
CFLAGS      = -t $(CC65_TARGET) -O
AFLAGS      = -t $(CC65_TARGET)
LDFLAGS     = -C machine.cfg -m build/rom.map

BUILD   = build
SRCS_C  = io.c main.c
SRCS_S  = crt0.s
OBJS    = $(patsubst %.c,$(BUILD)/%.o,$(SRCS_C)) $(patsubst %.s,$(BUILD)/%.o,$(SRCS_S))

ROM = ../src/test-bin/io_firmware.bin

all: $(ROM)

$(ROM): $(OBJS) machine.cfg
	ld65 $(LDFLAGS) -o $@ $(OBJS) $(CC65_TARGET).lib

$(BUILD)/%.s: %.c io.h | $(BUILD)
	cc65 $(CFLAGS) -o $@ $<

$(BUILD)/%.o: $(BUILD)/%.s
	ca65 $(AFLAGS) -o $@ $<

$(BUILD)/%.o: %.s | $(BUILD)
	ca65 $(AFLAGS) -o $@ $<

$(BUILD):
	mkdir -p $(BUILD)

clean:
	rm -rf $(BUILD)

.PHONY: all clean
