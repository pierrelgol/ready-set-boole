const std = @import("std");

pub fn grayCode(n: u32) u32 {
    return n ^ (n >> 1);
}

test grayCode {
    for ([_]u32{ 0, 1, 3, 2, 6, 7, 5, 4, 12 }, 0..) |expected, n| {
        try std.testing.expectEqual(expected, grayCode(@intCast(n)));
    }

    for (0..100_000) |n| {
        const current: u32 = @intCast(n);
        try std.testing.expectEqual(1, @popCount(grayCode(current) ^ grayCode(current + 1)));
    }
}
