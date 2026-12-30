const std = @import("std");
const Allocator = std.mem.Allocator;
const Writer = std.Io.Writer;
const Parser = @import("../common/Parser.zig");
const AstNode = @import("../common/AstNode.zig").AstNode;
const BinaryOperator = @import("../common/AstNode.zig").BinaryOperator;

pub const Error = Parser.Error || error{UnexpectedConstant};

/// Both normal forms of a node, so that negating it is a swap instead of a second traversal.
pub const NormalForms = struct {
    affirmed: *const AstNode,
    negated: *const AstNode,
};

/// The returned formula is owned by the caller.
pub fn negationNormalForm(gpa: Allocator, formula: []const u8) Error![]u8 {
    var arena_instance: std.heap.ArenaAllocator = .init(gpa);
    defer arena_instance.deinit();

    const arena = arena_instance.allocator();
    const root = try Parser.parse(arena, formula);
    const forms = try normalize(arena, root);

    var output: Writer.Allocating = .init(gpa);
    defer output.deinit();

    // The only way an allocating writer fails is by running out of memory.
    forms.affirmed.writeFormula(&output.writer) catch return error.OutOfMemory;

    return output.toOwnedSlice();
}

pub fn normalize(arena: Allocator, node: *const AstNode) (Allocator.Error || error{UnexpectedConstant})!NormalForms {
    switch (node.*) {
        .value => return error.UnexpectedConstant,
        .variable => return .{
            .affirmed = node,
            .negated = try AstNode.create(arena, .{ .negation = node }),
        },
        .negation => |operand| return swap(try normalize(arena, operand)),
        .binary => |binary| {
            const lhs = try normalize(arena, binary.lhs);
            const rhs = try normalize(arena, binary.rhs);

            return switch (binary.operator) {
                .conjunction => conjoin(arena, lhs, rhs),
                .disjunction => swap(try conjoin(arena, swap(lhs), swap(rhs))),
                .material_condition => swap(try conjoin(arena, lhs, swap(rhs))),
                .logical_equivalence => equate(arena, lhs, rhs),
                .exclusive_disjunction => equate(arena, lhs, swap(rhs)),
            };
        },
    }
}

fn swap(forms: NormalForms) NormalForms {
    return .{ .affirmed = forms.negated, .negated = forms.affirmed };
}

fn conjoin(arena: Allocator, lhs: NormalForms, rhs: NormalForms) Allocator.Error!NormalForms {
    return .{
        .affirmed = try join(arena, .conjunction, lhs.affirmed, rhs.affirmed),
        .negated = try join(arena, .disjunction, lhs.negated, rhs.negated),
    };
}

fn equate(arena: Allocator, lhs: NormalForms, rhs: NormalForms) Allocator.Error!NormalForms {
    const both = try join(arena, .conjunction, lhs.affirmed, rhs.affirmed);
    const neither = try join(arena, .conjunction, lhs.negated, rhs.negated);
    const only_lhs = try join(arena, .conjunction, lhs.affirmed, rhs.negated);
    const only_rhs = try join(arena, .conjunction, lhs.negated, rhs.affirmed);

    return .{
        .affirmed = try join(arena, .disjunction, both, neither),
        .negated = try join(arena, .disjunction, only_lhs, only_rhs),
    };
}

fn join(
    arena: Allocator,
    operator: BinaryOperator,
    lhs: *const AstNode,
    rhs: *const AstNode,
) Allocator.Error!*const AstNode {
    return AstNode.create(arena, .{ .binary = .{ .operator = operator, .lhs = lhs, .rhs = rhs } });
}

test negationNormalForm {
    const cases = [_]struct { []const u8, []const u8 }{
        .{ "AB&!", "A!B!|" },
        .{ "AB|!", "A!B!&" },
        .{ "AB>", "A!B|" },
        .{ "AB=", "AB&A!B!&|" },
        .{ "AB|C&!", "A!B!&C!|" },
        .{ "A!!", "A" },
        .{ "AB^", "AB!&A!B&|" },
        .{ "AB>!", "AB!&" },
    };

    for (cases) |case| {
        const normal_form = try negationNormalForm(std.testing.allocator, case[0]);
        defer std.testing.allocator.free(normal_form);

        try std.testing.expectEqualStrings(case[1], normal_form);
    }

    try std.testing.expectError(error.UnexpectedConstant, negationNormalForm(std.testing.allocator, "A1&"));
}
