const std = @import("std");

pub const Span = struct {
    start: usize,
    end: usize,

    pub fn single(idx: usize) Span {
        return .{ .start = idx, .end = idx };
    }

    pub fn range(start: usize, end: usize) Span {
        return .{ .start = start, .end = end };
    }

    pub fn count(self: Span) usize {
        return (self.end - self.start) + 1;
    }
};

/// A stack implementation where its upper bound is known at comptime
/// Is a concrete type better here?
pub fn Stack(comptime T: type, comptime max_size: comptime_int) type {
    return struct {
        const Self = @This();
        const MaxSize = max_size;
        pub const Error = error{ Overflow, Underflow };

        /// The data in the stack
        data: [max_size]T,
        /// The stack pointer
        pointer: usize,

        pub const empty: Self = .{ .data = undefined, .pointer = 0 };

        pub fn push(self: *Self, item: T) Error!void {
            if (self.pointer >= MaxSize) {
                return error.Overflow;
            }

            self.data[self.pointer] = item;
            self.pointer += 1;
        }

        /// Pops the item off of the stack
        /// NOTE: This is only a spiritual pop as the data is not actually removed in this case. Instead, our stack pointer just moves
        pub fn pop(self: *Self) Error!T {
            if (self.pointer <= 0) {
                return error.Underflow;
            }

            self.pointer -= 1;
            return self.data[self.pointer];
        }
    };
}

test "ensure stack pushes and pops correctly" {
    var stack: Stack(u8, 256) = .empty;

    try stack.push(255);
    try std.testing.expectEqual(1, stack.pointer);

    const data = try stack.pop();
    try std.testing.expectEqual(255, data);
}

test "ensure stack returns overflow / underflow for those cases" {
    var stack: Stack(u8, 256) = .empty;

    const result = stack.pop();
    try std.testing.expectError(error.Underflow, result);

    stack.pointer = 256;

    const data = stack.push(255);
    try std.testing.expectError(error.Overflow, data);
}
