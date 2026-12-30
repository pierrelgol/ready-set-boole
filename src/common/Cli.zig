const std = @import("std");
const Allocator = std.mem.Allocator;
const Writer = std.Io.Writer;

pub const Arguments = []const [:0]const u8;
pub const Demonstration = fn (arena: Allocator, writer: *Writer, arguments: Arguments) anyerror!void;

pub fn run(
    init: std.process.Init,
    usage: []const u8,
    examples: []const Arguments,
    demonstrate: *const Demonstration,
) !void {
    const arena = init.arena.allocator();
    const command_line = try init.minimal.args.toSlice(arena);

    var stdout_buffer: [64 * 1024]u8 = undefined;
    var stdout_writer: std.Io.File.Writer = .initStreaming(.stdout(), init.io, &stdout_buffer);
    const stdout = &stdout_writer.interface;

    if (command_line.len > 1) {
        demonstrate(arena, stdout, command_line[1..]) catch |err| switch (err) {
            error.WriteFailed => return err,
            else => std.process.fatal("{t}\nusage: {s} {s}", .{ err, command_line[0], usage }),
        };
    } else {
        for (examples) |example| {
            try demonstrate(arena, stdout, example);
        }
    }

    try stdout.flush();
}

pub fn expectCount(arguments: Arguments, count: usize) error{WrongArgumentCount}!void {
    if (arguments.len != count) {
        return error.WrongArgumentCount;
    }
}
