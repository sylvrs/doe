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

    // STEP: `zig build run`
    // Create a step in our graph to run the EXE
    const run_exe = b.addRunArtifact(exe);
    var run_step = b.step("run", "Runs the doe program");
    run_step.dependOn(&run_exe.step);

    // STEP: `zig build`
    // Create a step in our graph to build the EXE to a file
    var build_exe = b.addInstallArtifact(exe, .{});
    b.default_step.dependOn(&build_exe.step);
}
