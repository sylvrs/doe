const std = @import("std");
const Span = @import("../utils.zig").Span;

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
