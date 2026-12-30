const std = @import("std");

const exercise_count = 12;

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const boole = b.addModule("boole", .{
        .root_source_file = b.path("src/root.zig"),
        .target = target,
        .optimize = optimize,
    });

    const test_step = b.step("test", "Run the unit tests");
    test_step.dependOn(&b.addRunArtifact(b.addTest(.{ .root_module = boole })).step);

    // Unit tests never reference the programs: this makes the test step compile them too.
    test_step.dependOn(b.getInstallStep());

    addProgram(b, boole, "ready-set-boole", "src/main.zig", "run", "Run the interactive prompt");

    for (0..exercise_count) |number| {
        const name = b.fmt("ex{d:0>2}", .{number});
        addProgram(b, boole, name, b.fmt("src/{s}/main.zig", .{name}), name, b.fmt("Run exercise {d:0>2}", .{number}));
    }
}

fn addProgram(
    b: *std.Build,
    boole: *std.Build.Module,
    name: []const u8,
    source: []const u8,
    step_name: []const u8,
    description: []const u8,
) void {
    const program = b.addExecutable(.{
        .name = name,
        .root_module = b.createModule(.{
            .root_source_file = b.path(source),
            .target = boole.resolved_target,
            .optimize = boole.optimize,
            .imports = &.{.{ .name = "boole", .module = boole }},
        }),
    });
    b.installArtifact(program);

    const run = b.addRunArtifact(program);
    run.addPassthruArgs();
    b.step(step_name, description).dependOn(&run.step);
}
