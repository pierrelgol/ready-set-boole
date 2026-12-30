const std = @import("std");
const boole = @import("boole");

const examples = [_]boole.Cli.Arguments{
    &.{ "0", "0" },
    &.{ "1", "1" },
    &.{ "42", "1337" },
    &.{ "4294967295", "1" },
};

pub fn main(init: std.process.Init) !void {
    try boole.Cli.run(init, "A B", &examples, demonstrate);
}

fn demonstrate(_: std.mem.Allocator, writer: *std.Io.Writer, arguments: boole.Cli.Arguments) !void {
    try boole.Cli.expectCount(arguments, 2);

    const a = try std.fmt.parseInt(u32, arguments[0], 10);
    const b = try std.fmt.parseInt(u32, arguments[1], 10);

    try writer.print("{d} + {d} = {d}\n", .{ a, b, boole.adder(a, b) });
}
