const std = @import("std");
const TokenKind = @import("token.zig").TokenKind;

pub const TokenResolutionTree = struct {
    // Our full token string to its enum equivalent (e.g., "==" -> `.equal`)
    const Entry = struct { []const u8, TokenKind };
    // The match that we find and how wide it is (for reading purposes)
    pub const Match = struct { kind: TokenKind, length: usize };

    const Node = struct {
        label: u8,
        kind: ?TokenKind = null,
        first_child: u32 = 0,
        next_sibling: u32 = 0,
    };

    nodes: []const Node,

    pub fn init(comptime entries: []const Entry) TokenResolutionTree {
        return comptime blk: {
            // So the idea of this is to try and get a rough estimate of our capacity based on how long our tokens are
            var capacity: usize = 1;
            for (entries) |entry| capacity += entry[0].len;
            @setEvalBranchQuota(10 * capacity * entries.len);

            var nodes: [capacity]Node = undefined;
            nodes[0] = .{ .label = 0 };
            var len: u32 = 1;
            for (entries) |entry| {
                const key, const kind = entry;
                if (key.len == 0) @compileError("empty token");
                var index: u32 = 0;
                for (key) |char| {
                    const child = findChild(nodes[0..len], index, char);
                    if (child != 0) {
                        index = child;
                        continue;
                    }
                    nodes[len] = .{ .label = char, .next_sibling = nodes[index].first_child };
                    nodes[index].first_child = len;
                    index = len;
                    len += 1;
                }
                if (nodes[index].kind != null) @compileError("duplicate token: " ++ key);
                nodes[index].kind = kind;
            }
            const final_nodes = nodes[0..len].*;
            break :blk .{ .nodes = &final_nodes };
        };
    }

    fn findChild(nodes: []const Node, parent: u32, ch: u8) u32 {
        var index = nodes[parent].first_child;
        while (index != 0 and nodes[index].label != ch) index = nodes[index].next_sibling;
        return index;
    }

    pub fn resolve(self: TokenResolutionTree, input: []const u8) ?Match {
        var index: u32 = 0;
        var best: ?Match = null;
        for (input, 1..) |ch, length| {
            index = findChild(self.nodes, index, ch);
            if (index == 0) break;
            if (self.nodes[index].kind) |kind| best = .{ .kind = kind, .length = length };
        }
        return best;
    }
};

test "resolution falls back to the last complete token" {
    const tree: TokenResolutionTree = .init(&.{
        .{ ":==", .equal },
        .{ ":", .colon },
    });
    try std.testing.expect(tree.resolve("") == null);
    try std.testing.expect(tree.resolve("?") == null);
    try std.testing.expectEqual(TokenKind.equal, tree.resolve(":==").?.kind);
    for ([_][]const u8{ ":", ":=", ":=?" }) |input| {
        const match = tree.resolve(input).?;
        try std.testing.expectEqual(TokenKind.colon, match.kind);
        try std.testing.expectEqual(1, match.length);
    }
}
