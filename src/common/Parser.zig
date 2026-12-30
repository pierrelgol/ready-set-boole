const std = @import("std");
const Allocator = std.mem.Allocator;
const AstNode = @import("AstNode.zig").AstNode;
const BinaryOperator = @import("AstNode.zig").BinaryOperator;
const variableFromLetter = @import("AstNode.zig").variableFromLetter;

/// Every pass over the tree is recursive: this bound keeps them clear of a stack overflow,
/// including on the normal forms, where each '=' or '^' becomes two levels.
pub const max_depth = 2_000;

pub const Error = error{
    EmptyFormula,
    InvalidCharacter,
    MissingOperand,
    MissingOperator,
    FormulaTooDeep,
} || Allocator.Error;

const Subtree = struct {
    node: *const AstNode,
    depth: usize,
};

/// The returned tree lives in `arena`.
pub fn parse(arena: Allocator, formula: []const u8) Error!*const AstNode {
    if (formula.len == 0) {
        return error.EmptyFormula;
    }

    const nodes = try arena.alloc(AstNode, formula.len);
    var stack: std.ArrayList(Subtree) = try .initCapacity(arena, formula.len);

    for (formula, nodes) |character, *node| {
        var depth: usize = 1;

        switch (character) {
            '0', '1' => node.* = .{ .value = character == '1' },
            'A'...'Z' => node.* = .{ .variable = variableFromLetter(character) },
            '!' => {
                const operand = stack.pop() orelse return error.MissingOperand;

                node.* = .{ .negation = operand.node };
                depth += operand.depth;
            },
            '&', '|', '^', '>', '=' => {
                const rhs = stack.pop() orelse return error.MissingOperand;
                const lhs = stack.pop() orelse return error.MissingOperand;
                const operator: BinaryOperator = @fromBackingInt(character);

                node.* = .{ .binary = .{ .operator = operator, .lhs = lhs.node, .rhs = rhs.node } };
                depth += @max(lhs.depth, rhs.depth);
            },
            else => return error.InvalidCharacter,
        }

        if (depth > max_depth) {
            return error.FormulaTooDeep;
        }

        stack.appendAssumeCapacity(.{ .node = node, .depth = depth });
    }

    if (stack.items.len != 1) {
        return error.MissingOperator;
    }

    return stack.items[0].node;
}

test "invalid formulas are rejected" {
    var arena_instance: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena_instance.deinit();

    const arena = arena_instance.allocator();
    const too_deep = "1" ++ @as([max_depth]u8, @splat('!'));

    try std.testing.expectError(error.EmptyFormula, parse(arena, ""));
    try std.testing.expectError(error.InvalidCharacter, parse(arena, "1a&"));
    try std.testing.expectError(error.MissingOperand, parse(arena, "!"));
    try std.testing.expectError(error.MissingOperand, parse(arena, "1&"));
    try std.testing.expectError(error.MissingOperand, parse(arena, "11&&"));
    try std.testing.expectError(error.MissingOperator, parse(arena, "11"));
    try std.testing.expectError(error.FormulaTooDeep, parse(arena, too_deep));
    _ = try parse(arena, too_deep[0..max_depth]);
}

test "fuzz: an accepted formula is written back unchanged" {
    try std.testing.fuzz({}, fuzzRoundTrip, .{});
}

fn fuzzRoundTrip(_: void, smith: *std.testing.Smith) !void {
    var arena_instance: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena_instance.deinit();

    const alphabet = "01ABYZ!&|^>=?";
    var formula: [64]u8 = undefined;
    var length: usize = 0;
    while (length < formula.len and !smith.eos()) {
        formula[length] = alphabet[smith.index(alphabet.len)];
        length += 1;
    }

    const root = parse(arena_instance.allocator(), formula[0..length]) catch return;

    var buffer: [formula.len]u8 = undefined;
    var writer: std.Io.Writer = .fixed(&buffer);
    try root.writeFormula(&writer);
    try std.testing.expectEqualStrings(formula[0..length], writer.buffered());
}
