//! CPU state: registers, status flags, flag packing/unpacking and reset.

const memory = @import("memory.zig");
const mem6502 = memory.mem6502;
const reset_vector = memory.reset_vector;

pub const cpu6502 = packed struct {
    // program counter
    pc: u16 = 0,
    //stack pointer
    sp: u8 = 0,
    //registers
    accumulator: u8 = 0,
    index_x: u8 = 0,
    index_y: u8 = 0,

    // flags
    carry_flag: bool = false,
    zero_flag: bool = false,
    interrupt_d_flag: bool = false,
    decimal_flag: bool = false,
    break_command_flag: bool = false,
    overflow_flag: bool = false,
    negative_flag: bool = false,
};

pub fn set_flags(cpu: *cpu6502, byte: u8) void {
    cpu.carry_flag = (byte & 1) == 1;
    cpu.zero_flag = (byte >> 1 & 1) == 1;
    cpu.interrupt_d_flag = (byte >> 2 & 1) == 1;
    cpu.decimal_flag = (byte >> 3 & 1) == 1;
    cpu.break_command_flag = (byte >> 4 & 1) == 1;
    cpu.overflow_flag = (byte >> 6 & 1) == 1;
    cpu.negative_flag = (byte >> 7 & 1) == 1;
}

pub fn get_flags(cpu: *cpu6502) u8 {
    const byte: u8 = @as(u8, @intFromBool(cpu.carry_flag)) |
        (@as(u8, @intFromBool(cpu.zero_flag)) << 1) |
        (@as(u8, @intFromBool(cpu.interrupt_d_flag)) << 2) |
        (@as(u8, @intFromBool(cpu.decimal_flag)) << 3) |
        (@as(u8, @intFromBool(cpu.break_command_flag)) << 4) | // Break flag
        (1 << 5) | // filler
        (@as(u8, @intFromBool(cpu.overflow_flag)) << 6) |
        (@as(u8, @intFromBool(cpu.negative_flag)) << 7);
    return byte;
}

pub fn updateZN(cpu: *cpu6502, b: u8) void {
    cpu.zero_flag = b == 0;
    cpu.negative_flag = (b & (1 << 7) != 0);
}

pub fn reboot(cpu: *cpu6502, mem: *mem6502) void {
    cpu.pc = @as(u16, mem.memory[reset_vector.low]) | (@as(u16, mem.memory[reset_vector.high]) << 8);
    cpu.sp = 0xfd;
    cpu.interrupt_d_flag = true;
}
