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

pub const TokenKind = enum {
    /// 123.45
    float,
    /// 123
    int,
    /// abcdef
    identifier,
    /// "test"
    string,
    /// 't'
    char,
    /// "const"
    keyword_const,
    /// "var"
    keyword_var,
    /// "fn"
    keyword_fn,
    /// "and"
    keyword_and,
    /// "or"
    keyword_or,
    /// "if"
    keyword_if,
    /// "else"
    keyword_else,
    /// "with"
    keyword_with,
    /// ':'
    colon,
    /// ';'
    semicolon,
    /// ':='
    define_assign,
    /// '=',
    assignment,
    /// '=='
    equal,
    /// '!='
    not_equal,
    /// '>'
    greater_than,
    /// '>='
    greater_than_equal,
    /// '<'
    less_than,
    /// '<='
    less_than_equal,
    /// '!'
    shabang,
    /// '.'
    dot,
    /// '-'
    minus,
    /// '-='
    minus_assign,
    /// '+'
    plus,
    /// '+='
    plus_assign,
    /// '/'
    divide,
    /// '/='
    divide_assign,
    /// '*'
    times,
    /// '*='
    times_assign,
    invalid,
};

pub const Token = struct { kind: TokenKind, span: Span };

pub const TokenList = std.MultiArrayList(Token);
