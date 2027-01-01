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
