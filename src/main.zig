const std = @import("std");
const Io = std.Io;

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

pub const mem6502 = struct { memory: [1024 * 64]u8 = [_]u8{0} ** (1024 * 64) };

pub const mem_vector = struct {
    low: u16,
    high: u16,
};

const zero_page: mem_vector = .{ .low = 0x0000, .high = 0x00ff };

const second_page: mem_vector = .{ .low = 0x0100, .high = 0x01ff };

const interrupt_handler: mem_vector = .{ .low = 0xfffa, .high = 0xfffb };
const reset_vector: mem_vector = .{ .low = 0xfffc, .high = 0xfffd };
const interrupt_request_handler: mem_vector = .{ .low = 0xfffe, .high = 0xffff };

pub fn main(init: std.process.Init) !void {
    _ = init;

    var cpu: cpu6502 = .{};
    var mem: mem6502 = .{};

    reboot(&cpu, &mem);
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

pub const inst6502 = enum(u8) {
    // LDA - Load Accumulator
    LDA_IMMEDIATE = 0xA9,
    LDA_ZERO = 0xA5,
    LDA_ZEROX = 0xB5,
    LDA_ABS = 0xAD,
    LDA_ABSX = 0xBD,
    LDA_ABSY = 0xB9,
    LDA_INDX = 0xA1,
    LDA_INDY = 0xB1,

    // LDX - Load Register index_x
    LDX_IMMEDIATE = 0xA2,
    LDX_ZERO = 0xA6,
    LDX_ZEROY = 0xB6,
    LDX_ABS = 0xAE,
    LDX_ABSY = 0xBE,

    // LDY - Load Register index_y
    LDY_IMMEDIATE = 0xA0,
    LDY_ZERO = 0xA4,
    LDY_ZEROX = 0xB4,
    LDY_ABS = 0xAC,
    LDY_ABSX = 0xBC,

    // LSR - Logical Shift Right
    LSR_A = 0x4A,
    LSR_ZERO = 0x46,
    LSR_ZEROX = 0x56,
    LSR_ABS = 0x4E,
    LSR_ABSX = 0x5E,

    // NOP - No Operation
    NOP = 0xEA,

    // ORA - Logical inclusive OR
    ORA_IMMEDIATE = 0x09,
    ORA_ZERO = 0x05,
    ORA_ZEROX = 0x15,
    ORA_ABS = 0x0D,
    ORA_ABSX = 0x1D,
    ORA_ABSY = 0x19,
    ORA_INDX = 0x01,
    ORA_INDY = 0x11,

    //PHA - Push A to stack
    PHA = 0x48,
    // PHP - Push flags to stack
    PHP = 0x08,
    // PLA - Pull A from stack
    PLA = 0x68,
};

pub fn exec(cpu: *cpu6502, mem: *mem6502) void {
    const instruction = fetch_value(cpu, mem);

    switch (instruction) {
        // LDA
        @intFromEnum(inst6502.LDA_IMMEDIATE) => {
            const b = fetch_value(cpu, mem);
            cpu.accumulator = b;
            updateZN(cpu, b);
        },
        @intFromEnum(inst6502.LDA_ZERO) => {
            const address = fetch_value(cpu, mem);
            const b = mem.memory[address];
            cpu.accumulator = b;
            updateZN(cpu, b);
        },
        @intFromEnum(inst6502.LDA_ZEROX) => {
            const address = fetch_value(cpu, mem) +% cpu.index_x;
            const b = mem.memory[address];
            cpu.accumulator = b;
            updateZN(cpu, b);
        },
        @intFromEnum(inst6502.LDA_ABS) => {
            const address = fetch_valueu16(cpu, mem);
            const b = mem.memory[address];

            cpu.accumulator = b;
            updateZN(cpu, b);
        },
        @intFromEnum(inst6502.LDA_ABSX) => {
            const address = fetch_valueu16(cpu, mem) +% @as(u16, cpu.index_x);
            const b = mem.memory[address];

            cpu.accumulator = b;
            updateZN(cpu, b);
        },
        @intFromEnum(inst6502.LDA_ABSY) => {
            const address = fetch_valueu16(cpu, mem) +% @as(u16, cpu.index_y);
            const b = mem.memory[address];

            cpu.accumulator = b;
            updateZN(cpu, b);
        },
        @intFromEnum(inst6502.LDA_INDX) => {
            const pointer_addr = fetch_value(cpu, mem) +% cpu.index_x;
            const pointer_l = mem.memory[pointer_addr];
            const pointer_h = mem.memory[pointer_addr +% 1];

            const address: u16 = @as(u16, pointer_l) | (@as(u16, pointer_h) << 8);
            const b = mem.memory[address];

            cpu.accumulator = b;
            updateZN(cpu, b);
        },
        @intFromEnum(inst6502.LDA_INDY) => {
            const pointer_addr = fetch_value(cpu, mem);
            const pointer_l = mem.memory[pointer_addr];
            const pointer_h = mem.memory[pointer_addr +% 1];

            const address: u16 = @as(u16, pointer_l) | (@as(u16, pointer_h) << 8);
            const b = mem.memory[address +% cpu.index_y];

            cpu.accumulator = b;
            updateZN(cpu, b);
        },

        //LDX

        @intFromEnum(inst6502.LDX_IMMEDIATE) => {
            const b = fetch_value(cpu, mem);
            cpu.index_x = b;
            updateZN(cpu, b);
        },
        @intFromEnum(inst6502.LDX_ZERO) => {
            const address = fetch_value(cpu, mem);
            const b = mem.memory[address];
            cpu.index_x = b;
            updateZN(cpu, b);
        },
        @intFromEnum(inst6502.LDX_ZEROY) => {
            const address = fetch_value(cpu, mem) +% cpu.index_y;
            const b = mem.memory[address];
            cpu.index_x = b;
            updateZN(cpu, b);
        },
        @intFromEnum(inst6502.LDX_ABS) => {
            const address = fetch_valueu16(cpu, mem);
            const b = mem.memory[address];
            cpu.index_x = b;
            updateZN(cpu, b);
        },
        @intFromEnum(inst6502.LDX_ABSY) => {
            const address = fetch_valueu16(cpu, mem) +% cpu.index_y;
            const b = mem.memory[address];
            cpu.index_x = b;
            updateZN(cpu, b);
        },

        // LDY

        @intFromEnum(inst6502.LDY_IMMEDIATE) => {
            const b = fetch_value(cpu, mem);
            cpu.index_y = b;
            updateZN(cpu, b);
        },
        @intFromEnum(inst6502.LDY_ZERO) => {
            const address = fetch_value(cpu, mem);
            const b = mem.memory[address];
            cpu.index_y = b;
            updateZN(cpu, b);
        },
        @intFromEnum(inst6502.LDY_ZEROX) => {
            const address = fetch_value(cpu, mem) +% cpu.index_y;
            const b = mem.memory[address];
            cpu.index_y = b;
            updateZN(cpu, b);
        },
        @intFromEnum(inst6502.LDY_ABS) => {
            const address = fetch_valueu16(cpu, mem);
            const b = mem.memory[address];
            cpu.index_y = b;
            updateZN(cpu, b);
        },
        @intFromEnum(inst6502.LDY_ABSX) => {
            const address = fetch_valueu16(cpu, mem) +% cpu.index_y;
            const b = mem.memory[address];
            cpu.index_y = b;
            updateZN(cpu, b);
        },

        // LSR
        @intFromEnum(inst6502.LSR_A) => {
            cpu.carry_flag = (cpu.accumulator & 0x01) != 0;

            cpu.accumulator >>= 1;
            cpu.zero_flag = cpu.accumulator == 0;
            cpu.negative_flag = false;
        },
        @intFromEnum(inst6502.LSR_ZERO) => {
            const address = fetch_value(cpu, mem);
            var b = mem.memory[address];
            cpu.carry_flag = (b & 0x01) != 0;

            b >>= 1;
            mem.memory[address] = b;
            cpu.zero_flag = b == 0;
            cpu.negative_flag = false;
        },
        @intFromEnum(inst6502.LSR_ZEROX) => {
            const address = fetch_value(cpu, mem) +% cpu.index_x;
            var b = mem.memory[address];
            cpu.carry_flag = (b & 0x01) != 0;

            b >>= 1;
            mem.memory[address] = b;
            cpu.zero_flag = b == 0;
            cpu.negative_flag = false;
        },
        @intFromEnum(inst6502.LSR_ABS) => {
            const address = fetch_valueu16(cpu, mem);
            var b = mem.memory[address];
            cpu.carry_flag = (b & 0x01) != 0;

            b >>= 1;
            mem.memory[address] = b;
            cpu.zero_flag = b == 0;
            cpu.negative_flag = false;
        },
        @intFromEnum(inst6502.LSR_ABSX) => {
            const address = fetch_valueu16(cpu, mem) +% cpu.index_x;
            var b = mem.memory[address];
            cpu.carry_flag = (b & 0x01) != 0;

            b >>= 1;
            mem.memory[address] = b;
            cpu.zero_flag = b == 0;
            cpu.negative_flag = false;
        },
        // NOP
        @intFromEnum(inst6502.NOP) => {},

        // ORA
        @intFromEnum(inst6502.ORA_IMMEDIATE) => {
            const b = fetch_value(cpu, mem);
            cpu.accumulator |= b;
            updateZN(cpu, cpu.accumulator);
        },
        @intFromEnum(inst6502.ORA_ZERO) => {
            const address = fetch_value(cpu, mem);
            const b = mem.memory[address];
            cpu.accumulator |= b;
            updateZN(cpu, cpu.accumulator);
        },
        @intFromEnum(inst6502.ORA_ZEROX) => {
            const address = fetch_value(cpu, mem) +% cpu.index_x;
            const b = mem.memory[address];
            cpu.accumulator |= b;
            updateZN(cpu, cpu.accumulator);
        },
        @intFromEnum(inst6502.ORA_ABS) => {
            const address = fetch_valueu16(cpu, mem);
            const b = mem.memory[address];
            cpu.accumulator |= b;
            updateZN(cpu, cpu.accumulator);
        },
        @intFromEnum(inst6502.ORA_ABSX) => {
            const address = fetch_valueu16(cpu, mem) +% @as(u16, cpu.index_x);
            const b = mem.memory[address];
            cpu.accumulator |= b;
            updateZN(cpu, cpu.accumulator);
        },
        @intFromEnum(inst6502.ORA_ABSY) => {
            const address = fetch_valueu16(cpu, mem) +% @as(u16, cpu.index_y);
            const b = mem.memory[address];
            cpu.accumulator |= b;
            updateZN(cpu, cpu.accumulator);
        },
        @intFromEnum(inst6502.ORA_INDX) => {
            const pointer_addr = fetch_value(cpu, mem) +% cpu.index_x;
            const pointer_l = mem.memory[pointer_addr];
            const pointer_h = mem.memory[pointer_addr +% 1];

            const address: u16 = @as(u16, pointer_l) | (@as(u16, pointer_h) << 8);
            const b = mem.memory[address];

            cpu.accumulator |= b;
            updateZN(cpu, cpu.accumulator);
        },
        @intFromEnum(inst6502.ORA_INDY) => {
            const pointer_addr = fetch_value(cpu, mem);
            const pointer_l = mem.memory[pointer_addr];
            const pointer_h = mem.memory[pointer_addr +% 1];

            const address: u16 = @as(u16, pointer_l) | (@as(u16, pointer_h) << 8);
            const b = mem.memory[address +% cpu.index_y];

            cpu.accumulator |= b;
            updateZN(cpu, cpu.accumulator);
        },

        // PHA
        @intFromEnum(inst6502.PHA) => {
            const stack_addr = second_page.low | @as(u16, cpu.sp);
            mem.memory[stack_addr] = cpu.accumulator;
            cpu.sp -%= 1;
        },

        // PHP
        @intFromEnum(inst6502.PHP) => {
            const byte: u8 = @as(u8, @intFromBool(cpu.carry_flag)) |
                (@as(u8, @intFromBool(cpu.zero_flag)) << 1) |
                (@as(u8, @intFromBool(cpu.interrupt_d_flag)) << 2) |
                (@as(u8, @intFromBool(cpu.decimal_flag)) << 3) |
                (1 << 4) | // Break flag
                (1 << 5) | // filler
                (@as(u8, @intFromBool(cpu.overflow_flag)) << 6) |
                (@as(u8, @intFromBool(cpu.negative_flag)) << 7);

            const stack_addr = second_page.low | @as(u16, cpu.sp);
            mem.memory[stack_addr] = byte;
            cpu.sp -%= 1;
        },

        // PLA
        @intFromEnum(inst6502.PLA) => {
            const stack_addr = second_page.low | @as(u16, cpu.sp);
            cpu.accumulator = mem.memory[stack_addr];
            cpu.sp +%= 1;
        },

        else => {
            std.log.err("Instruction not recognised 0x{x}", .{instruction});
        },
    }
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

test "LDA addressing modes" {
    var cpu = cpu6502{
        .pc = 0x8000,
        .sp = 0xFD,
        .accumulator = 0,
        .index_x = 0,
        .index_y = 0,

        .carry_flag = false,
        .zero_flag = false,
        .interrupt_d_flag = true,
        .decimal_flag = false,
        .break_command_flag = false,
        .overflow_flag = false,
        .negative_flag = false,
    };

    var mem = mem6502{
        .memory = [_]u8{0} ** (1024 * 64),
    };

    // LDA Immediate
    cpu.pc = 0x8000;

    mem.memory[0x8000] = @intFromEnum(inst6502.LDA_IMMEDIATE);
    mem.memory[0x8001] = 0x42;

    exec(&cpu, &mem);

    try std.testing.expectEqual(@as(u8, 0x42), cpu.accumulator);
    try std.testing.expect(!cpu.zero_flag);
    try std.testing.expect(!cpu.negative_flag);

    // LDA Zero Page
    cpu.pc = 0x8100;

    mem.memory[0x8100] = @intFromEnum(inst6502.LDA_ZERO);
    mem.memory[0x8101] = 0x20;

    mem.memory[0x0020] = 0x55;

    exec(&cpu, &mem);

    try std.testing.expectEqual(@as(u8, 0x55), cpu.accumulator);

    // LDA Zero Page,X
    cpu.pc = 0x8200;
    cpu.index_x = 0x05;

    mem.memory[0x8200] = @intFromEnum(inst6502.LDA_ZEROX);
    mem.memory[0x8201] = 0x20;

    // $20 + X($05) = $25
    mem.memory[0x0025] = 0x66;

    exec(&cpu, &mem);

    try std.testing.expectEqual(@as(u8, 0x66), cpu.accumulator);

    // LDA Absolute
    cpu.pc = 0x8300;

    mem.memory[0x8300] = @intFromEnum(inst6502.LDA_ABS);
    mem.memory[0x8301] = 0x34;
    mem.memory[0x8302] = 0x12;

    mem.memory[0x1234] = 0x77;

    exec(&cpu, &mem);

    try std.testing.expectEqual(@as(u8, 0x77), cpu.accumulator);

    // LDA Absolute,X
    cpu.pc = 0x8400;
    cpu.index_x = 0x05;

    mem.memory[0x8400] = @intFromEnum(inst6502.LDA_ABSX);
    mem.memory[0x8401] = 0x34;
    mem.memory[0x8402] = 0x12;

    // $1234 + $05 = $1239
    mem.memory[0x1239] = 0x88;

    exec(&cpu, &mem);

    try std.testing.expectEqual(@as(u8, 0x88), cpu.accumulator);

    // LDA Absolute,Y
    cpu.pc = 0x8500;
    cpu.index_y = 0x04;

    mem.memory[0x8500] = @intFromEnum(inst6502.LDA_ABSY);
    mem.memory[0x8501] = 0x34;
    mem.memory[0x8502] = 0x12;

    // $1234 + $04 = $1238
    mem.memory[0x1238] = 0x99;

    exec(&cpu, &mem);

    try std.testing.expectEqual(@as(u8, 0x99), cpu.accumulator);

    // LDA ($20,X)
    cpu.pc = 0x8600;
    cpu.index_x = 0x04;

    mem.memory[0x8600] = @intFromEnum(inst6502.LDA_INDX);
    mem.memory[0x8601] = 0x20;

    // $20 + X($04) = $24
    //
    // $24 = low byte
    // $25 = high byte
    // pointer = $4000
    mem.memory[0x0024] = 0x00;
    mem.memory[0x0025] = 0x40;

    mem.memory[0x4000] = 0xAB;

    exec(&cpu, &mem);

    try std.testing.expectEqual(@as(u8, 0xAB), cpu.accumulator);

    // LDA ($20),Y
    cpu.pc = 0x8700;
    cpu.index_y = 0x05;

    mem.memory[0x8700] = @intFromEnum(inst6502.LDA_INDY);
    mem.memory[0x8701] = 0x20;

    // $20/$21 contains pointer $4000
    mem.memory[0x0020] = 0x00;
    mem.memory[0x0021] = 0x40;

    // $4000 + Y($05) = $4005
    mem.memory[0x4005] = 0xCD;

    exec(&cpu, &mem);

    try std.testing.expectEqual(@as(u8, 0xCD), cpu.accumulator);
}
