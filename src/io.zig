//! Memory-mapped serial + halt device used by the cc65 firmware test.
//!
//! The core reads and writes `mem.memory` directly, so there are no bus hooks
//! to intercept individual accesses.  Instead the device is *polled*: after
//! every `exec` the harness calls `IoDevice.poll`, which looks at the control
//! registers and services whatever the firmware asked for.  From the
//! firmware's side it behaves like a tiny UART with a busy bit.
//!
//! Register map (mirrors `io.h` in the firmware project):
//!
//! | addr  | name      | dir | meaning                                          |
//! |-------|-----------|-----|--------------------------------------------------|
//! | $7F00 | TX_DATA   | W   | byte to transmit                                 |
//! | $7F01 | TX_CTRL   | RW  | firmware writes 1 to send; device clears to 0    |
//! | $7F02 | RX_DATA   | R   | received byte, valid while RX_CTRL == ready      |
//! | $7F03 | RX_CTRL   | RW  | 0 idle/ack, 1 byte ready, 2 end of input         |
//! | $7F04 | HALT      | W   | non-zero stops the CPU                           |
//! | $7F05 | EXIT_CODE | W   | value reported alongside HALT                    |

const mem6502 = @import("memory.zig").mem6502;

pub const base: u16 = 0x7F00;

pub const tx_data: u16 = base + 0;
pub const tx_ctrl: u16 = base + 1;
pub const rx_data: u16 = base + 2;
pub const rx_ctrl: u16 = base + 3;
pub const halt: u16 = base + 4;
pub const exit_code: u16 = base + 5;

pub const rx_idle: u8 = 0;
pub const rx_ready: u8 = 1;
pub const rx_eof: u8 = 2;

pub const IoDevice = struct {
    /// Bytes fed to the firmware through RX_DATA, one per acknowledgement.
    input: []const u8 = "",
    input_pos: usize = 0,

    /// Everything the firmware sent through TX_DATA.
    output: [4096]u8 = undefined,
    output_len: usize = 0,

    halted: bool = false,
    exit_code: u8 = 0,

    /// Service the registers once. Call after every executed instruction.
    pub fn poll(self: *IoDevice, mem: *mem6502) void {
        // TX: take the byte and drop the busy bit.
        if (mem.memory[tx_ctrl] != 0) {
            if (self.output_len < self.output.len) {
                self.output[self.output_len] = mem.memory[tx_data];
                self.output_len += 1;
            }
            mem.memory[tx_ctrl] = 0;
        }

        // RX: when the firmware has acknowledged the previous byte, load the next.
        if (mem.memory[rx_ctrl] == rx_idle) {
            if (self.input_pos < self.input.len) {
                mem.memory[rx_data] = self.input[self.input_pos];
                self.input_pos += 1;
                mem.memory[rx_ctrl] = rx_ready;
            } else {
                mem.memory[rx_ctrl] = rx_eof;
            }
        }

        // HALT
        if (mem.memory[halt] != 0) {
            self.halted = true;
            self.exit_code = mem.memory[exit_code];
        }
    }

    pub fn written(self: *const IoDevice) []const u8 {
        return self.output[0..self.output_len];
    }
};

test "IoDevice handshakes" {
    const std = @import("std");

    var mem = mem6502{};
    var dev = IoDevice{ .input = "ab" };

    // Nothing pending: first poll only preloads the first input byte.
    dev.poll(&mem);
    try std.testing.expectEqual(rx_ready, mem.memory[rx_ctrl]);
    try std.testing.expectEqual(@as(u8, 'a'), mem.memory[rx_data]);
    try std.testing.expectEqual(@as(usize, 0), dev.output_len);

    // Firmware sends a byte.
    mem.memory[tx_data] = 'X';
    mem.memory[tx_ctrl] = 1;
    dev.poll(&mem);
    try std.testing.expectEqual(@as(u8, 0), mem.memory[tx_ctrl]);
    try std.testing.expectEqualStrings("X", dev.written());

    // Firmware acknowledges the input byte: next one is loaded.
    mem.memory[rx_ctrl] = rx_idle;
    dev.poll(&mem);
    try std.testing.expectEqual(rx_ready, mem.memory[rx_ctrl]);
    try std.testing.expectEqual(@as(u8, 'b'), mem.memory[rx_data]);

    // Acknowledging the last byte reports end of input.
    mem.memory[rx_ctrl] = rx_idle;
    dev.poll(&mem);
    try std.testing.expectEqual(rx_eof, mem.memory[rx_ctrl]);

    // HALT with an exit code.
    mem.memory[exit_code] = 7;
    mem.memory[halt] = 1;
    dev.poll(&mem);
    try std.testing.expect(dev.halted);
    try std.testing.expectEqual(@as(u8, 7), dev.exit_code);
}
