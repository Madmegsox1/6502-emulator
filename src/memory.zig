//! 64 KiB address space, well-known pages/vectors and the hardware stack.

const cpu6502 = @import("cpu.zig").cpu6502;

pub const mem6502 = struct { memory: [1024 * 64]u8 = [_]u8{0} ** (1024 * 64) };

pub const mem_vector = struct {
    low: u16,
    high: u16,
};

pub const zero_page: mem_vector = .{ .low = 0x0000, .high = 0x00ff };

pub const second_page: mem_vector = .{ .low = 0x0100, .high = 0x01ff };

pub const interrupt_handler: mem_vector = .{ .low = 0xfffa, .high = 0xfffb };
pub const reset_vector: mem_vector = .{ .low = 0xfffc, .high = 0xfffd };
pub const interrupt_request_handler: mem_vector = .{ .low = 0xfffe, .high = 0xffff };

pub fn push(cpu: *cpu6502, mem: *mem6502, value: u8) void {
    const addr: u16 = second_page.low | @as(u16, cpu.sp);
    mem.memory[addr] = value;
    cpu.sp -%= 1;
}

pub fn pop(cpu: *cpu6502, mem: *mem6502) u8 {
    cpu.sp +%= 1;
    const addr: u16 = second_page.low | @as(u16, cpu.sp);
    return mem.memory[addr];
}
