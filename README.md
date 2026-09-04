# WIP 6502 Emulator in zig

**CPU arch source** [Source](https://6502.org/users/obelisk/6502/reference.html)

## Layout

| File | Contents |
|---|---|
| `src/main.zig` | Entry point; also pulls every module into `zig build test` |
| `src/cpu.zig` | `cpu6502` registers/flags, `set_flags`/`get_flags`, `updateZN`, `reboot` |
| `src/memory.zig` | `mem6502` 64 KiB RAM, page/vector constants, stack `push`/`pop` |
| `src/opcodes.zig` | `inst6502` opcode table |
| `src/addressing.zig` | `mode6502` and operand fetching (`fetch_value`, `fetch_valueu16`, `fetch_addr`) |
| `src/ops.zig` | Shared instruction helpers: `branch`, `adc`, `sbc` |
| `src/exec.zig` | `exec` – fetch/decode/execute one instruction |
| `src/io.zig` | `IoDevice` – polled memory-mapped serial + halt device at `$7F00` |
| `src/tests.zig` | Functional test (`test-bin/functional_test.bin`), cc65 firmware test (`test-bin/io_firmware.bin`) and unit tests |
| `firmware/` | Sub-project: C test firmware built with cc65 (see [firmware/README.md](firmware/README.md)) |

## Firmware test

`src/test-bin/io_firmware.bin` is a 32 KiB ROM built with cc65 from the
`firmware/` sub-project. The test maps it at `$8000`, resets through the vector
at `$FFFC`, feeds it a line of input and compares everything it prints.

The core has no bus hooks, so I/O is a polled handshake: after every `exec` the
test calls `IoDevice.poll`, which services the registers below.

| Address | Register | Meaning |
|---|---|---|
| `$7F00` | `TX_DATA` | byte to transmit |
| `$7F01` | `TX_CTRL` | firmware writes 1 to send; device clears to 0 once taken |
| `$7F02` | `RX_DATA` | received byte, valid while `RX_CTRL == 1` |
| `$7F03` | `RX_CTRL` | 0 idle/ack, 1 byte ready, 2 end of input |
| `$7F04` | `HALT` | non-zero stops the CPU |
| `$7F05` | `EXIT_CODE` | value reported alongside `HALT` |

Rebuild the ROM with `zig build firmware` (needs cc65 on the `PATH`), then
`zig build test`. The checked-in ROM means cc65 is not required just to run
the tests.
