//! Addressing modes and operand fetching.

const cpu6502 = @import("cpu.zig").cpu6502;
const mem6502 = @import("memory.zig").mem6502;

pub const mode6502 = enum { ZERO, ZEROX, ZEROY, ABS, ABSX, ABSY, IND, INDX, INDY };

pub fn fetch_addr(cpu: *cpu6502, mem: *mem6502, mode: mode6502) u16 {
    // could make mode a union inline
    switch (mode) {
        .ZERO => {
            return @as(u16, fetch_value(cpu, mem));
        },
        .ZEROX => {
            return @as(u16, fetch_value(cpu, mem) +% cpu.index_x);
        },
        .ZEROY => {
            return @as(u16, fetch_value(cpu, mem) +% cpu.index_y);
        },
        .ABS => {
            return fetch_valueu16(cpu, mem);
        },
        .ABSX => {
            return fetch_valueu16(cpu, mem) +% @as(u16, cpu.index_x);
        },
        .ABSY => {
            return fetch_valueu16(cpu, mem) +% @as(u16, cpu.index_y);
        },
        .IND => {
            const pointer_addr = fetch_valueu16(cpu, mem);

            const pointer_l = mem.memory[pointer_addr];
            const pointer_h = mem.memory[(pointer_addr & 0xFF00) | ((pointer_addr +% 1) & 0x00FF)];

            return @as(u16, pointer_l) | (@as(u16, pointer_h) << 8);
        },
        .INDX => {
            const pointer_addr = fetch_value(cpu, mem) +% cpu.index_x;
            const pointer_l = mem.memory[pointer_addr];
            const pointer_h = mem.memory[pointer_addr +% 1];

            return @as(u16, pointer_l) | (@as(u16, pointer_h) << 8);
        },
        .INDY => {
            const pointer_addr = fetch_value(cpu, mem);
            const pointer_l = mem.memory[pointer_addr];
            const pointer_h = mem.memory[pointer_addr +% 1];

            return (@as(u16, pointer_l) | (@as(u16, pointer_h) << 8)) +% @as(u16, cpu.index_y);
        },
    }
}

pub fn fetch_valueu16(cpu: *cpu6502, mem: *mem6502) u16 {
    const low = fetch_value(cpu, mem);
    const high = fetch_value(cpu, mem);

    return @as(u16, low) | (@as(u16, high) << 8);
}

pub fn fetch_value(cpu: *cpu6502, mem: *mem6502) u8 {
    const value = mem.memory[cpu.pc];
    cpu.pc +%= 1;
    return value;
}
