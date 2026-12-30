const std = @import("std");
const Allocator = std.mem.Allocator;
const Writer = std.Io.Writer;

/// One bit per letter, 'A' being the most significant, so that counting upwards
/// enumerates truth table rows in the order the subject prints them.
pub const VariableSet = u26;

pub fn variableFromLetter(letter: u8) VariableSet {
    std.debug.assert('A' <= letter and letter <= 'Z');

    return @as(VariableSet, 1) << @intCast('Z' - letter);
}

pub fn letterFromVariable(variable: VariableSet) u8 {
    std.debug.assert(@popCount(variable) == 1);

    return 'A' + @as(u8, @clz(variable));
}

/// Steps through every subset of `variables` in increasing order, then wraps to 0:
/// the bits outside the set are filled with ones so that the carry of the + 1 crosses them.
pub fn nextAssignment(assignment: VariableSet, variables: VariableSet) VariableSet {
    return ((assignment | ~variables) +% 1) & variables;
}

pub const BinaryOperator = enum(u8) {
    conjunction = '&',
    disjunction = '|',
    exclusive_disjunction = '^',
    material_condition = '>',
    logical_equivalence = '=',

    pub fn apply(operator: BinaryOperator, lhs: bool, rhs: bool) bool {
        return switch (operator) {
            .conjunction => lhs and rhs,
            .disjunction => lhs or rhs,
            .exclusive_disjunction => lhs != rhs,
            .material_condition => !lhs or rhs,
            .logical_equivalence => lhs == rhs,
        };
    }
};

pub const AstNode = union(enum) {
    value: bool,
    variable: VariableSet,
    negation: *const AstNode,
    binary: Binary,

    pub const Binary = struct {
        operator: BinaryOperator,
        lhs: *const AstNode,
        rhs: *const AstNode,
    };

    pub fn create(arena: Allocator, content: AstNode) Allocator.Error!*const AstNode {
        const node = try arena.create(AstNode);
        node.* = content;

        return node;
    }

    pub fn evaluate(node: *const AstNode, true_variables: VariableSet) bool {
        return switch (node.*) {
            .value => |value| value,
            .variable => |variable| true_variables & variable != 0,
            .negation => |operand| !operand.evaluate(true_variables),
            .binary => |binary| binary.operator.apply(
                binary.lhs.evaluate(true_variables),
                binary.rhs.evaluate(true_variables),
            ),
        };
    }

    pub fn collectVariables(node: *const AstNode) VariableSet {
        return switch (node.*) {
            .value => 0,
            .variable => |variable| variable,
            .negation => |operand| operand.collectVariables(),
            .binary => |binary| binary.lhs.collectVariables() | binary.rhs.collectVariables(),
        };
    }

    fn symbol(node: *const AstNode) u8 {
        return switch (node.*) {
            .value => |value| '0' + @as(u8, @intFromBool(value)),
            .variable => |variable| letterFromVariable(variable),
            .negation => '!',
            .binary => |binary| @backingInt(binary.operator),
        };
    }

    pub fn writeFormula(node: *const AstNode, writer: *Writer) Writer.Error!void {
        switch (node.*) {
            .value, .variable => {},
            .negation => |operand| try operand.writeFormula(writer),
            .binary => |binary| {
                try binary.lhs.writeFormula(writer);
                try binary.rhs.writeFormula(writer);
            },
        }

        try writer.writeByte(node.symbol());
    }

    pub fn writeTree(node: *const AstNode, gpa: Allocator, writer: *Writer) (Allocator.Error || Writer.Error)!void {
        var indentation: std.ArrayList(u8) = .empty;
        defer indentation.deinit(gpa);

        try writer.print("{c}\n", .{node.symbol()});
        try node.writeChildren(gpa, writer, &indentation);
    }

    fn writeChildren(
        node: *const AstNode,
        gpa: Allocator,
        writer: *Writer,
        indentation: *std.ArrayList(u8),
    ) (Allocator.Error || Writer.Error)!void {
        switch (node.*) {
            .value, .variable => {},
            .negation => |operand| try operand.writeBranch(gpa, writer, indentation, "└── ", "    "),
            .binary => |binary| {
                try binary.lhs.writeBranch(gpa, writer, indentation, "├── ", "│   ");
                try binary.rhs.writeBranch(gpa, writer, indentation, "└── ", "    ");
            },
        }
    }

    fn writeBranch(
        node: *const AstNode,
        gpa: Allocator,
        writer: *Writer,
        indentation: *std.ArrayList(u8),
        connector: []const u8,
        continuation: []const u8,
    ) (Allocator.Error || Writer.Error)!void {
        try writer.print("{s}{s}{c}\n", .{ indentation.items, connector, node.symbol() });

        const parent_length = indentation.items.len;
        try indentation.appendSlice(gpa, continuation);
        try node.writeChildren(gpa, writer, indentation);
        indentation.shrinkRetainingCapacity(parent_length);
    }
};

test nextAssignment {
    const variables = variableFromLetter('A') | variableFromLetter('C');

    var assignment: VariableSet = 0;
    for ([_]VariableSet{ variableFromLetter('C'), variableFromLetter('A'), variables, 0 }) |expected| {
        assignment = nextAssignment(assignment, variables);
        try std.testing.expectEqual(expected, assignment);
    }
}

test "tree drawing" {
    const one: AstNode = .{ .value = true };
    const variable: AstNode = .{ .variable = variableFromLetter('B') };
    const negation: AstNode = .{ .negation = &variable };
    const root: AstNode = .{ .binary = .{ .operator = .conjunction, .lhs = &negation, .rhs = &one } };

    var buffer: [128]u8 = undefined;
    var writer: Writer = .fixed(&buffer);
    try root.writeTree(std.testing.allocator, &writer);

    try std.testing.expectEqualStrings("&\n├── !\n│   └── B\n└── 1\n", writer.buffered());
}
