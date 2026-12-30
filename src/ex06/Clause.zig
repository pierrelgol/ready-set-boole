const std = @import("std");
const ast = @import("../common/AstNode.zig");
const VariableSet = ast.VariableSet;

const Self = @This();

affirmed: VariableSet,
negated: VariableSet,

pub fn merge(self: Self, other: Self) Self {
    return .{
        .affirmed = self.affirmed | other.affirmed,
        .negated = self.negated | other.negated,
    };
}

pub fn isTautology(self: Self) bool {
    return self.affirmed & self.negated != 0;
}

pub fn implies(self: Self, other: Self) bool {
    return self.affirmed & ~other.affirmed == 0 and self.negated & ~other.negated == 0;
}

/// (X or v) and (Y or not v) imply (X or Y). Clashing on several variables only yields tautologies.
pub fn resolve(self: Self, other: Self) ?Self {
    const clash = (self.affirmed & other.negated) | (self.negated & other.affirmed);
    if (@popCount(clash) != 1) {
        return null;
    }

    const merged = self.merge(other);

    return .{ .affirmed = merged.affirmed & ~clash, .negated = merged.negated & ~clash };
}

pub fn write(self: Self, writer: *std.Io.Writer) std.Io.Writer.Error!void {
    const literal_count = @popCount(self.affirmed) + @popCount(self.negated);
    std.debug.assert(literal_count > 0);

    for ('A'..'Z' + 1) |character| {
        const letter: u8 = @intCast(character);
        const variable = ast.variableFromLetter(letter);

        if (self.affirmed & variable != 0) {
            try writer.writeByte(letter);
        }
        if (self.negated & variable != 0) {
            try writer.print("{c}!", .{letter});
        }
    }

    try writer.splatByteAll('|', literal_count - 1);
}
