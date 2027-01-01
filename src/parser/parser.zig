const std = @import("std");
const tokenizer = @import("../tokenizer/tokenizer.zig");
const ast = @import("ast.zig");
pub const Ast = ast.Ast;
const Node = ast.Node;

// TODO: I'm still not really sure how I want to do diagnostics yet. Do we want to stop at a certain number of errors?
//
// I want something that is easily traversable, for sure. Moreover, for the user, it needs to be well-formatted
// rather than something plain or ugly.
//
// Unfortunately (Fortunately?), that also means building out somewhat of a term library to print and color those things.
// I don't want to lean on existing libraries as we kind of have a special case of printing out and highlighting syntax
pub fn parse(ally: std.mem.Allocator, tokens: tokenizer.TokenList.Slice) Parser.Error!Ast {
    if (tokens.len > std.math.maxInt(u32)) return error.InputTooLarge;
    var parser: Parser = .{ .ally = ally, .tokens = tokens };
    errdefer parser.nodes.deinit(ally);

    var extra_list: std.ArrayList(Node.Index) = .empty;
    defer extra_list.deinit(ally);

    // create our root node to build off of
    _ = try parser.add(0, .{ .root = .{ .start = 0, .end = 0 } });

    while (parser.current()) |_| {
        try extra_list.append(ally, try parser.statement());

        // TODO: I _really_ want to infer semi-colons like Go but that's a bit of extra legwork to get working
        // So for now, we're just going to stick with the good ole every-statement-ends-with-a-semicolon-bit
        if (parser.current()) |separator| {
            if (separator != .semicolon) return error.InvalidToken;
            _ = parser.advance();
        }
    }

    // Update our root with how many indices we have to traverse
    const root_idx = @backingInt(Node.Index.root);
    parser.nodes.items(.data)[root_idx].root.end = @intCast(extra_list.items.len);
    const extra_data = try extra_list.toOwnedSlice(ally);

    return .{ .tokens = tokens, .nodes = parser.nodes.slice(), .extra_data = extra_data };
}

const Parser = struct {
    pub const Error = std.mem.Allocator.Error || error{ InvalidToken, InputTooLarge };
    const Precedence = enum {
        lowest,
        additive,
        multiplicative,

        fn value(self: Precedence) usize {
            return @backingInt(self);
        }

        fn from(kind: tokenizer.TokenKind) Precedence {
            return switch (kind) {
                .plus, .minus => .additive,
                .times, .divide => .multiplicative,
                else => .lowest,
            };
        }
    };

    ally: std.mem.Allocator,
    tokens: tokenizer.TokenList.Slice,
    nodes: ast.NodeList = .empty,
    index: usize = 0,

    /// Adds a new node to our AST
    fn add(self: *Parser, token: u32, data: Node.Data) !Node.Index {
        const index: Node.Index = @fromBackingInt(@intCast(self.nodes.len));
        try self.nodes.append(self.ally, .{ .main_token = token, .data = data });
        return index;
    }

    /// Works like our `Span` from our Tokenizer... except it's for tokens
    fn current(self: *const Parser) ?tokenizer.TokenKind {
        if (self.index >= self.tokens.len) return null;
        return self.tokens.items(.kind)[self.index];
    }

    /// Same thing here where `peek` looks forward to see which tokens (if we have any) are available at a given offset
    fn peek(self: *const Parser, offset: usize) ?tokenizer.TokenKind {
        if (offset >= self.tokens.len - self.index) return null;
        return self.tokens.items(.kind)[self.index + offset];
    }

    fn advance(self: *Parser) u32 {
        defer self.index += 1;
        return @intCast(self.index);
    }

    fn statement(self: *Parser) Error!Node.Index {
        const current_token = self.current();
        const next_token = self.peek(1);

        // we're just going to force all of them to be implicit define+assigns right now
        if (current_token == .identifier and next_token == .define_assign) {
            const name = self.advance();
            _ = self.advance();
            return self.add(name, .{ .define = try self.expression(.lowest) });
        }

        return self.expression(.lowest);
    }

    fn expression(self: *Parser, parent: Precedence) Error!Node.Index {
        var left = try self.primary();
        while (self.current()) |kind| {
            const prec = Precedence.from(kind);

            // we're left associative in this household
            if (prec.value() <= parent.value()) break;

            const op = self.advance();
            const right = try self.expression(prec);
            left = try self.add(op, .{ .binary = .{ .left = left, .right = right } });
        }

        return left;
    }

    // TODO: Primary feels like a really poor name here but I can't think of what else to call this primitive-but-not-primitive token data
    fn primary(self: *Parser) Error!Node.Index {
        const current_token = self.current() orelse return error.InvalidToken;
        const data: Node.Data = switch (current_token) {
            .int, .float, .char, .string => .literal,
            .identifier => .identifier,
            else => return error.InvalidToken,
        };
        return self.add(self.advance(), data);
    }
};

test "empty script only has a root" {
    const ally = std.testing.allocator;
    var tokens = try tokenizer.tokenize(ally, "");
    defer tokens.deinit(ally);

    var tree = try parse(ally, tokens);
    defer tree.deinit(ally);
    try std.testing.expectEqual(1, tree.nodes.len);
    try std.testing.expectEqual(0, tree.items().len);
}

test "simple statement and expression parsing" {
    const ally = std.testing.allocator;
    var tokens = try tokenizer.tokenize(ally,
        \\value := 123;
        \\value - 2 - 3 * 4;
    );
    defer tokens.deinit(ally);

    var tree = try parse(ally, tokens);
    defer tree.deinit(ally);

    const items = tree.items();
    try std.testing.expectEqual(2, items.len);

    // define statement
    const first_actual = tree.node(items[0]);
    const value = tree.node(first_actual.data.define);

    try std.testing.expectEqual(.literal, value.data);

    // simple expression statement
    const second_actual = tree.node(items[1]);
    const left = tree.node(second_actual.data.binary.left);
    const right = tree.node(second_actual.data.binary.right);

    const expected_ops: []const tokenizer.TokenKind = &.{ .minus, .minus, .times };

    try std.testing.expectEqualSlices(tokenizer.TokenKind, expected_ops, &.{
        tree.tokens.get(second_actual.main_token).kind,
        tree.tokens.get(left.main_token).kind,
        tree.tokens.get(right.main_token).kind,
    });

    // make sure we are properly identifying part of our expr as an identifier
    try std.testing.expect(tree.node(left.data.binary.left).data == .identifier);
}

test "reject missing operands and missing separators" {
    const ally = std.testing.allocator;
    const inputs = [_][]const u8{
        "value :=",
        "1 + ;",
        "1 2",
        "value :=",
    };

    for (inputs) |input| {
        var tokens = try tokenizer.tokenize(ally, input);
        defer tokens.deinit(ally);
        try std.testing.expectError(error.InvalidToken, parse(ally, tokens));
    }
}
