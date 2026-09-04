const std = @import("std");

// Although this function looks imperative, it does not perform the build
// directly and instead it mutates the build graph (`b`) that will be then
// executed by an external runner. The functions in `std.Build` implement a DSL
// for defining build steps and express dependencies between them, allowing the
// build runner to parallelize the build automatically (and the cache system to
// know when a step doesn't need to be re-run).
pub fn build(b: *std.Build) void {
    // Standard target options allow the person running `zig build` to choose
    // what target to build for. Here we do not override the defaults, which
    // means any target is allowed, and the default is native. Other options
    // for restricting supported target set are available.
    const target = b.standardTargetOptions(.{});
    // Standard optimization options allow the person running `zig build` to select
    // between Debug, ReleaseSafe, ReleaseFast, and ReleaseSmall. Here we do not
    // set a preferred release mode, allowing the user to decide how to optimize.
    const optimize = b.standardOptimizeOption(.{});
    // It's also possible to define more custom flags to toggle optional features
    // of this build script using `b.option()`. All defined flags (including
    // target and optimize options) will be listed when running `zig build --help`
    // in this directory.

    // This creates a module, which represents a collection of source files alongside
    // some compilation options, such as optimization mode and linked system libraries.
    // Zig modules are the preferred way of making Zig code available to consumers.
    // addModule defines a module that we intend to make available for importing
    // to our consumers. We must give it a name because a Zig package can expose
    // multiple modules and consumers will need to be able to specify which
    // module they want to access.

    // Here we define an executable. An executable needs to have a root module
    // which needs to expose a `main` function. While we could add a main function
    // to the module defined above, it's sometimes preferable to split business
    // logic and the CLI into two separate modules.
    //
    // If your goal is to create a Zig library for others to use, consider if
    // it might benefit from also exposing a CLI tool. A parser library for a
    // data serialization format could also bundle a CLI syntax checker, for example.
    //
    // If instead your goal is to create an executable, consider if users might
    // be interested in also being able to embed the core functionality of your
    // program in their own executable in order to avoid the overhead involved in
    // subprocessing your CLI tool.
    //
    // If neither case applies to you, feel free to delete the declaration you
    // don't need and to put everything under a single module.
    const exe = b.addExecutable(.{
        .name = "_6502",
        .root_module = b.createModule(.{
            // b.createModule defines a new module just like b.addModule but,
            // unlike b.addModule, it does not expose the module to consumers of
            // this package, which is why in this case we don't have to give it a name.
            .root_source_file = b.path("src/main.zig"),
            // Target and optimization levels must be explicitly wired in when
            // defining an executable or library (in the root module), and you
            // can also hardcode a specific target for an executable or library
            // definition if desireable (e.g. firmware for embedded devices).
            .target = target,
            .optimize = optimize,
            // List of modules available for import in source files part of the
            // root module.
            .imports = &.{},
        }),
    });

    // This declares intent for the executable to be installed into the
    // install prefix when running `zig build` (i.e. when executing the default
    // step). By default the install prefix is `zig-out/` but can be overridden
    // by passing `--prefix` or `-p`.
    b.installArtifact(exe);

    // This creates a top level step. Top level steps have a name and can be
    // invoked by name when running `zig build` (e.g. `zig build run`).
    // This will evaluate the `run` step rather than the default step.
    // For a top level step to actually do something, it must depend on other
    // steps (e.g. a Run step, as we will see in a moment).
    const run_step = b.step("run", "Run the app");

    const run_cmd = b.addRunArtifact(exe);
    run_step.dependOn(&run_cmd.step);

    run_cmd.step.dependOn(b.getInstallStep());

    if (b.args) |args| {
        run_cmd.addArgs(args);
    }

    const exe_tests = b.addTest(.{
        .root_module = exe.root_module,
    });

    const run_exe_tests = b.addRunArtifact(exe_tests);

    const test_step = b.step("test", "Run tests");
    test_step.dependOn(&run_exe_tests.step);

    // Rebuilds the cc65 test firmware in firmware/ and copies the result over
    // src/test-bin/io_firmware.bin. Deliberately not part of the default or
    // test steps: those embed the checked-in ROM, so cc65 is only needed when
    // the firmware sources change.
    const firmware_step = b.step("firmware", "Rebuild src/test-bin/io_firmware.bin with cc65 (needs cc65 on PATH)");

    const crt0 = b.addSystemCommand(&.{ "ca65", "-t", "none", "-o" });
    const crt0_obj = crt0.addOutputFileArg("crt0.o");
    crt0.addFileArg(b.path("firmware/crt0.s"));

    const ld = b.addSystemCommand(&.{ "ld65", "-C" });
    ld.addFileArg(b.path("firmware/machine.cfg"));
    ld.addArg("-o");
    const rom = ld.addOutputFileArg("io_firmware.bin");
    ld.addFileArg(cc65Object(b, "io"));
    ld.addFileArg(cc65Object(b, "main"));
    ld.addFileArg(crt0_obj);
    ld.addArg("none.lib");

    const update_rom = b.addUpdateSourceFiles();
    update_rom.addCopyFileToSource(rom, "src/test-bin/io_firmware.bin");
    firmware_step.dependOn(&update_rom.step);
}

/// Compiles firmware/<name>.c with cc65 and assembles it, returning the object file.
fn cc65Object(b: *std.Build, name: []const u8) std.Build.LazyPath {
    const cc = b.addSystemCommand(&.{ "cc65", "-t", "none", "-O", "-o" });
    const asm_file = cc.addOutputFileArg(b.fmt("{s}.s", .{name}));
    cc.addFileArg(b.path(b.fmt("firmware/{s}.c", .{name})));
    // Quoted includes resolve against the working directory.
    cc.setCwd(b.path("firmware"));
    cc.addFileInput(b.path("firmware/io.h"));

    const as = b.addSystemCommand(&.{ "ca65", "-t", "none", "-o" });
    const obj = as.addOutputFileArg(b.fmt("{s}.o", .{name}));
    as.addFileArg(asm_file);
    return obj;
}
