const std = @import("std");
const Allocator = std.mem.Allocator;
const Writer = std.Io.Writer;
const Parser = @import("../common/Parser.zig");
const AstNode = @import("../common/AstNode.zig").AstNode;
const VariableSet = @import("../common/AstNode.zig").VariableSet;
const NegationNormalForm = @import("../ex05/NegationNormalForm.zig");
const Clause = @import("Clause.zig");

const ClauseList = std.ArrayList(Clause);
const KnownClauses = std.AutoHashMapUnmanaged(*const AstNode, ClauseList);

/// shortcut: once the search holds more clauses than this, the CNF stays valid but not fully simplified,
/// because the number of prime clauses can explode; raise it if larger formulas ever need simplifying.
const max_simplified_clauses = 64;

/// The returned formula is owned by the caller.
pub fn conjunctiveNormalForm(gpa: Allocator, formula: []const u8) NegationNormalForm.Error![]u8 {
    var arena_instance: std.heap.ArenaAllocator = .init(gpa);
    defer arena_instance.deinit();

    const arena = arena_instance.allocator();
    const root = try Parser.parse(arena, formula);
    const forms = try NegationNormalForm.normalize(arena, root);

    var known_clauses: KnownClauses = .empty;
    const clauses = try simplify(arena, try distribute(arena, &known_clauses, forms.affirmed));

    var output: Writer.Allocating = .init(gpa);
    defer output.deinit();

    // The only way an allocating writer fails is by running out of memory.
    writeClauses(&output.writer, clauses.items, root.collectVariables()) catch return error.OutOfMemory;

    return output.toOwnedSlice();
}

/// The normal form shares subtrees: without `known_clauses`, a chain of '=' would visit them exponentially often.
fn distribute(arena: Allocator, known_clauses: *KnownClauses, node: *const AstNode) Allocator.Error!ClauseList {
    if (known_clauses.get(node)) |clauses| {
        return clauses;
    }

    var clauses: ClauseList = .empty;

    switch (node.*) {
        .value => unreachable,
        .variable => |variable| try clauses.append(arena, .{ .affirmed = variable, .negated = 0 }),
        .negation => |operand| try clauses.append(arena, .{ .affirmed = 0, .negated = operand.variable }),
        .binary => |binary| {
            const lhs = try distribute(arena, known_clauses, binary.lhs);
            const rhs = try distribute(arena, known_clauses, binary.rhs);

            switch (binary.operator) {
                .conjunction => {
                    clauses = try lhs.clone(arena);
                    for (rhs.items) |clause| {
                        _ = try insertUnlessImplied(arena, &clauses, clause);
                    }
                },
                .disjunction => for (lhs.items) |left_clause| {
                    for (rhs.items) |right_clause| {
                        _ = try insertUnlessImplied(arena, &clauses, left_clause.merge(right_clause));
                    }
                },
                .exclusive_disjunction, .material_condition, .logical_equivalence => unreachable,
            }
        },
    }

    try known_clauses.put(arena, node, clauses);

    return clauses;
}

/// Keeps the list free of tautologies and of clauses implied by another one.
fn insertUnlessImplied(arena: Allocator, clauses: *ClauseList, candidate: Clause) Allocator.Error!bool {
    if (candidate.isTautology()) {
        return false;
    }

    for (clauses.items) |clause| {
        if (clause.implies(candidate)) {
            return false;
        }
    }

    var kept_count: usize = 0;
    for (clauses.items) |clause| {
        if (!candidate.implies(clause)) {
            clauses.items[kept_count] = clause;
            kept_count += 1;
        }
    }
    clauses.shrinkRetainingCapacity(kept_count);
    try clauses.append(arena, candidate);

    return true;
}

/// Same purpose as a Karnaugh map, for any number of variables: find the largest groups,
/// then drop those already covered by the others.
fn simplify(arena: Allocator, clauses: ClauseList) Allocator.Error!ClauseList {
    var simplified = try findPrimeClauses(arena, clauses) orelse return clauses;

    var index = simplified.items.len;
    while (index > 0) {
        index -= 1;

        var others = try simplified.clone(arena);
        const candidate = others.orderedRemove(index);
        var primes_of_others = try findPrimeClauses(arena, others) orelse continue;

        const is_needed = try insertUnlessImplied(arena, &primes_of_others, candidate);
        if (!is_needed) {
            simplified = others;
        }
    }

    return simplified;
}

/// Consensus method: once resolving clauses together yields nothing new, what remains is every prime clause.
fn findPrimeClauses(arena: Allocator, clauses: ClauseList) Allocator.Error!?ClauseList {
    var primes = try clauses.clone(arena);
    var has_changed = true;

    while (has_changed) {
        if (primes.items.len > max_simplified_clauses) {
            return null;
        }
        has_changed = false;

        const previous = try primes.clone(arena);
        for (previous.items, 0..) |clause, index| {
            for (previous.items[0..index]) |other| {
                const resolvent = clause.resolve(other) orelse continue;

                if (try insertUnlessImplied(arena, &primes, resolvent)) {
                    has_changed = true;
                }
            }
        }
    }

    return primes;
}

fn writeClauses(writer: *Writer, clauses: []const Clause, variables: VariableSet) Writer.Error!void {
    const first_variable = @as(VariableSet, 1) << @intCast(@bitSizeOf(VariableSet) - 1 - @clz(variables));

    if (clauses.len == 0) {
        const always_true: Clause = .{ .affirmed = first_variable, .negated = first_variable };
        return always_true.write(writer);
    }

    if (clauses[0].affirmed | clauses[0].negated == 0) {
        const affirmation: Clause = .{ .affirmed = first_variable, .negated = 0 };
        const negation: Clause = .{ .affirmed = 0, .negated = first_variable };
        return writeClauses(writer, &.{ affirmation, negation }, variables);
    }

    for (clauses) |clause| {
        try clause.write(writer);
    }
    try writer.splatByteAll('&', clauses.len - 1);
}

test conjunctiveNormalForm {
    const cases = [_]struct { []const u8, []const u8 }{
        .{ "ABCD&|&", "ABC|BD|&&" },
        .{ "AB&!", "A!B!|" },
        .{ "AB|!", "A!B!&" },
        .{ "AB|C&", "AB|C&" },
        .{ "AB|C|D|", "ABCD|||" },
        .{ "AB&C&D&", "ABCD&&&" },
        .{ "AB&!C!|", "A!B!C!||" },
        .{ "AB|!C!&", "A!B!C!&&" },
        .{ "AA!|", "AA!|" },
        .{ "BB!&", "BB!&" },
        .{ "AB|AB!|&", "A" },
        .{ "AB|A!C|&BC|&", "AB|A!C|&" },
    };

    for (cases) |case| {
        const normal_form = try conjunctiveNormalForm(std.testing.allocator, case[0]);
        defer std.testing.allocator.free(normal_form);

        try std.testing.expectEqualStrings(case[1], normal_form);
    }

    try std.testing.expectError(error.UnexpectedConstant, conjunctiveNormalForm(std.testing.allocator, "A1&"));
}

test "the deepest chain of '=' neither overflows the stack nor takes exponential time" {
    var formula: [2 * Parser.max_depth - 1]u8 = @splat('A');
    for (1..Parser.max_depth) |operator_index| {
        formula[2 * operator_index] = '=';
    }

    const normal_form = try conjunctiveNormalForm(std.testing.allocator, &formula);
    defer std.testing.allocator.free(normal_form);

    try std.testing.expectEqualStrings("AA!|", normal_form);
}
