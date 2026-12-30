const std = @import("std");
const Allocator = std.mem.Allocator;

/// 2^31 subsets already need 32 GiB for the list of slices alone.
const max_set_length = 31;

/// The subsets live in `arena`.
pub fn powerset(arena: Allocator, set: []const i32) (Allocator.Error || error{SetTooLarge})![]const []const i32 {
    if (set.len > max_set_length) {
        return error.SetTooLarge;
    }

    const subsets = try arena.alloc([]const i32, @as(usize, 1) << @intCast(set.len));

    for (subsets, 0..) |*subset, selection| {
        const members = try arena.alloc(i32, @popCount(selection));
        var member_count: usize = 0;

        for (set, 0..) |element, position| {
            if ((selection >> @intCast(position)) & 1 == 1) {
                members[member_count] = element;
                member_count += 1;
            }
        }

        subset.* = members;
    }

    return subsets;
}

test powerset {
    var arena_instance: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena_instance.deinit();

    const arena = arena_instance.allocator();

    const expected = [_][]const i32{
        &.{}, &.{1}, &.{-2}, &.{ 1, -2 }, &.{3}, &.{ 1, 3 }, &.{ -2, 3 }, &.{ 1, -2, 3 },
    };
    try std.testing.expectEqualDeep(&expected, try powerset(arena, &.{ 1, -2, 3 }));
    try std.testing.expectEqualDeep(expected[0..1], try powerset(arena, &.{}));
    try std.testing.expectError(error.SetTooLarge, powerset(arena, &@as([max_set_length + 1]i32, @splat(0))));
}
