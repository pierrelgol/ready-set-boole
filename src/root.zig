const std = @import("std");

pub const AstNode = @import("common/AstNode.zig").AstNode;
pub const Cli = @import("common/Cli.zig");
pub const Parser = @import("common/Parser.zig");

pub const adder = @import("ex00/Adder.zig").adder;
pub const multiplier = @import("ex01/Multiplier.zig").multiplier;
pub const grayCode = @import("ex02/GrayCode.zig").grayCode;
pub const evalFormula = @import("ex03/BooleanEvaluation.zig").evalFormula;
pub const printTruthTable = @import("ex04/TruthTable.zig").printTruthTable;
pub const negationNormalForm = @import("ex05/NegationNormalForm.zig").negationNormalForm;
pub const conjunctiveNormalForm = @import("ex06/ConjunctiveNormalForm.zig").conjunctiveNormalForm;
pub const sat = @import("ex07/Satisfiability.zig").sat;
pub const powerset = @import("ex08/Powerset.zig").powerset;
pub const evalSet = @import("ex09/SetEvaluation.zig").evalSet;
pub const map = @import("ex10/Curve.zig").map;
pub const reverseMap = @import("ex11/InverseCurve.zig").reverseMap;

test {
    std.testing.refAllDecls(@This());
    _ = @import("properties_test.zig");
}
