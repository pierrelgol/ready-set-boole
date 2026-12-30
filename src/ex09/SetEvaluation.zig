const std = @import("std");
const Allocator = std.mem.Allocator;
const Parser = @import("../common/Parser.zig");
const ast = @import("../common/AstNode.zig");

pub const Error = Parser.Error || error{SetCountMismatch};

/// An element belongs to the result exactly when the formula is true for "is it in A, is it in B, ...".
/// The returned set is owned by the caller.
pub fn evalSet(gpa: Allocator, formula: []const u8, sets: []const []const i32) Error![]i32 {
    var arena_instance: std.heap.ArenaAllocator = .init(gpa);
    defer arena_instance.deinit();

    const arena = arena_instance.allocator();
    const root = try Parser.parse(arena, formula);

    if (sets.len > 'Z' - 'A' + 1) {
        return error.SetCountMismatch;
    }

    var expected_variables: ast.VariableSet = 0;
    var memberships: std.array_hash_map.Auto(i32, ast.VariableSet) = .empty;

    for (sets, 'A'..) |set, letter| {
        const variable = ast.variableFromLetter(@intCast(letter));
        expected_variables |= variable;

        for (set) |element| {
            const membership = try memberships.getOrPutValue(arena, element, 0);
            membership.value_ptr.* |= variable;
        }
    }

    if (root.collectVariables() != expected_variables) {
        return error.SetCountMismatch;
    }

    var result: std.ArrayList(i32) = .empty;
    defer result.deinit(gpa);

    for (memberships.keys(), memberships.values()) |element, membership| {
        if (root.evaluate(membership)) {
            try result.append(gpa, element);
        }
    }

    return result.toOwnedSlice(gpa);
}

test evalSet {
    const gpa = std.testing.allocator;
    const a: []const i32 = &.{ 0, 1, 2 };
    const b: []const i32 = &.{ 0, 3, 4 };

    const cases = [_]struct { []const u8, []const []const i32, []const i32 }{
        .{ "AB&", &.{ a, b }, &.{0} },
        .{ "AB|", &.{ a, &.{ 3, 4, 5 } }, &.{ 0, 1, 2, 3, 4, 5 } },
        .{ "A!", &.{a}, &.{} },
        .{ "AB^", &.{ a, b }, &.{ 1, 2, 3, 4 } },
        .{ "AB>", &.{ a, b }, &.{ 0, 3, 4 } },
        .{ "AB=", &.{ a, b }, &.{0} },
    };

    for (cases) |case| {
        const result = try evalSet(gpa, case[0], case[1]);
        defer gpa.free(result);

        try std.testing.expectEqualSlices(i32, case[2], result);
    }

    try std.testing.expectError(error.SetCountMismatch, evalSet(gpa, "AB&", &.{a}));
    try std.testing.expectError(error.SetCountMismatch, evalSet(gpa, "A", &.{ a, b }));
    try std.testing.expectError(error.SetCountMismatch, evalSet(gpa, "AC&", &.{ a, b }));
}
