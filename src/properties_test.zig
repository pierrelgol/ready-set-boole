const std = @import("std");
const Allocator = std.mem.Allocator;
const ast = @import("common/AstNode.zig");
const boole = @import("root.zig");

const symbols = "ABCDE!!&|^>=";

test "random formulas: parsing round-trips, normal forms are well-formed and equivalent, sat agrees with the truth table" {
    var random_generator: std.Random.DefaultPrng = .init(std.testing.random_seed);
    const random = random_generator.random();

    for (0..3_000) |_| {
        var arena_instance: std.heap.ArenaAllocator = .init(std.testing.allocator);
        defer arena_instance.deinit();

        const arena = arena_instance.allocator();
        const formula = try generateFormula(arena, random);
        errdefer std.debug.print("formula: {s}\n", .{formula});

        const negation_form = try boole.negationNormalForm(arena, formula);
        const conjunctive_form = try boole.conjunctiveNormalForm(arena, formula);

        const original = try boole.Parser.parse(arena, formula);
        const negation_root = try boole.Parser.parse(arena, negation_form);
        const conjunctive_root = try boole.Parser.parse(arena, conjunctive_form);

        try std.testing.expect(isNegationNormal(negation_root));
        try std.testing.expect(isNegationNormal(conjunctive_root));

        const maybe_first_conjunction = std.mem.findScalar(u8, conjunctive_form, '&');
        if (maybe_first_conjunction) |first_conjunction| {
            for (conjunctive_form[first_conjunction..]) |symbol| {
                try std.testing.expectEqual('&', symbol);
            }
        }

        var written_back: std.Io.Writer.Allocating = .init(arena);
        try original.writeFormula(&written_back.writer);
        try std.testing.expectEqualStrings(formula, written_back.written());

        const variables = original.collectVariables();
        var is_satisfiable = false;
        var assignment: ast.VariableSet = 0;
        while (true) {
            const expected = original.evaluate(assignment);
            is_satisfiable = is_satisfiable or expected;

            try std.testing.expectEqual(expected, negation_root.evaluate(assignment));
            try std.testing.expectEqual(expected, conjunctive_root.evaluate(assignment));

            assignment = ast.nextAssignment(assignment, variables);
            if (assignment == 0) {
                break;
            }
        }

        try std.testing.expectEqual(is_satisfiable, try boole.sat(arena, formula));
    }
}

fn generateFormula(arena: Allocator, random: std.Random) Allocator.Error![]const u8 {
    var formula: std.ArrayList(u8) = .empty;
    var operand_count: usize = 0;

    while (formula.items.len < 14 or operand_count != 1) {
        const is_finishing = formula.items.len >= 14;
        const symbol = symbols[random.uintLessThan(usize, symbols.len)];

        switch (symbol) {
            'A'...'E' => {
                if (is_finishing) {
                    continue;
                }
                operand_count += 1;
            },
            '!' => {
                if (operand_count == 0) {
                    continue;
                }
            },
            else => {
                if (operand_count < 2) {
                    continue;
                }
                operand_count -= 1;
            },
        }

        try formula.append(arena, symbol);
    }

    return formula.items;
}

fn isNegationNormal(node: *const boole.AstNode) bool {
    return switch (node.*) {
        .value => false,
        .variable => true,
        .negation => |operand| operand.* == .variable,
        .binary => |binary| switch (binary.operator) {
            .conjunction, .disjunction => isNegationNormal(binary.lhs) and isNegationNormal(binary.rhs),
            .exclusive_disjunction, .material_condition, .logical_equivalence => false,
        },
    };
}
