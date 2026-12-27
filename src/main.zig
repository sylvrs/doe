const std = @import("std");

const name = "Em";

pub fn main(init: std.process.Init) !void {
    var write_buf: [256]u8 = undefined;
    const stderr: std.Io.File = .stderr();
    var writer = stderr.writer(init.io, &write_buf);

    try writer.interface.print("Hello, {s}\n", .{name});
    try writer.flush();
}
