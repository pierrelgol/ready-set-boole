const std = @import("std");
const Curve = @import("../ex10/Curve.zig");

pub const Point = struct { x: u16, y: u16 };

pub fn reverseMap(n: f64) error{ OutOfRange, NotOnCurve }!Point {
    // Written so that NaN is refused too.
    if (!(n >= 0 and n <= 1)) {
        return error.OutOfRange;
    }

    const position: u32 = @round(n * Curve.last_position);
    const point: Point = .{ .x = extractEvenBits(position), .y = extractEvenBits(position >> 1) };

    if (Curve.map(point.x, point.y) != n) {
        return error.NotOnCurve;
    }

    return point;
}

fn extractEvenBits(position: u32) u16 {
    var coordinate: u16 = 0;

    for (0..16) |bit| {
        const extracted: u16 = @intCast((position >> @intCast(2 * bit)) & 1);
        coordinate |= extracted << @intCast(bit);
    }

    return coordinate;
}

test reverseMap {
    var random_generator: std.Random.DefaultPrng = .init(std.testing.random_seed);
    const random = random_generator.random();

    for ([_]Point{ .{ .x = 0, .y = 0 }, .{ .x = 0xFFFF, .y = 0 }, .{ .x = 0, .y = 0xFFFF }, .{ .x = 0xFFFF, .y = 0xFFFF } }) |corner| {
        try std.testing.expectEqual(corner, try reverseMap(Curve.map(corner.x, corner.y)));
    }

    for (0..100_000) |_| {
        const point: Point = .{ .x = random.int(u16), .y = random.int(u16) };
        try std.testing.expectEqual(point, try reverseMap(Curve.map(point.x, point.y)));
    }

    try std.testing.expectError(error.OutOfRange, reverseMap(-0.1));
    try std.testing.expectError(error.OutOfRange, reverseMap(1.1));
    try std.testing.expectError(error.OutOfRange, reverseMap(std.math.nan(f64)));
    try std.testing.expectError(error.NotOnCurve, reverseMap(0.5));
}
