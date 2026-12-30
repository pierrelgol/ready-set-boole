const std = @import("std");
const boole = @import("boole");

const examples = [_]boole.Cli.Arguments{
    &.{"0"},
    &.{"1"},
    &.{"2"},
    &.{"3"},
    &.{"4"},
    &.{"5"},
    &.{"6"},
    &.{"7"},
    &.{"8"},
};

pub fn main(init: std.process.Init) !void {
    try boole.Cli.run(init, "N", &examples, demonstrate);
}

fn demonstrate(_: std.mem.Allocator, writer: *std.Io.Writer, arguments: boole.Cli.Arguments) !void {
    try boole.Cli.expectCount(arguments, 1);

    const n = try std.fmt.parseInt(u32, arguments[0], 10);

    try writer.print("{d}\n", .{boole.grayCode(n)});
}
