const std = @import("std");

/// Position of the last point of the curve, which is the one mapped to 1.
pub const last_position: f64 = 0xFFFF_FFFF;

pub fn map(x: u16, y: u16) f64 {
    return interleave(x, y) / last_position;
}

/// Z-order curve: the bits of x go to the even positions, the bits of y to the odd ones.
fn interleave(x: u16, y: u16) u32 {
    var position: u32 = 0;

    for (0..16) |bit| {
        const x_bit = (@as(u32, x) >> @intCast(bit)) & 1;
        const y_bit = (@as(u32, y) >> @intCast(bit)) & 1;
        position |= (x_bit | y_bit << 1) << @intCast(2 * bit);
    }

    return position;
}

test map {
    try std.testing.expectEqual(0, map(0, 0));
    try std.testing.expectEqual(1, map(0xFFFF, 0xFFFF));
    try std.testing.expectEqual(0b1110, interleave(0b10, 0b11));
}
