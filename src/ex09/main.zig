const std = @import("std");
const boole = @import("boole");

const examples = [_]boole.Cli.Arguments{
    &.{ "AB&", "0,1,2", "0,3,4" },
    &.{ "AB|", "0,1,2", "3,4,5" },
    &.{ "A!", "0,1,2" },
};

pub fn main(init: std.process.Init) !void {
    try boole.Cli.run(init, "FORMULA [SET]... (for example 'AB&' 0,1,2 0,3,4)", &examples, demonstrate);
}

fn demonstrate(arena: std.mem.Allocator, writer: *std.Io.Writer, arguments: boole.Cli.Arguments) !void {
    const sets = try arena.alloc([]const i32, arguments.len - 1);
    for (sets, arguments[1..]) |*set, argument| {
        set.* = try parseSet(arena, argument);
    }

    try writer.print("{any}\n", .{try boole.evalSet(arena, arguments[0], sets)});
}

fn parseSet(arena: std.mem.Allocator, argument: []const u8) ![]const i32 {
    var set: std.ArrayList(i32) = .empty;
    var elements = std.mem.tokenizeScalar(u8, argument, ',');

    while (elements.next()) |element| {
        try set.append(arena, try std.fmt.parseInt(i32, element, 10));
    }

    return set.items;
}
