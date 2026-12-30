const std = @import("std");
const Allocator = std.mem.Allocator;
const Parser = @import("../common/Parser.zig");

pub fn evalFormula(gpa: Allocator, formula: []const u8) (Parser.Error || error{UnexpectedVariable})!bool {
    var arena_instance: std.heap.ArenaAllocator = .init(gpa);
    defer arena_instance.deinit();

    const root = try Parser.parse(arena_instance.allocator(), formula);

    if (root.collectVariables() != 0) {
        return error.UnexpectedVariable;
    }

    return root.evaluate(0);
}

test evalFormula {
    const cases = [_]struct { []const u8, bool }{
        .{ "10&", false },    .{ "10|", true },   .{ "11>", true },   .{ "10=", false },
        .{ "1011||=", true }, .{ "10|1&", true }, .{ "101|&", true }, .{ "0!", true },
        .{ "00&", false },    .{ "01&", false },  .{ "11&", true },   .{ "00|", false },
        .{ "00^", false },    .{ "01^", true },   .{ "10^", true },   .{ "11^", false },
        .{ "00>", true },     .{ "01>", true },   .{ "10>", false },  .{ "00=", true },
    };

    for (cases) |case| {
        try std.testing.expectEqual(case[1], try evalFormula(std.testing.allocator, case[0]));
    }

    try std.testing.expectError(error.UnexpectedVariable, evalFormula(std.testing.allocator, "A1&"));
}
