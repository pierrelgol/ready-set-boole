const std = @import("std");
const boole = @import("boole");

const examples = [_]boole.Cli.Arguments{
    &.{ "0", "0" },
    &.{ "1", "0" },
    &.{ "0", "1" },
    &.{ "1337", "42" },
    &.{ "65535", "65535" },
};

pub fn main(init: std.process.Init) !void {
    try boole.Cli.run(init, "X Y", &examples, demonstrate);
}

fn demonstrate(_: std.mem.Allocator, writer: *std.Io.Writer, arguments: boole.Cli.Arguments) !void {
    try boole.Cli.expectCount(arguments, 2);

    const x = try std.fmt.parseInt(u16, arguments[0], 10);
    const y = try std.fmt.parseInt(u16, arguments[1], 10);

    try writer.print("{d}\n", .{boole.map(x, y)});
}
