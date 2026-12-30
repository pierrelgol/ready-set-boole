const std = @import("std");
const boole = @import("boole");

pub fn main(init: std.process.Init) !void {
    var stdin_buffer: [64 * 1024]u8 = undefined;
    var stdin_reader: std.Io.File.Reader = .initStreaming(.stdin(), init.io, &stdin_buffer);

    var stdout_buffer: [4096]u8 = undefined;
    var stdout_writer: std.Io.File.Writer = .initStreaming(.stdout(), init.io, &stdout_buffer);
    const stdout = &stdout_writer.interface;

    while (true) {
        try stdout.writeAll(">>> ");
        try stdout.flush();

        const formula = try stdin_reader.interface.takeDelimiter('\n') orelse break;

        describe(init.gpa, stdout, formula) catch |err| switch (err) {
            error.WriteFailed => return err,
            else => try stdout.print("error: {t}\n", .{err}),
        };
    }

    try stdout.writeByte('\n');
    try stdout.flush();
}

fn describe(gpa: std.mem.Allocator, writer: *std.Io.Writer, formula: []const u8) !void {
    var arena_instance: std.heap.ArenaAllocator = .init(gpa);
    defer arena_instance.deinit();

    const arena = arena_instance.allocator();
    const root = try boole.Parser.parse(arena, formula);

    try root.writeTree(arena, writer);

    if (root.collectVariables() == 0) {
        try writer.print("value: {}\n", .{root.evaluate(0)});
        return;
    }

    try writer.print("satisfiable: {}\n", .{try boole.sat(arena, formula)});
    try writer.print("NNF: {s}\n", .{try boole.negationNormalForm(arena, formula)});
    try writer.print("CNF: {s}\n", .{try boole.conjunctiveNormalForm(arena, formula)});
}
