const std = @import("std");
const boole = @import("boole");

const examples = [_]boole.Cli.Arguments{
    &.{"0"},
    &.{"1"},
};

pub fn main(init: std.process.Init) !void {
    try boole.Cli.run(init, "N", &examples, demonstrate);
}

fn demonstrate(_: std.mem.Allocator, writer: *std.Io.Writer, arguments: boole.Cli.Arguments) !void {
    try boole.Cli.expectCount(arguments, 1);

    const n = try std.fmt.parseFloat(f64, arguments[0]);
    const point = try boole.reverseMap(n);

    try writer.print("({d}, {d})\n", .{ point.x, point.y });
}
