const std = @import("std");
const Allocator = std.mem.Allocator;
const Writer = std.Io.Writer;
const Parser = @import("../common/Parser.zig");
const ast = @import("../common/AstNode.zig");

pub fn printTruthTable(gpa: Allocator, writer: *Writer, formula: []const u8) (Parser.Error || Writer.Error)!void {
    var arena_instance: std.heap.ArenaAllocator = .init(gpa);
    defer arena_instance.deinit();

    const root = try Parser.parse(arena_instance.allocator(), formula);
    const variables = root.collectVariables();

    for ('A'..'Z' + 1) |letter| {
        if (variables & ast.variableFromLetter(@intCast(letter)) != 0) {
            try writer.print("| {c} ", .{@as(u8, @intCast(letter))});
        }
    }
    try writer.writeAll("| = |\n");

    try writer.splatBytesAll("|---", @popCount(variables) + 1);
    try writer.writeAll("|\n");

    var assignment: ast.VariableSet = 0;
    while (true) {
        for ('A'..'Z' + 1) |letter| {
            const variable = ast.variableFromLetter(@intCast(letter));
            if (variables & variable != 0) {
                try writer.print("| {d} ", .{@intFromBool(assignment & variable != 0)});
            }
        }
        try writer.print("| {d} |\n", .{@intFromBool(root.evaluate(assignment))});

        assignment = ast.nextAssignment(assignment, variables);
        if (assignment == 0) {
            break;
        }
    }
}

test printTruthTable {
    var buffer: [512]u8 = undefined;
    var writer: Writer = .fixed(&buffer);
    try printTruthTable(std.testing.allocator, &writer, "AB&C|");

    try std.testing.expectEqualStrings(
        \\| A | B | C | = |
        \\|---|---|---|---|
        \\| 0 | 0 | 0 | 0 |
        \\| 0 | 0 | 1 | 1 |
        \\| 0 | 1 | 0 | 0 |
        \\| 0 | 1 | 1 | 1 |
        \\| 1 | 0 | 0 | 0 |
        \\| 1 | 0 | 1 | 1 |
        \\| 1 | 1 | 0 | 1 |
        \\| 1 | 1 | 1 | 1 |
        \\
    , writer.buffered());
}
