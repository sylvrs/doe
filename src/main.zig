const std = @import("std");

pub fn main(init: std.process.Init) !void {
    var write_buf: [1024]u8 = @splat(0);
    const stderr: std.Io.File = .stderr();
    var writer = stderr.writer(init.io, &write_buf);

    try writer.interface.writeAll("Enter your name: ");
    try writer.interface.flush();

    var read_buf: [1024]u8 = @splat(0);
    const stdin: std.Io.File = .stdin();
    var reader = stdin.reader(init.io, &read_buf);
    const input = try reader.interface.takeDelimiterExclusive('\n');

    const name = std.mem.trim(u8, input, "\r");

    try writer.interface.print("Hello, {s}\n", .{name});
    try writer.flush();
}
