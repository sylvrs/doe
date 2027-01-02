const std = @import("std");
const Ast = @import("../parser/ast.zig").Ast;

// A big part of Semantic Analysis is figuring out, given an AST, which code is valid and which is invalid.
//
// In my mind, the best way to do this in a clean and modular way is via a pattern where each can travese the AST and sniff out problems
// Now, the question I have is: are there any instances where two may want access to the other's information? Is it enough to let it resolve what it needs itself?

pub const Analyzer = struct {};

pub fn analyze(ast: Ast) void {
    _ = ast;
}
