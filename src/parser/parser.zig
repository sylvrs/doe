const std = @import("std");
const Token = @import("../tokenizer/token.zig");

const ParserError = std.mem.Allocator.Error || error{
    InvalidToken,
};

const Ast = @import("ast.zig").Ast;

pub fn parse(tokens: []const Token) ParserError!Ast {
    _ = tokens;
    return error.InvalidToken;
}

test "parse simple number" {
    const actual = parse(&.{});

    try std.testing.expectError(error.InvalidToken, actual);
}
