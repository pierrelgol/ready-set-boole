const std = @import("std");

pub fn adder(a: u32, b: u32) u32 {
    var sum = a;
    var carry = b;

    while (carry != 0) {
        const next_carry = (sum & carry) << 1;
        sum = sum ^ carry;
        carry = next_carry;
    }

    return sum;
}

test adder {
    var random_generator: std.Random.DefaultPrng = .init(std.testing.random_seed);
    const random = random_generator.random();
    const max = std.math.maxInt(u32);

    try std.testing.expectEqual(0, adder(0, 0));
    try std.testing.expectEqual(0, adder(max, 1));
    try std.testing.expectEqual(max - 1, adder(max, max));

    for (0..10_000) |_| {
        const a = random.int(u32);
        const b = random.int(u32);
        try std.testing.expectEqual(a +% b, adder(a, b));
    }
}
