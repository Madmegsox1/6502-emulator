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

pub const mode6502 = enum { ZERO, ZEROX, ZEROY, ABS, ABSX, ABSY, IND, INDX, INDY };

pub const inst6502 = enum(u8) {
    // ADC - Add With Carry
    ADC_IMMEDIATE = 0x69,
    ADC_ZERO = 0x65,
    ADC_ZEROX = 0x75,
    ADC_ABS = 0x6D,
    ADC_ABSX = 0x7D,
    ADC_ABSY = 0x79,
    ADC_INDX = 0x61,
    ADC_INDY = 0x71,

    // AND
    AND_IMMEDIATE = 0x29,
    AND_ZERO = 0x25,
    AND_ZEROX = 0x35,
    AND_ABS = 0x2D,
    AND_ABSX = 0x3D,
    AND_ABSY = 0x39,
    AND_INDX = 0x21,
    AND_INDY = 0x31,

    // ASL - Arithmic Shift Left
    ASL_A = 0x0A,
    ASL_ZERO = 0x06,
    ASL_ZEROX = 0x16,
    ASL_ABS = 0x0E,
    ASL_ABSX = 0x1E,

    // BCC - Branch if carry clear
    BCC = 0x90,

    // BCS - Branch if carry set
    BCS = 0xB0,

    // BEQ - Branch if 0 flag is set
    BEQ = 0xF0,

    // BEN - Bracnh if 0 is not set
    BNE = 0xD0,

    // BIT - Bit Test
    BIT_ZERO = 0x24,
    BIT_ABS = 0x2C,

    // BMI - Branch if negative flag is set
    BMI = 0x30,

    //BPL - Branch if positive (negative flag not set)
    BPL = 0x10,

    //BRK - Force Interrupt
    BRK = 0x00,

    // BVC - Branch if Overflow clear
    BVC = 0x50,

    // BVS - Branch if Overflow set
    BVS = 0x70,

    // CLC - Clear carry flag
    CLC = 0x18,

    // CLD - Clear Decimal flag
    CLD = 0xD8,

    // CLI - Clear Interrupt disable
    CLI = 0x58,

    // CLV - Clear overflow flag
    CLV = 0xB8,

    // CMP - Compare Accumulator
    CMP_IMMEDIATE = 0xC9,
    CMP_ZERO = 0xC5,
    CMP_ZEROX = 0xD5,
    CMP_ABS = 0xCD,
    CMP_ABSX = 0xDD,
    CMP_ABSY = 0xD9,
    CMP_INDX = 0xC1,
    CMP_INDY = 0xD1,

    // CPX - Compair X Register
    CPX_IMMEDIATE = 0xE0,
    CPX_ZERO = 0xE4,
    CPX_ABS = 0xEC,

    //CPY - Compair Y Register
    CPY_IMMEDIATE = 0xC0,
    CPY_ZERO = 0xC4,
    CPY_ABS = 0xCC,

    //DEC - Decrement Memory
    DEC_ZERO = 0xC6,
    DEC_ZEROX = 0xD6,
    DEC_ABS = 0xCE,
    DEC_ABSX = 0xDE,

    // DEX - Decrement X Register
    DEX = 0xCA,

    // DEY - Decrement Y Register
    DEY = 0x88,

    // EOR - Exclusive OR
    EOR_IMMEDIATE = 0x49,
    EOR_ZERO = 0x45,
    EOR_ZEROX = 0x55,
    EOR_ABS = 0x4D,
    EOR_ABSX = 0x5D,
    EOR_ABSY = 0x59,
    EOR_INDX = 0x41,
    EOR_INDY = 0x51,

    // INC - Increment Memory
    INC_ZERO = 0xE6,
    INC_ZEROX = 0xF6,
    INC_ABS = 0xEE,
    INC_ABSX = 0xFE,

    // INX - Increment X
    INX = 0xE8,

    // INY - Increment Y
    INY = 0xC8,

    // JMP - Jump
    JMP_ABS = 0x4C,
    JMP_IND = 0x6C,

    // JSR - Jump To Subroutine
    JSR_ABS = 0x20,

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
    //PLP - Pull Processor Status
    PLP = 0x28,

    // ROL - Rotate Left
    ROL_A = 0x2A,
    ROL_ZERO = 0x26,
    ROL_ZEROX = 0x36,
    ROL_ABS = 0x2E,
    ROL_ABSX = 0x3E,

    // ROR - Rotate Right
    ROR_A = 0x6A,
    ROR_ZERO = 0x66,
    ROR_ZEROX = 0x76,
    ROR_ABS = 0x6E,
    ROR_ABSX = 0x7E,

    // RTI - Return from interrupt
    RTI = 0x40,

    //RTS - Return from subroutine
    RTS = 0x60,

    //SBC - Subtract with carry
    SBC_IMMEDIATE = 0xE9,
    SBC_ZERO = 0xE5,
    SBC_ZEROX = 0xF5,
    SBC_ABS = 0xED,
    SBC_ABSX = 0xFD,
    SBC_ABSY = 0xF9,
    SBC_INDX = 0xE1,
    SBC_INDY = 0xF1,

    // SEC - Set Carry Flag
    SEC = 0x38,

    //SED - Set Decimal Flag
    SED = 0xF8,

    //SEI - Set Interupt Disable Flag
    SEI = 0x78,

    //STA - Store Accumulator
    STA_ZERO = 0x85,
    STA_ZEROX = 0x95,
    STA_ABS = 0x8D,
    STA_ABSX = 0x9D,
    STA_ABSY = 0x99,
    STA_INDX = 0x81,
    STA_INDY = 0x91,

    //STX - Store Index X register
    STX_ZERO = 0x86,
    STX_ZEROY = 0x96,
    STX_ABS = 0x8E,

    //STY - Store Index Y register
    STY_ZERO = 0x84,
    STY_ZEROX = 0x94,
    STY_ABS = 0x8C,

    // TAX - Transfer Accumlator to X
    TAX = 0xAA,

    // TAY - Transfer Accumlator to Y
    TAY = 0xA8,

    // TSX - Transfer SP to X
    TSX = 0xBA,

    // TXA - Transfer X to Accumlator
    TXA = 0x8A,

    // TXS - Transfer X to SP
    TXS = 0x9A,

    // TYA - Transfer Y to Accumlator
    TYA = 0x98,
};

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

pub fn updateZN(cpu: *cpu6502, b: u8) void {
    cpu.zero_flag = b == 0;
    cpu.negative_flag = (b & (1 << 7) != 0);
}

pub fn reboot(cpu: *cpu6502, mem: *mem6502) void {
    cpu.pc = @as(u16, mem.memory[reset_vector.low]) | (@as(u16, mem.memory[reset_vector.high]) << 8);
    cpu.sp = 0xfd;
    cpu.interrupt_d_flag = true;
}

test "Binary file - Functional Tests" {
    const bin = @embedFile("./test-bin/functional_test.bin");

    var cpu = cpu6502{};
    cpu.pc = 0x0400;
    var mem = mem6502{};

    @memcpy(mem.memory[0..], bin[0..]);

    var count: usize = 0;

    while (count < 100_000_000_0) : (count += 1) {
        const old_pc = cpu.pc;

        if (mem.memory[cpu.pc] == 0x00) {
            std.debug.print(
                "ABOUT TO BRK: PC:{X:0>4} A:{X:0>2} X:{X:0>2} Y:{X:0>2} SP:{X:0>2}\n",
                .{
                    cpu.pc,
                    cpu.accumulator,
                    cpu.index_x,
                    cpu.index_y,
                    cpu.sp,
                },
            );
        }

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
