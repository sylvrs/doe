const std = @import("std");
pub const tokenizer = @import("tokenizer/tokenizer.zig");
pub const parser = @import("parser/parser.zig");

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

    for (0..tokens.len) |idx| {
        const token = tokens.get(idx);
        try writer.interface.print("Token {d}: {{ .kind = {}, .span = {} }}\n", .{ idx, token.kind, token.span });
    }

    try writer.interface.flush();
}

comptime {
    std.testing.refAllDecls(@This());
}
