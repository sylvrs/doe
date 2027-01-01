const std = @import("std");
const token = @import("token.zig");
const TokenResolutionTree = @import("tree.zig").TokenResolutionTree;
const Span = @import("../utils.zig").Span;

pub const Token = token.Token;
pub const TokenKind = token.TokenKind;
pub const TokenList = token.TokenList;
pub const TokenizeError = std.mem.Allocator.Error || error{};

const SimpleTokenMap: TokenResolutionTree = .init(&.{
    .{ ":", .colon },
    .{ ":=", .define_assign },
    .{ ";", .semicolon },
    .{ ".", .dot },
    .{ "-", .minus },
    .{ "-=", .minus_assign },
    .{ "+", .plus },
    .{ "+=", .plus_assign },
    .{ "/", .divide },
    .{ "/=", .divide_assign },
    .{ "*", .times },
    .{ "*=", .times_assign },
    .{ "==", .equal },
    .{ "=", .assignment },
    .{ ">=", .greater_than_equal },
    .{ ">", .greater_than },
    .{ "<=", .less_than_equal },
    .{ "<", .less_than },
    .{ "!=", .not_equal },
    .{ "!", .shabang },
});

const SimpleKeywordMap: std.StaticStringMap(TokenKind) = .initComptime(&.{
    .{ "const", .keyword_const },
    // idrc about var vs const _but_ we will be supporting implicit initialization with `:=` so it probs doesn't matter too much
    .{ "var", .keyword_var },
    .{ "or", .keyword_or },
    .{ "and", .keyword_and },
    .{ "fn", .keyword_fn },
    .{ "if", .keyword_if },
    .{ "else", .keyword_else },
    .{ "with", .keyword_with },
});

pub const State = struct {
    idx: usize = 0,
    input: []const u8,

    pub fn canRead(self: State, idx: usize) bool {
        return idx < self.input.len;
    }

    pub fn current(self: State) u8 {
        return self.input[self.idx];
    }

    pub fn peek(self: State) ?u8 {
        return self.get(self.idx + 1);
    }

    pub fn peekAmount(self: State, amount: usize) ?[]const u8 {
        const end = self.idx + amount;
        return if (end <= self.input.len - 1) self.input[self.idx..end] else null;
    }

    inline fn get(self: State, idx: usize) ?u8 {
        return if (idx <= self.input.len - 1) self.input[idx] else null;
    }
};

pub fn tokenize(ally: std.mem.Allocator, input: []const u8) TokenizeError!TokenList.Slice {
    var tokens: TokenList = try .initCapacity(ally, 0);
    defer tokens.deinit(ally);

    var state: State = .{ .input = input };
    while (state.idx < input.len) {
        const current = state.current();

        // skip whitespace
        if (std.ascii.isWhitespace(current)) {
            state.idx += 1;
            continue;
        }

        const start: usize = state.idx;

        // If the current char is alphabetic, it's a keyword or identifier
        if (std.ascii.isAlphabetic(current)) {
            state.idx += 1;
            while (state.canRead(state.idx) and std.ascii.isAlphabetic(state.current())) {
                state.idx += 1;
            }

            const span: Span = .range(start, state.idx - 1);

            const keyword = SimpleKeywordMap.get(input[start..state.idx]);

            try tokens.append(ally, .{
                // single character = char (shocker)
                .kind = if (keyword) |kw| kw else if (span.count() == 1) .char else .identifier,
                .span = span,
            });
        } else if (std.ascii.isDigit(current)) {
            // If the current char starts with a digit, it's a keyword or identifier
            state.idx += 1;
            var is_float = false;
            // b/c we want to parse hex/octal/other number systems, we need to check if it's alpha-numeric
            // TODO: we can technically do floating-point hex here with how we're doing parsing but we won't support that as of now
            while (state.canRead(state.idx) and (std.ascii.isAlphanumeric(state.current()) or state.current() == '.')) {
                if (state.current() == '.') is_float = true;
                state.idx += 1;
            }

            try tokens.append(ally, .{
                .kind = if (is_float) .float else .int,
                .span = .range(start, state.idx - 1),
            });
        } else {
            // Fall back on simple tokens
            const match: TokenResolutionTree.Match = SimpleTokenMap.resolve(input[start..]) orelse .{ .kind = .invalid, .length = 1 };
            state.idx += match.length;
            try tokens.append(ally, .{
                .kind = match.kind,
                .span = .range(start, state.idx - 1),
            });
        }
    }

    return tokens.toOwnedSlice();
}

test "multi-operator parsing" {
    const allocator = std.testing.allocator;
    const input = ": := > >= < <= = == ! != + += - -= / /= * *=";
    const expected_kinds: []const TokenKind = &.{
        .colon,
        .define_assign,
        .greater_than,
        .greater_than_equal,
        .less_than,
        .less_than_equal,
        .assignment,
        .equal,
        .shabang,
        .not_equal,
        .plus,
        .plus_assign,
        .minus,
        .minus_assign,
        .divide,
        .divide_assign,
        .times,
        .times_assign,
    };

    var tokens = try tokenize(allocator, input);
    defer tokens.deinit(allocator);

    try std.testing.expectEqualSlices(TokenKind, expected_kinds, tokens.items(.kind));
}

test "identifier, char, and keyword parsing" {
    const allocator = std.testing.allocator;
    const input = "test abcd e f if and with";
    const expected: []const Token = &.{
        .{ .kind = .identifier, .span = .range(0, 3) },
        .{ .kind = .identifier, .span = .range(5, 8) },
        .{ .kind = .char, .span = .single(10) },
        .{ .kind = .char, .span = .single(12) },
        .{ .kind = .keyword_if, .span = .range(14, 15) },
        .{ .kind = .keyword_and, .span = .range(17, 19) },
        .{ .kind = .keyword_with, .span = .range(21, 24) },
    };

    var tokens = try tokenize(allocator, input);
    defer tokens.deinit(allocator);

    try std.testing.expectEqual(expected.len, tokens.len);
    for (0..tokens.len) |idx| {
        const actual = tokens.get(idx);
        try std.testing.expectEqual(expected[idx], actual);
    }
}

test "int/float parsing" {
    const allocator = std.testing.allocator;
    const input = "12345 0.12345 0x12345";
    const expected: []const Token = &.{
        .{ .kind = .int, .span = .range(0, 4) },
        .{ .kind = .float, .span = .range(6, 12) },
        .{ .kind = .int, .span = .range(14, 20) },
    };

    var tokens = try tokenize(allocator, input);
    defer tokens.deinit(allocator);

    try std.testing.expectEqual(expected.len, tokens.len);
    for (0..tokens.len) |idx| {
        const actual = tokens.get(idx);
        try std.testing.expectEqual(expected[idx], actual);
    }
}

test "simple expression parsing" {
    const allocator = std.testing.allocator;
    const input = "value := abcd + 123;";
    const expected: []const Token = &.{
        .{ .kind = .identifier, .span = .range(0, 4) },
        .{ .kind = .define_assign, .span = .range(6, 7) },
        .{ .kind = .identifier, .span = .range(9, 12) },
        .{ .kind = .plus, .span = .single(14) },
        .{ .kind = .int, .span = .range(16, 18) },
        .{ .kind = .semicolon, .span = .single(19) },
    };

    var tokens = try tokenize(allocator, input);
    defer tokens.deinit(allocator);

    try std.testing.expectEqual(expected.len, tokens.len);
    for (0..tokens.len) |idx| {
        const actual = tokens.get(idx);
        try std.testing.expectEqual(expected[idx], actual);
    }
}
