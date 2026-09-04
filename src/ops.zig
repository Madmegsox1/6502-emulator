//! Shared instruction helpers: relative branching, ADC and SBC.

const cpu_state = @import("cpu.zig");
const cpu6502 = cpu_state.cpu6502;
const updateZN = cpu_state.updateZN;

const mem6502 = @import("memory.zig").mem6502;
const fetch_value = @import("addressing.zig").fetch_value;

pub fn branch(cpu: *cpu6502, mem: *mem6502, condition: bool) void {
    const offset: i8 = @bitCast(fetch_value(cpu, mem));

    if (condition) {
        const pc: i32 = cpu.pc;
        const new_pc = pc + offset;
        cpu.pc = @intCast(new_pc & 0xFFFF);
    }
}

pub fn adc(cpu: *cpu6502, value: u8) void {
    const a = cpu.accumulator;
    const carry_in: u16 = @intFromBool(cpu.carry_flag);

    const binary_sum: u16 = @as(u16, a) + @as(u16, value) + carry_in;

    const binary_rest: u8 = @truncate(binary_sum);

    cpu.overflow_flag = ((~(a ^ value) & (a ^ binary_rest) & 0x80) != 0);

    if (cpu.decimal_flag) {
        var decimal_sum = binary_sum;

        const low_sum = @as(u16, a & 0x0F) + @as(u16, value & 0x0F) + carry_in;
        if (low_sum > 9) decimal_sum += 0x06;

        if (decimal_sum > 0x99) {
            decimal_sum += 0x60;
        }

        cpu.carry_flag = decimal_sum > 0xFF;
        cpu.accumulator = @truncate(decimal_sum);
        return;
    }

    cpu.carry_flag = binary_sum > 0xFF;
    cpu.accumulator = binary_rest;
    updateZN(cpu, binary_rest);
}

pub fn sbc(cpu: *cpu6502, value: u8) void {
    const a = cpu.accumulator;

    const borrow: u16 = @intFromBool(!cpu.carry_flag);

    const binary_diff: u16 = @as(u16, a) -% @as(u16, value) -% borrow;

    const binary_res: u8 = @truncate(binary_diff);

    cpu.overflow_flag = ((a ^ binary_res) & (a ^ value) & 0x80) != 0;

    cpu.carry_flag = @as(u16, a) >= (@as(u16, value) + borrow);

    if (cpu.decimal_flag) {
        const signed_borrow: i16 = @intCast(borrow);

        var decimal_diff: i16 = @as(i16, a) - @as(i16, value) - signed_borrow;

        if (@as(i16, a & 0x0F) - signed_borrow < @as(i16, value & 0x0F)) {
            decimal_diff -= 0x06;
        }

        if (decimal_diff < 0) {
            decimal_diff -= 0x60;
        }

        if (decimal_diff < 0) {
            decimal_diff += 0x100;
        }

        cpu.accumulator = @intCast(decimal_diff);
        return;
    }

    cpu.accumulator = binary_res;
    updateZN(cpu, binary_res);
}
