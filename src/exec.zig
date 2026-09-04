//! Fetch/decode/execute: runs a single instruction at the program counter.

const std = @import("std");

const cpu_state = @import("cpu.zig");
const cpu6502 = cpu_state.cpu6502;
const set_flags = cpu_state.set_flags;
const get_flags = cpu_state.get_flags;
const updateZN = cpu_state.updateZN;

const memory = @import("memory.zig");
const mem6502 = memory.mem6502;
const push = memory.push;
const pop = memory.pop;
const interrupt_request_handler = memory.interrupt_request_handler;

const addressing = @import("addressing.zig");
const fetch_value = addressing.fetch_value;
const fetch_addr = addressing.fetch_addr;

const ops = @import("ops.zig");
const branch = ops.branch;
const adc = ops.adc;
const sbc = ops.sbc;

const inst6502 = @import("opcodes.zig").inst6502;

pub fn exec(cpu: *cpu6502, mem: *mem6502) void {
    const instruction = fetch_value(cpu, mem);

    switch (instruction) {
        // ADC
        @intFromEnum(inst6502.ADC_IMMEDIATE) => {
            const value = fetch_value(cpu, mem);
            adc(cpu, value);
        },
        @intFromEnum(inst6502.ADC_ZERO) => {
            const address = fetch_addr(cpu, mem, .ZERO);
            const value = mem.memory[address];
            adc(cpu, value);
        },
        @intFromEnum(inst6502.ADC_ZEROX) => {
            const address = fetch_addr(cpu, mem, .ZEROX);
            const value = mem.memory[address];
            adc(cpu, value);
        },
        @intFromEnum(inst6502.ADC_ABS) => {
            const address = fetch_addr(cpu, mem, .ABS);
            const value = mem.memory[address];
            adc(cpu, value);
        },
        @intFromEnum(inst6502.ADC_ABSX) => {
            const address = fetch_addr(cpu, mem, .ABSX);
            const value = mem.memory[address];
            adc(cpu, value);
        },
        @intFromEnum(inst6502.ADC_ABSY) => {
            const address = fetch_addr(cpu, mem, .ABSY);
            const value = mem.memory[address];
            adc(cpu, value);
        },
        @intFromEnum(inst6502.ADC_INDX) => {
            const address = fetch_addr(cpu, mem, .INDX);
            const value = mem.memory[address];
            adc(cpu, value);
        },
        @intFromEnum(inst6502.ADC_INDY) => {
            const address = fetch_addr(cpu, mem, .INDY);
            const value = mem.memory[address];
            adc(cpu, value);
        },

        @intFromEnum(inst6502.AND_IMMEDIATE) => {
            const value = fetch_value(cpu, mem);
            cpu.accumulator &= value;
            updateZN(cpu, cpu.accumulator);
        },
        @intFromEnum(inst6502.AND_ZERO) => {
            const address = fetch_addr(cpu, mem, .ZERO);
            const value = mem.memory[address];

            cpu.accumulator &= value;
            updateZN(cpu, cpu.accumulator);
        },
        @intFromEnum(inst6502.AND_ZEROX) => {
            const address = fetch_addr(cpu, mem, .ZEROX);
            const value = mem.memory[address];

            cpu.accumulator &= value;
            updateZN(cpu, cpu.accumulator);
        },
        @intFromEnum(inst6502.AND_ABS) => {
            const address = fetch_addr(cpu, mem, .ABS);
            const value = mem.memory[address];

            cpu.accumulator &= value;
            updateZN(cpu, cpu.accumulator);
        },
        @intFromEnum(inst6502.AND_ABSX) => {
            const address = fetch_addr(cpu, mem, .ABSX);
            const value = mem.memory[address];

            cpu.accumulator &= value;
            updateZN(cpu, cpu.accumulator);
        },
        @intFromEnum(inst6502.AND_ABSY) => {
            const address = fetch_addr(cpu, mem, .ABSY);
            const value = mem.memory[address];

            cpu.accumulator &= value;
            updateZN(cpu, cpu.accumulator);
        },
        @intFromEnum(inst6502.AND_INDX) => {
            const address = fetch_addr(cpu, mem, .INDX);
            const value = mem.memory[address];

            cpu.accumulator &= value;
            updateZN(cpu, cpu.accumulator);
        },
        @intFromEnum(inst6502.AND_INDY) => {
            const address = fetch_addr(cpu, mem, .INDY);
            const value = mem.memory[address];

            cpu.accumulator &= value;
            updateZN(cpu, cpu.accumulator);
        },

        // ASL

        @intFromEnum(inst6502.ASL_A) => {
            cpu.carry_flag = ((cpu.accumulator >> 7) & 1) == 1;
            cpu.accumulator <<= 1;
            updateZN(cpu, cpu.accumulator);
        },
        @intFromEnum(inst6502.ASL_ZERO) => {
            const address = fetch_addr(cpu, mem, .ZERO);
            var value = mem.memory[address];

            cpu.carry_flag = ((value >> 7) & 1) == 1;
            value <<= 1;
            mem.memory[address] = value;
            updateZN(cpu, value);
        },
        @intFromEnum(inst6502.ASL_ZEROX) => {
            const address = fetch_addr(cpu, mem, .ZEROX);
            var value = mem.memory[address];

            cpu.carry_flag = ((value >> 7) & 1) == 1;
            value <<= 1;
            mem.memory[address] = value;
            updateZN(cpu, value);
        },

        @intFromEnum(inst6502.ASL_ABS) => {
            const address = fetch_addr(cpu, mem, .ABS);
            var value = mem.memory[address];

            cpu.carry_flag = ((value >> 7) & 1) == 1;
            value <<= 1;
            mem.memory[address] = value;
            updateZN(cpu, value);
        },
        @intFromEnum(inst6502.ASL_ABSX) => {
            const address = fetch_addr(cpu, mem, .ABSX);
            var value = mem.memory[address];

            cpu.carry_flag = ((value >> 7) & 1) == 1;
            value <<= 1;
            mem.memory[address] = value;
            updateZN(cpu, value);
        },
        // BCC
        @intFromEnum(inst6502.BCC) => {
            branch(cpu, mem, !cpu.carry_flag);
        },
        // BCS
        @intFromEnum(inst6502.BCS) => {
            branch(cpu, mem, cpu.carry_flag);
        },
        //BEQ
        @intFromEnum(inst6502.BEQ) => {
            branch(cpu, mem, cpu.zero_flag);
        },
        //BNE
        @intFromEnum(inst6502.BNE) => {
            branch(cpu, mem, !cpu.zero_flag);
        },
        // BIT
        @intFromEnum(inst6502.BIT_ZERO) => {
            const value = mem.memory[fetch_addr(cpu, mem, .ZERO)];
            const res = cpu.accumulator & value;
            cpu.zero_flag = res == 0;

            cpu.negative_flag = ((value >> 7) & 1) == 1;
            cpu.overflow_flag = ((value >> 6) & 1) == 1;
        },
        @intFromEnum(inst6502.BIT_ABS) => {
            const value = mem.memory[fetch_addr(cpu, mem, .ABS)];
            const res = cpu.accumulator & value;
            cpu.zero_flag = res == 0;

            cpu.negative_flag = ((value >> 7) & 1) == 1;
            cpu.overflow_flag = ((value >> 6) & 1) == 1;
        },

        // BMI

        @intFromEnum(inst6502.BMI) => {
            branch(cpu, mem, cpu.negative_flag);
        },

        // BPL

        @intFromEnum(inst6502.BPL) => {
            branch(cpu, mem, !cpu.negative_flag);
        },

        // BRK

        @intFromEnum(inst6502.BRK) => {
            cpu.pc +%= 1;
            push(cpu, mem, @truncate(cpu.pc >> 8));
            push(cpu, mem, @truncate(cpu.pc));

            push(cpu, mem, get_flags(cpu) | 0x10);
            cpu.interrupt_d_flag = true;
            const low = mem.memory[interrupt_request_handler.low];
            const high = mem.memory[interrupt_request_handler.high];
            cpu.pc = @as(u16, low) | (@as(u16, high) << 8);
        },

        // BVC

        @intFromEnum(inst6502.BVC) => {
            branch(cpu, mem, !cpu.overflow_flag);
        },

        // BVS

        @intFromEnum(inst6502.BVS) => {
            branch(cpu, mem, cpu.overflow_flag);
        },

        // CLC

        @intFromEnum(inst6502.CLC) => {
            cpu.carry_flag = false;
        },

        // CLD

        @intFromEnum(inst6502.CLD) => {
            cpu.decimal_flag = false;
        },

        // CLI

        @intFromEnum(inst6502.CLI) => {
            cpu.interrupt_d_flag = false;
        },

        // CLV

        @intFromEnum(inst6502.CLV) => {
            cpu.overflow_flag = false;
        },

        // CMP

        @intFromEnum(inst6502.CMP_IMMEDIATE) => {
            const value = fetch_value(cpu, mem);
            const res = cpu.accumulator -% value;

            cpu.carry_flag = cpu.accumulator >= value;
            updateZN(cpu, res);
        },
        @intFromEnum(inst6502.CMP_ZERO) => {
            const value = mem.memory[fetch_addr(cpu, mem, .ZERO)];
            const res = cpu.accumulator -% value;

            cpu.carry_flag = cpu.accumulator >= value;
            updateZN(cpu, res);
        },
        @intFromEnum(inst6502.CMP_ZEROX) => {
            const value = mem.memory[fetch_addr(cpu, mem, .ZEROX)];
            const res = cpu.accumulator -% value;

            cpu.carry_flag = cpu.accumulator >= value;
            updateZN(cpu, res);
        },
        @intFromEnum(inst6502.CMP_ABS) => {
            const value = mem.memory[fetch_addr(cpu, mem, .ABS)];
            const res = cpu.accumulator -% value;

            cpu.carry_flag = cpu.accumulator >= value;
            updateZN(cpu, res);
        },
        @intFromEnum(inst6502.CMP_ABSX) => {
            const value = mem.memory[fetch_addr(cpu, mem, .ABSX)];
            const res = cpu.accumulator -% value;

            cpu.carry_flag = cpu.accumulator >= value;
            updateZN(cpu, res);
        },
        @intFromEnum(inst6502.CMP_ABSY) => {
            const value = mem.memory[fetch_addr(cpu, mem, .ABSY)];
            const res = cpu.accumulator -% value;

            cpu.carry_flag = cpu.accumulator >= value;
            updateZN(cpu, res);
        },
        @intFromEnum(inst6502.CMP_INDX) => {
            const value = mem.memory[fetch_addr(cpu, mem, .INDX)];
            const res = cpu.accumulator -% value;

            cpu.carry_flag = cpu.accumulator >= value;
            updateZN(cpu, res);
        },
        @intFromEnum(inst6502.CMP_INDY) => {
            const value = mem.memory[fetch_addr(cpu, mem, .INDY)];
            const res = cpu.accumulator -% value;

            cpu.carry_flag = cpu.accumulator >= value;
            updateZN(cpu, res);
        },

        // CPX

        @intFromEnum(inst6502.CPX_IMMEDIATE) => {
            const value = fetch_value(cpu, mem);
            const res = cpu.index_x -% value;
            cpu.carry_flag = cpu.index_x >= value;
            updateZN(cpu, res);
        },

        @intFromEnum(inst6502.CPX_ZERO) => {
            const value = mem.memory[fetch_addr(cpu, mem, .ZERO)];
            const res = cpu.index_x -% value;
            cpu.carry_flag = cpu.index_x >= value;
            updateZN(cpu, res);
        },
        @intFromEnum(inst6502.CPX_ABS) => {
            const value = mem.memory[fetch_addr(cpu, mem, .ABS)];
            const res = cpu.index_x -% value;
            cpu.carry_flag = cpu.index_x >= value;
            updateZN(cpu, res);
        },

        // CPY

        @intFromEnum(inst6502.CPY_IMMEDIATE) => {
            const value = fetch_value(cpu, mem);
            const res = cpu.index_y -% value;
            cpu.carry_flag = cpu.index_y >= value;
            updateZN(cpu, res);
        },

        @intFromEnum(inst6502.CPY_ZERO) => {
            const value = mem.memory[fetch_addr(cpu, mem, .ZERO)];
            const res = cpu.index_y -% value;
            cpu.carry_flag = cpu.index_y >= value;
            updateZN(cpu, res);
        },

        @intFromEnum(inst6502.CPY_ABS) => {
            const value = mem.memory[fetch_addr(cpu, mem, .ABS)];
            const res = cpu.index_y -% value;
            cpu.carry_flag = cpu.index_y >= value;
            updateZN(cpu, res);
        },

        // DEC

        @intFromEnum(inst6502.DEC_ZERO) => {
            const address = fetch_addr(cpu, mem, .ZERO);
            mem.memory[address] -%= 1;
            updateZN(cpu, mem.memory[address]);
        },
        @intFromEnum(inst6502.DEC_ZEROX) => {
            const address = fetch_addr(cpu, mem, .ZEROX);
            mem.memory[address] -%= 1;
            updateZN(cpu, mem.memory[address]);
        },
        @intFromEnum(inst6502.DEC_ABS) => {
            const address = fetch_addr(cpu, mem, .ABS);
            mem.memory[address] -%= 1;
            updateZN(cpu, mem.memory[address]);
        },
        @intFromEnum(inst6502.DEC_ABSX) => {
            const address = fetch_addr(cpu, mem, .ABSX);
            mem.memory[address] -%= 1;
            updateZN(cpu, mem.memory[address]);
        },

        // DEX

        @intFromEnum(inst6502.DEX) => {
            cpu.index_x -%= 1;
            updateZN(cpu, cpu.index_x);
        },

        // DEY
        @intFromEnum(inst6502.DEY) => {
            cpu.index_y -%= 1;
            updateZN(cpu, cpu.index_y);
        },

        //EOR
        @intFromEnum(inst6502.EOR_IMMEDIATE) => {
            const value = fetch_value(cpu, mem);
            cpu.accumulator ^= value;
            updateZN(cpu, cpu.accumulator);
        },
        @intFromEnum(inst6502.EOR_ZERO) => {
            const value = mem.memory[fetch_addr(cpu, mem, .ZERO)];
            cpu.accumulator ^= value;
            updateZN(cpu, cpu.accumulator);
        },
        @intFromEnum(inst6502.EOR_ZEROX) => {
            const value = mem.memory[fetch_addr(cpu, mem, .ZEROX)];
            cpu.accumulator ^= value;
            updateZN(cpu, cpu.accumulator);
        },
        @intFromEnum(inst6502.EOR_ABS) => {
            const value = mem.memory[fetch_addr(cpu, mem, .ABS)];
            cpu.accumulator ^= value;
            updateZN(cpu, cpu.accumulator);
        },
        @intFromEnum(inst6502.EOR_ABSX) => {
            const value = mem.memory[fetch_addr(cpu, mem, .ABSX)];
            cpu.accumulator ^= value;
            updateZN(cpu, cpu.accumulator);
        },
        @intFromEnum(inst6502.EOR_ABSY) => {
            const value = mem.memory[fetch_addr(cpu, mem, .ABSY)];
            cpu.accumulator ^= value;
            updateZN(cpu, cpu.accumulator);
        },
        @intFromEnum(inst6502.EOR_INDX) => {
            const value = mem.memory[fetch_addr(cpu, mem, .INDX)];
            cpu.accumulator ^= value;
            updateZN(cpu, cpu.accumulator);
        },
        @intFromEnum(inst6502.EOR_INDY) => {
            const value = mem.memory[fetch_addr(cpu, mem, .INDY)];
            cpu.accumulator ^= value;
            updateZN(cpu, cpu.accumulator);
        },

        // INC
        @intFromEnum(inst6502.INC_ZERO) => {
            const address = fetch_addr(cpu, mem, .ZERO);
            mem.memory[address] +%= 1;
            updateZN(cpu, mem.memory[address]);
        },
        @intFromEnum(inst6502.INC_ZEROX) => {
            const address = fetch_addr(cpu, mem, .ZEROX);
            mem.memory[address] +%= 1;
            updateZN(cpu, mem.memory[address]);
        },
        @intFromEnum(inst6502.INC_ABS) => {
            const address = fetch_addr(cpu, mem, .ABS);
            mem.memory[address] +%= 1;
            updateZN(cpu, mem.memory[address]);
        },
        @intFromEnum(inst6502.INC_ABSX) => {
            const address = fetch_addr(cpu, mem, .ABSX);
            mem.memory[address] +%= 1;
            updateZN(cpu, mem.memory[address]);
        },

        // INX
        @intFromEnum(inst6502.INX) => {
            cpu.index_x +%= 1;
            updateZN(cpu, cpu.index_x);
        },

        // INY
        @intFromEnum(inst6502.INY) => {
            cpu.index_y +%= 1;
            updateZN(cpu, cpu.index_y);
        },

        // JMP
        @intFromEnum(inst6502.JMP_ABS) => {
            const address = fetch_addr(cpu, mem, .ABS);
            cpu.pc = address;
        },

        @intFromEnum(inst6502.JMP_IND) => {
            const address = fetch_addr(cpu, mem, .IND);
            cpu.pc = address;
        },

        @intFromEnum(inst6502.JSR_ABS) => {
            const address = fetch_addr(cpu, mem, .ABS);

            const return_addr = cpu.pc -% 1;

            push(cpu, mem, @truncate(return_addr >> 8));
            push(cpu, mem, @truncate(return_addr));

            cpu.pc = address;
        },

        // LDA

        @intFromEnum(inst6502.LDA_IMMEDIATE) => {
            const b = fetch_value(cpu, mem);
            cpu.accumulator = b;
            updateZN(cpu, b);
        },
        @intFromEnum(inst6502.LDA_ZERO) => {
            const b = mem.memory[fetch_addr(cpu, mem, .ZERO)];
            cpu.accumulator = b;
            updateZN(cpu, b);
        },
        @intFromEnum(inst6502.LDA_ZEROX) => {
            const b = mem.memory[fetch_addr(cpu, mem, .ZEROX)];
            cpu.accumulator = b;
            updateZN(cpu, b);
        },
        @intFromEnum(inst6502.LDA_ABS) => {
            const b = mem.memory[fetch_addr(cpu, mem, .ABS)];

            cpu.accumulator = b;
            updateZN(cpu, b);
        },
        @intFromEnum(inst6502.LDA_ABSX) => {
            const b = mem.memory[fetch_addr(cpu, mem, .ABSX)];

            cpu.accumulator = b;
            updateZN(cpu, b);
        },
        @intFromEnum(inst6502.LDA_ABSY) => {
            const b = mem.memory[fetch_addr(cpu, mem, .ABSY)];

            cpu.accumulator = b;
            updateZN(cpu, b);
        },
        @intFromEnum(inst6502.LDA_INDX) => {
            const b = mem.memory[fetch_addr(cpu, mem, .INDX)];

            cpu.accumulator = b;
            updateZN(cpu, b);
        },
        @intFromEnum(inst6502.LDA_INDY) => {
            const b = mem.memory[fetch_addr(cpu, mem, .INDY)];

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
            const b = mem.memory[fetch_addr(cpu, mem, .ZERO)];
            cpu.index_x = b;
            updateZN(cpu, b);
        },
        @intFromEnum(inst6502.LDX_ZEROY) => {
            const b = mem.memory[fetch_addr(cpu, mem, .ZEROY)];
            cpu.index_x = b;
            updateZN(cpu, b);
        },
        @intFromEnum(inst6502.LDX_ABS) => {
            const b = mem.memory[fetch_addr(cpu, mem, .ABS)];
            cpu.index_x = b;
            updateZN(cpu, b);
        },
        @intFromEnum(inst6502.LDX_ABSY) => {
            const b = mem.memory[fetch_addr(cpu, mem, .ABSY)];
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
            const b = mem.memory[fetch_addr(cpu, mem, .ZERO)];
            cpu.index_y = b;
            updateZN(cpu, b);
        },
        @intFromEnum(inst6502.LDY_ZEROX) => {
            const b = mem.memory[fetch_addr(cpu, mem, .ZEROX)];
            cpu.index_y = b;
            updateZN(cpu, b);
        },
        @intFromEnum(inst6502.LDY_ABS) => {
            const b = mem.memory[fetch_addr(cpu, mem, .ABS)];
            cpu.index_y = b;
            updateZN(cpu, b);
        },
        @intFromEnum(inst6502.LDY_ABSX) => {
            const b = mem.memory[fetch_addr(cpu, mem, .ABSX)];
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
            const address = fetch_addr(cpu, mem, .ZERO);
            var b = mem.memory[address];
            cpu.carry_flag = (b & 0x01) != 0;

            b >>= 1;
            mem.memory[address] = b;
            cpu.zero_flag = b == 0;
            cpu.negative_flag = false;
        },
        @intFromEnum(inst6502.LSR_ZEROX) => {
            const address = fetch_addr(cpu, mem, .ZEROX);
            var b = mem.memory[address];
            cpu.carry_flag = (b & 0x01) != 0;

            b >>= 1;
            mem.memory[address] = b;
            cpu.zero_flag = b == 0;
            cpu.negative_flag = false;
        },
        @intFromEnum(inst6502.LSR_ABS) => {
            const address = fetch_addr(cpu, mem, .ABS);
            var b = mem.memory[address];
            cpu.carry_flag = (b & 0x01) != 0;

            b >>= 1;
            mem.memory[address] = b;
            cpu.zero_flag = b == 0;
            cpu.negative_flag = false;
        },
        @intFromEnum(inst6502.LSR_ABSX) => {
            const address = fetch_addr(cpu, mem, .ABSX);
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
            const b = mem.memory[fetch_addr(cpu, mem, .ZERO)];
            cpu.accumulator |= b;
            updateZN(cpu, cpu.accumulator);
        },
        @intFromEnum(inst6502.ORA_ZEROX) => {
            const b = mem.memory[fetch_addr(cpu, mem, .ZEROX)];
            cpu.accumulator |= b;
            updateZN(cpu, cpu.accumulator);
        },
        @intFromEnum(inst6502.ORA_ABS) => {
            const b = mem.memory[fetch_addr(cpu, mem, .ABS)];
            cpu.accumulator |= b;
            updateZN(cpu, cpu.accumulator);
        },
        @intFromEnum(inst6502.ORA_ABSX) => {
            const b = mem.memory[fetch_addr(cpu, mem, .ABSX)];
            cpu.accumulator |= b;
            updateZN(cpu, cpu.accumulator);
        },
        @intFromEnum(inst6502.ORA_ABSY) => {
            const b = mem.memory[fetch_addr(cpu, mem, .ABSY)];
            cpu.accumulator |= b;
            updateZN(cpu, cpu.accumulator);
        },
        @intFromEnum(inst6502.ORA_INDX) => {
            const b = mem.memory[fetch_addr(cpu, mem, .INDX)];

            cpu.accumulator |= b;
            updateZN(cpu, cpu.accumulator);
        },
        @intFromEnum(inst6502.ORA_INDY) => {
            const b = mem.memory[fetch_addr(cpu, mem, .INDY)];

            cpu.accumulator |= b;
            updateZN(cpu, cpu.accumulator);
        },

        // PHA
        @intFromEnum(inst6502.PHA) => {
            push(cpu, mem, cpu.accumulator);
        },

        // PHP
        @intFromEnum(inst6502.PHP) => {
            push(cpu, mem, get_flags(cpu) | 0x10);
        },

        // PLA
        @intFromEnum(inst6502.PLA) => {
            cpu.accumulator = pop(cpu, mem);
            updateZN(cpu, cpu.accumulator);
        },

        // PLP
        @intFromEnum(inst6502.PLP) => {
            const byte = pop(cpu, mem);
            set_flags(cpu, byte);
        },

        //ROL
        @intFromEnum(inst6502.ROL_A) => {
            // shift left
            var byte = cpu.accumulator << 1;
            // sets bit 0 to carry flag
            byte |= @as(u8, @intFromBool(cpu.carry_flag));
            // sets carry flag to bit 7
            cpu.carry_flag = (cpu.accumulator >> 7 & 1) == 1;
            cpu.accumulator = byte;
            updateZN(cpu, cpu.accumulator);
        },
        @intFromEnum(inst6502.ROL_ZERO) => {
            const address = fetch_addr(cpu, mem, .ZERO);
            const old_byte = mem.memory[address];
            var byte = old_byte << 1;
            byte |= @as(u8, @intFromBool(cpu.carry_flag));
            cpu.carry_flag = (mem.memory[address] >> 7 & 1) == 1;
            mem.memory[address] = byte;
            updateZN(cpu, byte);
        },
        @intFromEnum(inst6502.ROL_ZEROX) => {
            const address = fetch_addr(cpu, mem, .ZEROX);
            const old_byte = mem.memory[address];
            var byte = old_byte << 1;
            byte |= @as(u8, @intFromBool(cpu.carry_flag));
            cpu.carry_flag = (mem.memory[address] >> 7 & 1) == 1;
            mem.memory[address] = byte;
            updateZN(cpu, byte);
        },
        @intFromEnum(inst6502.ROL_ABS) => {
            const address = fetch_addr(cpu, mem, .ABS);
            const old_byte = mem.memory[address];
            var byte = old_byte << 1;
            byte |= @as(u8, @intFromBool(cpu.carry_flag));
            cpu.carry_flag = (mem.memory[address] >> 7 & 1) == 1;
            mem.memory[address] = byte;
            updateZN(cpu, byte);
        },
        @intFromEnum(inst6502.ROL_ABSX) => {
            const address = fetch_addr(cpu, mem, .ABSX);
            const old_byte = mem.memory[address];
            var byte = old_byte << 1;
            byte |= @as(u8, @intFromBool(cpu.carry_flag));
            cpu.carry_flag = (mem.memory[address] >> 7 & 1) == 1;
            mem.memory[address] = byte;
            updateZN(cpu, byte);
        },

        // Rotate Right
        @intFromEnum(inst6502.ROR_A) => {
            // shift right
            var byte = cpu.accumulator >> 1;
            // sets bit 0 to carry flag
            byte |= @as(u8, @intFromBool(cpu.carry_flag)) << 7;
            // sets carry flag to bit 7
            cpu.carry_flag = (cpu.accumulator & 1) == 1;
            cpu.accumulator = byte;
            updateZN(cpu, cpu.accumulator);
        },
        @intFromEnum(inst6502.ROR_ZERO) => {
            const address = fetch_addr(cpu, mem, .ZERO);
            const old_byte = mem.memory[address];
            var byte = old_byte >> 1;
            byte |= @as(u8, @intFromBool(cpu.carry_flag)) << 7;
            cpu.carry_flag = (old_byte & 1) == 1;
            mem.memory[address] = byte;
            updateZN(cpu, byte);
        },
        @intFromEnum(inst6502.ROR_ZEROX) => {
            const address = fetch_addr(cpu, mem, .ZEROX);
            const old_byte = mem.memory[address];
            var byte = old_byte >> 1;
            byte |= @as(u8, @intFromBool(cpu.carry_flag)) << 7;
            cpu.carry_flag = (old_byte & 1) == 1;
            mem.memory[address] = byte;
            updateZN(cpu, byte);
        },
        @intFromEnum(inst6502.ROR_ABS) => {
            const address = fetch_addr(cpu, mem, .ABS);
            const old_byte = mem.memory[address];
            var byte = old_byte >> 1;
            byte |= @as(u8, @intFromBool(cpu.carry_flag)) << 7;
            cpu.carry_flag = (old_byte & 1) == 1;
            mem.memory[address] = byte;
            updateZN(cpu, byte);
        },
        @intFromEnum(inst6502.ROR_ABSX) => {
            const address = fetch_addr(cpu, mem, .ABSX);
            const old_byte = mem.memory[address];
            var byte = old_byte >> 1;
            byte |= @as(u8, @intFromBool(cpu.carry_flag)) << 7;
            cpu.carry_flag = (old_byte & 1) == 1;
            mem.memory[address] = byte;
            updateZN(cpu, byte);
        },

        // RTI
        @intFromEnum(inst6502.RTI) => {
            set_flags(cpu, pop(cpu, mem));
            const pc_low = pop(cpu, mem);
            const pc_high = pop(cpu, mem);

            cpu.pc = @as(u16, pc_low) | (@as(u16, pc_high) << 8);
        },

        // RTS
        @intFromEnum(inst6502.RTS) => {
            const pc_low = pop(cpu, mem);
            const pc_high = pop(cpu, mem);

            cpu.pc = @as(u16, pc_low) | (@as(u16, pc_high) << 8);
            cpu.pc +%= 1;
        },

        //SBC
        @intFromEnum(inst6502.SBC_IMMEDIATE) => {
            const value = fetch_value(cpu, mem);
            sbc(cpu, value);
        },
        @intFromEnum(inst6502.SBC_ZERO) => {
            const value = mem.memory[fetch_addr(cpu, mem, .ZERO)];
            sbc(cpu, value);
        },
        @intFromEnum(inst6502.SBC_ZEROX) => {
            const value = mem.memory[fetch_addr(cpu, mem, .ZEROX)];
            sbc(cpu, value);
        },
        @intFromEnum(inst6502.SBC_ABS) => {
            const value = mem.memory[fetch_addr(cpu, mem, .ABS)];
            sbc(cpu, value);
        },
        @intFromEnum(inst6502.SBC_ABSX) => {
            const value = mem.memory[fetch_addr(cpu, mem, .ABSX)];
            sbc(cpu, value);
        },
        @intFromEnum(inst6502.SBC_ABSY) => {
            const value = mem.memory[fetch_addr(cpu, mem, .ABSY)];
            sbc(cpu, value);
        },
        @intFromEnum(inst6502.SBC_INDX) => {
            const value = mem.memory[fetch_addr(cpu, mem, .INDX)];
            sbc(cpu, value);
        },
        @intFromEnum(inst6502.SBC_INDY) => {
            const value = mem.memory[fetch_addr(cpu, mem, .INDY)];
            sbc(cpu, value);
        },

        // SEC
        @intFromEnum(inst6502.SEC) => {
            cpu.carry_flag = true;
        },
        @intFromEnum(inst6502.SED) => {
            cpu.decimal_flag = true;
        },
        @intFromEnum(inst6502.SEI) => {
            cpu.interrupt_d_flag = true;
        },

        // STA
        @intFromEnum(inst6502.STA_ZERO) => {
            const address = fetch_addr(cpu, mem, .ZERO);
            mem.memory[address] = cpu.accumulator;
        },
        @intFromEnum(inst6502.STA_ZEROX) => {
            const address = fetch_addr(cpu, mem, .ZEROX);
            mem.memory[address] = cpu.accumulator;
        },
        @intFromEnum(inst6502.STA_ABS) => {
            const address = fetch_addr(cpu, mem, .ABS);
            mem.memory[address] = cpu.accumulator;
        },
        @intFromEnum(inst6502.STA_ABSX) => {
            const address = fetch_addr(cpu, mem, .ABSX);
            mem.memory[address] = cpu.accumulator;
        },
        @intFromEnum(inst6502.STA_ABSY) => {
            const address = fetch_addr(cpu, mem, .ABSY);
            mem.memory[address] = cpu.accumulator;
        },
        @intFromEnum(inst6502.STA_INDX) => {
            const address = fetch_addr(cpu, mem, .INDX);
            mem.memory[address] = cpu.accumulator;
        },
        @intFromEnum(inst6502.STA_INDY) => {
            const address = fetch_addr(cpu, mem, .INDY);
            mem.memory[address] = cpu.accumulator;
        },

        // STX

        @intFromEnum(inst6502.STX_ZERO) => {
            const address = fetch_addr(cpu, mem, .ZERO);
            mem.memory[address] = cpu.index_x;
        },
        @intFromEnum(inst6502.STX_ZEROY) => {
            const address = fetch_addr(cpu, mem, .ZEROY);
            mem.memory[address] = cpu.index_x;
        },
        @intFromEnum(inst6502.STX_ABS) => {
            const address = fetch_addr(cpu, mem, .ABS);
            mem.memory[address] = cpu.index_x;
        },

        // STY

        @intFromEnum(inst6502.STY_ZERO) => {
            const address = fetch_addr(cpu, mem, .ZERO);
            mem.memory[address] = cpu.index_y;
        },
        @intFromEnum(inst6502.STY_ZEROX) => {
            const address = fetch_addr(cpu, mem, .ZEROX);
            mem.memory[address] = cpu.index_y;
        },
        @intFromEnum(inst6502.STY_ABS) => {
            const address = fetch_addr(cpu, mem, .ABS);
            mem.memory[address] = cpu.index_y;
        },

        // TAX

        @intFromEnum(inst6502.TAX) => {
            cpu.index_x = cpu.accumulator;
            updateZN(cpu, cpu.index_x);
        },

        // TAY

        @intFromEnum(inst6502.TAY) => {
            cpu.index_y = cpu.accumulator;
            updateZN(cpu, cpu.index_y);
        },

        // TSX

        @intFromEnum(inst6502.TSX) => {
            cpu.index_x = cpu.sp;
            updateZN(cpu, cpu.index_x);
        },

        // TXA

        @intFromEnum(inst6502.TXA) => {
            cpu.accumulator = cpu.index_x;
            updateZN(cpu, cpu.accumulator);
        },

        // TXS

        @intFromEnum(inst6502.TXS) => {
            cpu.sp = cpu.index_x;
        },

        // TYA

        @intFromEnum(inst6502.TYA) => {
            cpu.accumulator = cpu.index_y;
            updateZN(cpu, cpu.accumulator);
        },

        else => {
            std.debug.print("Instruction not recognised 0x{x}\n", .{instruction});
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
            @panic("WTF");
        },
    }
}
