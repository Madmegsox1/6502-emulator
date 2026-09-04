const std = @import("std");
const Io = std.Io;

const cpu6502 = @import("cpu.zig").cpu6502;
const reboot = @import("cpu.zig").reboot;
const mem6502 = @import("memory.zig").mem6502;

pub fn main(init: std.process.Init) !void {
    _ = init;

    var cpu: cpu6502 = .{};
    var mem: mem6502 = .{};

    reboot(&cpu, &mem);
}

// Pull every module into the test build so `zig build test` picks up their tests.
test {
    _ = @import("cpu.zig");
    _ = @import("memory.zig");
    _ = @import("opcodes.zig");
    _ = @import("addressing.zig");
    _ = @import("ops.zig");
    _ = @import("exec.zig");
    _ = @import("io.zig");
    _ = @import("tests.zig");
}
