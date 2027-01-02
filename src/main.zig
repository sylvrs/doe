const std = @import("std");
pub const tokenizer = @import("tokenizer/tokenizer.zig");
pub const parser = @import("parser/parser.zig");
pub const utils = @import("utils.zig");

const data =
    \\
    \\value := 123
    \\
;

pub fn main(init: std.process.Init) !void {
    var write_buf: [1024]u8 = @splat(0);
    const stderr: std.Io.File = .stderr();
    var writer = stderr.writer(init.io, &write_buf);

    const ally = init.arena.allocator();

    var tokens = try tokenizer.tokenize(ally, data);
    defer tokens.deinit(ally);

    var tree = try parser.parse(ally, tokens);
    defer tree.deinit(ally);
    for (0..tree.nodes.len) |idx| {
        try writer.interface.print("Node {d}: {any}\n", .{ idx, tree.nodes.get(idx) });
    }
    try writer.interface.flush();
}

comptime {
    std.testing.refAllDecls(@This());
}
