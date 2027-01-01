const std = @import("std");
const tokenizer = @import("../tokenizer/tokenizer.zig");
const Span = @import("../utils.zig").Span;

pub const NodeList = std.MultiArrayList(Node);

pub const Node = struct {
    main_token: u32,
    data: Data,

    pub const Index = enum(u32) { root = 0, _ };

    pub const Data = union(enum) {
        root: Span,
        define: Index,
        identifier,
        literal,
        binary: struct { left: Index, right: Index },
    };
};

pub const Ast = struct {
    tokens: tokenizer.TokenList.Slice,
    nodes: NodeList.Slice,
    extra_data: []const Node.Index,

    pub fn deinit(self: *Ast, ally: std.mem.Allocator) void {
        self.nodes.deinit(ally);
        ally.free(self.extra_data);
        self.* = undefined;
    }

    pub fn node(self: Ast, index: Node.Index) Node {
        return self.nodes.get(@backingInt(index));
    }

    pub fn items(self: Ast) []const Node.Index {
        const range = self.node(.root).data.root;
        return self.extra_data[range.start..range.end];
    }
};
