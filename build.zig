const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    // Create a module based on our main.zig
    const module = b.createModule(.{
        .target = target,
        .optimize = optimize,
        .root_source_file = b.path("src/main.zig"),
    });

    // Create the exe from the module
    const exe = b.addExecutable(.{ .name = "doe", .root_module = module });

    // ZLS runs this on save without linking or installing the executable.
    const check = b.addExecutable(.{ .name = "doe", .root_module = module });
    b.step("check", "Check for compile errors").dependOn(&check.step);

    // STEP: `zig build run`
    // Create a step in our graph to run the EXE
    const run_exe = b.addRunArtifact(exe);
    var run_step = b.step("run", "Runs the doe program");
    run_step.dependOn(&run_exe.step);

    // STEP: `zig build`
    // Create a step in our graph to build the EXE to a file
    var build_exe = b.addInstallArtifact(exe, .{});
    b.default_step.dependOn(&build_exe.step);

    // STEP: `zig build test`
    // Create a step in our graph to run the EXE
    const test_exe = b.addTest(.{
        .root_module = module,

        .test_runner = .{ .path = b.path("tests/runner.zig"), .mode = .simple },
    });
    const run_tests = b.addRunArtifact(test_exe);
    const test_step = b.step("test", "Tests the doe program");
    test_step.dependOn(&run_tests.step);
}
