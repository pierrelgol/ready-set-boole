const std = @import("std");
const boole = @import("boole");

const examples = [_]boole.Cli.Arguments{
    &.{"AB&!"},
    &.{"AB|!"},
    &.{"AB>"},
    &.{"AB="},
    &.{"AB|C&!"},
};

pub fn main(init: std.process.Init) !void {
    try boole.Cli.run(init, "FORMULA", &examples, demonstrate);
}

fn demonstrate(arena: std.mem.Allocator, writer: *std.Io.Writer, arguments: boole.Cli.Arguments) !void {
    try boole.Cli.expectCount(arguments, 1);

    try writer.print("{s}\n", .{try boole.negationNormalForm(arena, arguments[0])});
}
