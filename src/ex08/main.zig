const std = @import("std");
const boole = @import("boole");

const examples = [_]boole.Cli.Arguments{
    &.{},
    &.{ "1", "2", "3" },
};

pub fn main(init: std.process.Init) !void {
    try boole.Cli.run(init, "[INTEGER]...", &examples, demonstrate);
}

fn demonstrate(arena: std.mem.Allocator, writer: *std.Io.Writer, arguments: boole.Cli.Arguments) !void {
    const set = try arena.alloc(i32, arguments.len);
    for (set, arguments) |*element, argument| {
        element.* = try std.fmt.parseInt(i32, argument, 10);
    }

    try writer.print("P({any})\n", .{set});
    for (try boole.powerset(arena, set)) |subset| {
        try writer.print("  {any}\n", .{subset});
    }
}
