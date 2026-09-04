# firmware

Test firmware for the emulator, written in C and built with
[cc65](https://cc65.github.io/). The built ROM is checked in as
`../src/test-bin/io_firmware.bin` and embedded by the "Firmware - cc65 I/O"
test in `../src/tests.zig`, so cc65 is only needed when these sources change.

## Build

Needs `cc65`, `ca65` and `ld65` on the `PATH`. From the repo root:

```
zig build firmware    # rebuilds src/test-bin/io_firmware.bin
zig build test        # runs it
```

Or, from this directory, `make` does the same steps without Zig.

## Files

| File | Contents |
|---|---|
| `crt0.s` | Reset handler: sets up the hardware and C stacks, zeroes BSS, copies DATA, calls `main`; interrupt vectors |
| `machine.cfg` | ld65 memory map (below) |
| `io.h` / `io.c` | Driver for the emulator's memory-mapped serial + halt device |
| `main.c` | The test program |

## Memory map

| Range | Use |
|---|---|
| `$0002-$001B` | cc65 zero-page workspace |
| `$0100-$01FF` | 6502 hardware stack |
| `$0200-$7EFF` | RAM: DATA, BSS, then the C stack growing down from `$7F00` |
| `$7F00-$7FFF` | Memory-mapped I/O |
| `$8000-$FFFF` | ROM (32 KiB image), vectors at `$FFFA` |

## I/O device

The emulator core has no bus hooks, so the device is a polled handshake: the
emulator services the registers after every instruction (see `../src/io.zig`).
From the firmware's side it looks like a small UART with a busy bit.

| Address | Register | Dir | Meaning |
|---|---|---|---|
| `$7F00` | `TX_DATA` | W | byte to transmit |
| `$7F01` | `TX_CTRL` | RW | write 1 to send `TX_DATA`; the device clears it to 0 once taken |
| `$7F02` | `RX_DATA` | R | received byte, valid while `RX_CTRL == RX_READY` |
| `$7F03` | `RX_CTRL` | RW | `RX_IDLE` (0) nothing loaded / write to ACK, `RX_READY` (1) byte waiting, `RX_EOF` (2) input exhausted |
| `$7F04` | `HALT` | W | non-zero stops the CPU |
| `$7F05` | `EXIT_CODE` | W | value the emulator reports when `HALT` fires |

`io.c` wraps these as `tx_putc`/`tx_puts`/`tx_put_u16`/`tx_put_u32`/`tx_put_hex8`,
`rx_getc` (returns -1 at end of input), `rx_gets`, and `halt`.

## What the test program does

Given the input line `Hello, 6502!`, `main.c` echoes it back, upper-cases it,
and then prints a series of `name: value ok` lines checking:

- the input length, byte sum, and that a further read reports end of input
- that `crt0.s` copied DATA from ROM and zeroed BSS, and both are writable
- 16-bit and 32-bit multiply, divide, modulo, shifts and signed division from the cc65 runtime
- recursion (`fact`, `fib`) on the C stack
- calls through a function-pointer table (`JMP (abs)`)
- a RODATA table walk and hex formatting

It ends with `failures: N`, `done`, and halts with `N` as the exit code. The
emulator test compares the full transcript and expects exit code 0.
