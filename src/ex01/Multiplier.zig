const std = @import("std");
const adder = @import("../ex00/Adder.zig").adder;

pub fn multiplier(a: u32, b: u32) u32 {
    var product: u32 = 0;
    var shifted_a = a;
    var remaining_b = b;

    for (0..32) |_| {
        if (remaining_b & 1 == 1) {
            product = adder(product, shifted_a);
        }

        shifted_a = shifted_a << 1;
        remaining_b = remaining_b >> 1;
    }

    return product;
}

test multiplier {
    var random_generator: std.Random.DefaultPrng = .init(std.testing.random_seed);
    const random = random_generator.random();
    const max = std.math.maxInt(u32);

    try std.testing.expectEqual(0, multiplier(max, 0));
    try std.testing.expectEqual(max, multiplier(1, max));
    try std.testing.expectEqual(1, multiplier(max, max));

    for (0..10_000) |_| {
        const a = random.int(u32);
        const b = random.int(u32);
        try std.testing.expectEqual(a *% b, multiplier(a, b));
    }
}
