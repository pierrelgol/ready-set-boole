const std = @import("std");
const Allocator = std.mem.Allocator;
const Parser = @import("../common/Parser.zig");
const ast = @import("../common/AstNode.zig");

pub fn sat(gpa: Allocator, formula: []const u8) Parser.Error!bool {
    var arena_instance: std.heap.ArenaAllocator = .init(gpa);
    defer arena_instance.deinit();

    const root = try Parser.parse(arena_instance.allocator(), formula);
    const variables = root.collectVariables();

    var assignment: ast.VariableSet = 0;
    while (!root.evaluate(assignment)) {
        assignment = ast.nextAssignment(assignment, variables);
        if (assignment == 0) {
            return false;
        }
    }

    return true;
}

test sat {
    const cases = [_]struct { []const u8, bool }{
        .{ "AB|", true },  .{ "AB&", true },       .{ "AA!&", false },
        .{ "AA^", false }, .{ "AB&AB|!&", false }, .{ "AZ&", true },
    };

    for (cases) |case| {
        try std.testing.expectEqual(case[1], try sat(std.testing.allocator, case[0]));
    }
}
