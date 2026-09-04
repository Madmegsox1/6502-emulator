//! Emulator tests: Klaus Dormann's functional test binary, the cc65 I/O
//! firmware, plus unit tests.

const std = @import("std");

const cpu6502 = @import("cpu.zig").cpu6502;
const reboot = @import("cpu.zig").reboot;
const mem6502 = @import("memory.zig").mem6502;
const inst6502 = @import("opcodes.zig").inst6502;
const exec = @import("exec.zig").exec;
const io = @import("io.zig");

test "Binary file - Functional Tests" {
    const bin = @embedFile("./test-bin/functional_test.bin");

    var cpu = cpu6502{};
    cpu.pc = 0x0400;
    var mem = mem6502{};

    @memcpy(mem.memory[0..], bin[0..]);

    var count: usize = 0;

    while (count < 100_000_000_0) : (count += 1) {
        const old_pc = cpu.pc;
        exec(&cpu, &mem);

        if (cpu.pc == 0x3469) {
            std.debug.print("Passed\n", .{});
            break;
        }

        if (cpu.pc == old_pc) {
            std.debug.print(
                "CPU trapped at ${X:0>4} after {} instructions\n",
                .{ cpu.pc, count },
            );

            std.debug.print(
                "PC:{X:0>4} OP:{X:0>2} A:{X:0>2} X:{X:0>2} Y:{X:0>2} SP:{X:0>2} | C:{} Z:{} I:{} D:{} B:{} V:{} N:{}\n",
                .{
                    cpu.pc,
                    mem.memory[cpu.pc],
                    cpu.accumulator,
                    cpu.index_x,
                    cpu.index_y,
                    cpu.sp,
                    @intFromBool(cpu.carry_flag),
                    @intFromBool(cpu.zero_flag),
                    @intFromBool(cpu.interrupt_d_flag),
                    @intFromBool(cpu.decimal_flag),
                    @intFromBool(cpu.break_command_flag),
                    @intFromBool(cpu.overflow_flag),
                    @intFromBool(cpu.negative_flag),
                },
            );

            break;
        }
    }
    std.debug.print(
        "PC:{X:0>4} OP:{X:0>2} A:{X:0>2} X:{X:0>2} Y:{X:0>2} SP:{X:0>2} | C:{} Z:{} I:{} D:{} B:{} V:{} N:{}\n",
        .{
            cpu.pc,
            mem.memory[cpu.pc],
            cpu.accumulator,
            cpu.index_x,
            cpu.index_y,
            cpu.sp,
            @intFromBool(cpu.carry_flag),
            @intFromBool(cpu.zero_flag),
            @intFromBool(cpu.interrupt_d_flag),
            @intFromBool(cpu.decimal_flag),
            @intFromBool(cpu.break_command_flag),
            @intFromBool(cpu.overflow_flag),
            @intFromBool(cpu.negative_flag),
        },
    );

    try std.testing.expect(cpu.pc == 0x3469);
}

/// Runs a cc65-built ROM against the polled I/O device until it halts.
///
/// The ROM is built from the firmware/ sub-project (`zig build firmware`
/// refreshes `test-bin/io_firmware.bin`).  It expects a 32 KiB image mapped
/// at $8000 with the reset vector at $FFFC.
fn runFirmware(rom: []const u8, input: []const u8, max_steps: usize) !io.IoDevice {
    try std.testing.expectEqual(@as(usize, 0x8000), rom.len);

    var cpu = cpu6502{};
    var mem = mem6502{};
    @memcpy(mem.memory[0x8000..], rom);

    reboot(&cpu, &mem);

    var dev = io.IoDevice{ .input = input };
    var steps: usize = 0;

    while (!dev.halted and steps < max_steps) : (steps += 1) {
        const old_pc = cpu.pc;
        exec(&cpu, &mem);
        dev.poll(&mem);

        if (cpu.pc == old_pc) {
            std.debug.print("CPU trapped at ${X:0>4} after {} instructions\n", .{ cpu.pc, steps });
            break;
        }
    }

    std.debug.print("--- firmware output ({} instructions) ---\n{s}---\n", .{ steps, dev.written() });
    return dev;
}

test "Firmware - cc65 I/O" {
    const rom = @embedFile("./test-bin/io_firmware.bin");

    const expected =
        "6502 cc65 firmware\n" ++
        "echo: Hello, 6502!\n" ++
        "upper: HELLO, 6502!\n" ++
        "len: 12 ok\n" ++
        "sum: 814 ok\n" ++
        "strlen: 12 ok\n" ++
        "eof: 1 ok\n" ++
        "data: 1000 ok\n" ++
        "bss: 0 ok\n" ++
        "bss_text: 0 ok\n" ++
        "data_text: 1 ok\n" ++
        "data_rw: 1234 ok\n" ++
        "bss_rw: 1 ok\n" ++
        "mul16: 56088 ok\n" ++
        "div16: 456 ok\n" ++
        "mod16: 88 ok\n" ++
        "shl16: 32768 ok\n" ++
        "mul32: 65536000 ok\n" ++
        "div32: 14285 ok\n" ++
        "mod32: 5 ok\n" ++
        "neg16: 65413 ok\n" ++
        "fact: 40320 ok\n" ++
        "fib: 144 ok\n" ++
        "fnptr: 16 ok\n" ++
        "rodata: 54 ok\n" ++
        "hex: 00 A5 FF\n" ++
        "failures: 0\n" ++
        "done\n";

    var dev = try runFirmware(rom, "Hello, 6502!\n", 5_000_000);

    try std.testing.expect(dev.halted);
    try std.testing.expectEqualStrings(expected, dev.written());
    try std.testing.expectEqual(@as(u8, 0), dev.exit_code);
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
