//! Opcode table for the 6502 instruction set.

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
