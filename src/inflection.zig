//! A module offering a collection of functions for inflection of strings
//! containing identifiers.

const std = @import("std");
const ascii = std.ascii;

/// An enumeration containing the supported inflection cases.
pub const InflectionCase = enum {
    /// `snake_case`
    snake,
    /// `PascalCase`
    pascal,
    /// `camelCase`
    camel,
    /// `UPCASE_CASE`
    upcase,
    /// `kebab-case`
    kebab,
    /// `Capital_Case`
    capital,

    /// The case of Zig types.
    pub const zig_type: InflectionCase = .pascal;
    /// The case of Zig functions.
    pub const zig_function: InflectionCase = .camel;
    /// The case of Zig variables.
    pub const zig_variable: InflectionCase = .snake;
    /// The case of Zig modules.
    pub const zig_module: InflectionCase = .snake;
};

/// The possible set of errors when attempting to get the length of
/// an identifier in another case.
pub const LengthError = error{
    /// The identifier is invalid.
    InvalidIdentifier,
};

/// Returns the number of characters in the identifier if it were in
/// the given case.
pub fn getCaseLength(case: InflectionCase, identifier: []const u8) LengthError!usize {
    return switch (case) {
        .snake => getSnakeCaseLength(identifier),
        .pascal => getPascalCaseLength(identifier),
        .camel => getCamelCaseLength(identifier),
        .upcase => getUpcaseCaseLength(identifier),
        .kebab => getKebabCaseLength(identifier),
        .capital => getCapitalCaseLength(identifier),
    };
}

test getCaseLength {
    try std.testing.expectEqual(8, try getCaseLength(.snake, "Foo1Bar"));
    try std.testing.expectEqual(7, try getCaseLength(.pascal, "foo1-bar"));
    try std.testing.expectEqual(7, try getCaseLength(.camel, "FOO1_BAR"));
    try std.testing.expectEqual(8, try getCaseLength(.upcase, "foo1-bar"));
    try std.testing.expectEqual(8, try getCaseLength(.kebab, "foo1Bar"));
    try std.testing.expectEqual(8, try getCaseLength(.capital, "Foo1_Bar"));
}

/// The possible set of errors when attempting to convert the case of
/// an identifier.
pub const ToCaseBufferError = error{
    /// The identifier is invalid.
    InvalidIdentifier,
    /// The buffer is not large enough.
    Overflow,
};

/// Converts an identifier to the given case, using the provided
/// buffer to write the result to, while returning the actual number
/// of elements written to.
pub fn toCaseBuffer(case: InflectionCase, identifier: []const u8, buffer: []u8) ToCaseBufferError!usize {
    return switch (case) {
        .snake => toSnakeCaseBuffer(identifier, buffer),
        .pascal => toPascalCaseBuffer(identifier, buffer),
        .camel => toCamelCaseBuffer(identifier, buffer),
        .upcase => toUpcaseCaseBuffer(identifier, buffer),
        .kebab => toKebabCaseBuffer(identifier, buffer),
        .capital => toCapitalCaseBuffer(identifier, buffer),
    };
}

test toCaseBuffer {
    var buffer: [16]u8 = undefined;

    var written = try toCaseBuffer(.snake, "Foo1Bar", &buffer);
    try std.testing.expectEqualStrings("foo1_bar", buffer[0..written]);

    written = try toCaseBuffer(.pascal, "foo1-bar", &buffer);
    try std.testing.expectEqualStrings("Foo1Bar", buffer[0..written]);

    written = try toCaseBuffer(.camel, "FOO1_BAR", &buffer);
    try std.testing.expectEqualStrings("foo1Bar", buffer[0..written]);

    written = try toCaseBuffer(.upcase, "foo1-bar", &buffer);
    try std.testing.expectEqualStrings("FOO1_BAR", buffer[0..written]);

    written = try toCaseBuffer(.kebab, "foo1Bar", &buffer);
    try std.testing.expectEqualStrings("foo1-bar", buffer[0..written]);

    written = try toCaseBuffer(.capital, "Foo1_Bar", &buffer);
    try std.testing.expectEqualStrings("Foo1_Bar", buffer[0..written]);
}

/// The possible set of errors when attempting to change case while
/// allocating the resulting identifier.
pub const ToCaseAllocError = error{
    /// The identifier is invalid.
    InvalidIdentifier,
    /// The allocator is out of memory.
    OutOfMemory,
};

/// Converts an identifier to the given case, returning a newly
/// allocated string.
pub fn toCaseAlloc(allocator: std.mem.Allocator, case: InflectionCase, identifier: []const u8) ToCaseAllocError![]u8 {
    const buffer = try allocator.alloc(u8, try getCaseLength(case, identifier));
    errdefer allocator.free(buffer);

    const written = toCaseBuffer(case, identifier, buffer) catch |err| switch (err) {
        ToCaseBufferError.Overflow => unreachable,
        else => |e| return e,
    };
    std.debug.assert(written == buffer.len);

    return buffer;
}

test toCaseAlloc {
    {
        const result = try toCaseAlloc(std.testing.allocator, .snake, "Foo1Bar");
        defer std.testing.allocator.free(result);
        try std.testing.expectEqualStrings("foo1_bar", result);
    }

    {
        const result = try toCaseAlloc(std.testing.allocator, .pascal, "foo1-bar");
        defer std.testing.allocator.free(result);
        try std.testing.expectEqualStrings("Foo1Bar", result);
    }

    {
        const result = try toCaseAlloc(std.testing.allocator, .camel, "FOO1_BAR");
        defer std.testing.allocator.free(result);
        try std.testing.expectEqualStrings("foo1Bar", result);
    }

    {
        const result = try toCaseAlloc(std.testing.allocator, .upcase, "foo1-bar");
        defer std.testing.allocator.free(result);
        try std.testing.expectEqualStrings("FOO1_BAR", result);
    }

    {
        const result = try toCaseAlloc(std.testing.allocator, .kebab, "foo1Bar");
        defer std.testing.allocator.free(result);
        try std.testing.expectEqualStrings("foo1-bar", result);
    }

    {
        const result = try toCaseAlloc(std.testing.allocator, .capital, "Foo1_Bar");
        defer std.testing.allocator.free(result);
        try std.testing.expectEqualStrings("Foo1_Bar", result);
    }
}

/// Converts an identifier to the given case, returning a newly
/// allocated string.
pub fn toCaseAllocZ(allocator: std.mem.Allocator, case: InflectionCase, identifier: []const u8) ToCaseAllocError![:0]u8 {
    const buffer = try allocator.allocSentinel(u8, try getCaseLength(case, identifier), 0);
    errdefer allocator.free(buffer);

    const written = toCaseBuffer(case, identifier, buffer) catch |err| switch (err) {
        ToCaseBufferError.Overflow => unreachable,
        else => |e| return e,
    };
    std.debug.assert(written == buffer.len);

    return buffer;
}

test toCaseAllocZ {
    {
        const result = try toCaseAlloc(std.testing.allocator, .snake, "Foo1Bar");
        defer std.testing.allocator.free(result);
        try std.testing.expectEqualStrings("foo1_bar", result);
    }

    {
        const result = try toCaseAlloc(std.testing.allocator, .pascal, "foo1-bar");
        defer std.testing.allocator.free(result);
        try std.testing.expectEqualStrings("Foo1Bar", result);
    }

    {
        const result = try toCaseAlloc(std.testing.allocator, .camel, "FOO1_BAR");
        defer std.testing.allocator.free(result);
        try std.testing.expectEqualStrings("foo1Bar", result);
    }

    {
        const result = try toCaseAlloc(std.testing.allocator, .upcase, "foo1-bar");
        defer std.testing.allocator.free(result);
        try std.testing.expectEqualStrings("FOO1_BAR", result);
    }

    {
        const result = try toCaseAlloc(std.testing.allocator, .kebab, "foo1Bar");
        defer std.testing.allocator.free(result);
        try std.testing.expectEqualStrings("foo1-bar", result);
    }

    {
        const result = try toCaseAlloc(std.testing.allocator, .capital, "Foo1_Bar");
        defer std.testing.allocator.free(result);
        try std.testing.expectEqualStrings("Foo1_Bar", result);
    }
}

/// Converts an identifier to the given case at compile-time,
/// returning a constant string.
pub fn toCase(comptime case: InflectionCase, comptime identifier: []const u8) return_type: {
    const length = getCaseLength(case, identifier) catch @compileError("invalid identifier: " ++ identifier);
    break :return_type *const [length:0]u8;
} {
    const static = struct {
        const length = getCaseLength(case, identifier) catch unreachable;
        const inflected: [length:0]u8 = make_inflected: {
            var buffer: [length:0]u8 = undefined;
            _ = toCaseBuffer(case, identifier, &buffer) catch unreachable;
            break :make_inflected buffer;
        };
    };

    return &static.inflected;
}

test toCase {
    try std.testing.expectEqualStrings("foo1_bar", comptime toCase(.snake, "Foo1Bar"));
    try std.testing.expectEqualStrings("Foo1Bar", comptime toCase(.pascal, "foo1-bar"));
    try std.testing.expectEqualStrings("foo1Bar", comptime toCase(.camel, "FOO1_BAR"));
    try std.testing.expectEqualStrings("FOO1_BAR", comptime toCase(.upcase, "foo1-bar"));
    try std.testing.expectEqualStrings("foo1-bar", comptime toCase(.kebab, "foo1Bar"));
    try std.testing.expectEqualStrings("Foo1_Bar", comptime toCase(.capital, "Foo1_Bar"));
}

fn getSnakeCaseLength(identifier: []const u8) !usize {
    return computeLength(identifier, .delimited);
}

test getSnakeCaseLength {
    for ([_][]const u8{
        "foo1_bar",
        "FOO1_BAR",
        "foo1-bar",
        "foo1__bar",
        "Foo1Bar",
        "FOO1Bar",
        "FOO1_BAR",
    }) |identifier| {
        try std.testing.expectEqual(8, try getSnakeCaseLength(identifier));
    }
}

fn toSnakeCaseBuffer(identifier: []const u8, buffer: []u8) !usize {
    var it: SegmentIterator = try .init(identifier);

    var offset: usize = 0;
    var maybe_segment = try it.next();
    while (maybe_segment) |segment| {
        for (segment, 0..) |char, i| {
            if (offset + i >= buffer.len) {
                return error.Overflow;
            }

            buffer[offset + i] = ascii.toLower(char);
        }

        offset += segment.len;
        maybe_segment = try it.next();
        if (maybe_segment != null) {
            if (offset >= buffer.len) {
                return error.Overflow;
            }

            buffer[offset] = '_';
            offset += 1;
        }
    }

    return offset;
}

test toSnakeCaseBuffer {
    for ([_][]const u8{
        "foo1_bar",
        "FOO1_BAR",
        "foo1-bar",
        "foo1__bar",
        "Foo1Bar",
        "FOO1Bar",
        "FOO1_BAR",
    }) |identifier| {
        const buffer = try std.testing.allocator.alloc(u8, try getSnakeCaseLength(identifier));
        defer std.testing.allocator.free(buffer);

        try std.testing.expectEqual(8, try toSnakeCaseBuffer(identifier, buffer));
        try std.testing.expectEqualStrings("foo1_bar", buffer);
    }
}

fn getPascalCaseLength(identifier: []const u8) !usize {
    return computeLength(identifier, .undelimited);
}

test getPascalCaseLength {
    for ([_][]const u8{
        "foo1_bar",
        "FOO1_BAR",
        "foo1-bar",
        "foo1__bar",
        "Foo1Bar",
        "FOO1Bar",
        "FOO1_BAR",
    }) |identifier| {
        try std.testing.expectEqual(7, try getPascalCaseLength(identifier));
    }
}

fn toPascalCaseBuffer(identifier: []const u8, buffer: []u8) !usize {
    var it: SegmentIterator = try .init(identifier);

    var offset: usize = 0;
    var maybe_segment = try it.next();
    while (maybe_segment) |segment| : (maybe_segment = try it.next()) {
        for (segment, 0..) |char, i| {
            if (offset + i >= buffer.len) {
                return error.Overflow;
            }

            buffer[offset + i] = if (i == 0)
                ascii.toUpper(char)
            else
                ascii.toLower(char);
        }

        offset += segment.len;
    }

    return offset;
}

test toPascalCaseBuffer {
    for ([_][]const u8{
        "foo1_bar",
        "FOO1_BAR",
        "foo1-bar",
        "foo1__bar",
        "Foo1Bar",
        "FOO1Bar",
        "FOO1_BAR",
    }) |identifier| {
        const buffer = try std.testing.allocator.alloc(u8, try getPascalCaseLength(identifier));
        defer std.testing.allocator.free(buffer);

        try std.testing.expectEqual(7, try toPascalCaseBuffer(identifier, buffer));
        try std.testing.expectEqualStrings("Foo1Bar", buffer);
    }
}

fn getCamelCaseLength(identifier: []const u8) !usize {
    return computeLength(identifier, .undelimited);
}

test getCamelCaseLength {
    for ([_][]const u8{
        "foo1_bar",
        "FOO1_BAR",
        "foo1-bar",
        "foo1__bar",
        "Foo1Bar",
        "FOO1Bar",
        "FOO1_BAR",
    }) |identifier| {
        try std.testing.expectEqual(7, try getCamelCaseLength(identifier));
    }
}

fn toCamelCaseBuffer(identifier: []const u8, buffer: []u8) !usize {
    var it: SegmentIterator = try .init(identifier);

    var offset: usize = 0;
    var maybe_segment = try it.next();
    var first_segment: bool = true;
    while (maybe_segment) |segment| : (maybe_segment = try it.next()) {
        for (segment, 0..) |char, i| {
            if (offset + i >= buffer.len) {
                return error.Overflow;
            }

            buffer[offset + i] = if (!first_segment and i == 0)
                ascii.toUpper(char)
            else
                ascii.toLower(char);

            first_segment = false;
        }

        offset += segment.len;
    }

    return offset;
}

test toCamelCaseBuffer {
    for ([_][]const u8{
        "foo1_bar",
        "FOO1_BAR",
        "foo1-bar",
        "foo1__bar",
        "Foo1Bar",
        "FOO1Bar",
        "FOO1_BAR",
    }) |identifier| {
        const buffer = try std.testing.allocator.alloc(u8, try getCamelCaseLength(identifier));
        defer std.testing.allocator.free(buffer);

        try std.testing.expectEqual(7, try toCamelCaseBuffer(identifier, buffer));
        try std.testing.expectEqualStrings("foo1Bar", buffer);
    }
}

fn getUpcaseCaseLength(identifier: []const u8) !usize {
    return computeLength(identifier, .delimited);
}

test getUpcaseCaseLength {
    for ([_][]const u8{
        "foo1_bar",
        "FOO1_BAR",
        "foo1-bar",
        "foo1__bar",
        "Foo1Bar",
        "FOO1Bar",
        "FOO1_BAR",
    }) |identifier| {
        try std.testing.expectEqual(8, try getUpcaseCaseLength(identifier));
    }
}

fn toUpcaseCaseBuffer(identifier: []const u8, buffer: []u8) !usize {
    var it: SegmentIterator = try .init(identifier);

    var offset: usize = 0;
    var maybe_segment = try it.next();
    while (maybe_segment) |segment| {
        for (segment, 0..) |char, i| {
            if (offset + i >= buffer.len) {
                return error.Overflow;
            }

            buffer[offset + i] = ascii.toUpper(char);
        }

        offset += segment.len;
        maybe_segment = try it.next();
        if (maybe_segment != null) {
            if (offset >= buffer.len) {
                return error.Overflow;
            }

            buffer[offset] = '_';
            offset += 1;
        }
    }

    return offset;
}

test toUpcaseCaseBuffer {
    for ([_][]const u8{
        "foo1_bar",
        "FOO1_BAR",
        "foo1-bar",
        "foo1__bar",
        "Foo1Bar",
        "FOO1Bar",
        "FOO1_BAR",
    }) |identifier| {
        const buffer = try std.testing.allocator.alloc(u8, try getSnakeCaseLength(identifier));
        defer std.testing.allocator.free(buffer);

        try std.testing.expectEqual(8, try toSnakeCaseBuffer(identifier, buffer));
        try std.testing.expectEqualStrings("foo1_bar", buffer);
    }
}

fn getKebabCaseLength(identifier: []const u8) !usize {
    return computeLength(identifier, .delimited);
}

test getKebabCaseLength {
    for ([_][]const u8{
        "foo1_bar",
        "FOO1_BAR",
        "foo1-bar",
        "foo1__bar",
        "Foo1Bar",
        "FOO1Bar",
        "FOO1_BAR",
    }) |identifier| {
        try std.testing.expectEqual(8, try getKebabCaseLength(identifier));
    }
}

fn toKebabCaseBuffer(identifier: []const u8, buffer: []u8) !usize {
    var it: SegmentIterator = try .init(identifier);

    var offset: usize = 0;
    var maybe_segment = try it.next();
    while (maybe_segment) |segment| {
        for (segment, 0..) |char, i| {
            if (offset + i >= buffer.len) {
                return error.Overflow;
            }

            buffer[offset + i] = ascii.toLower(char);
        }

        offset += segment.len;
        maybe_segment = try it.next();
        if (maybe_segment != null) {
            if (offset >= buffer.len) {
                return error.Overflow;
            }

            buffer[offset] = '-';
            offset += 1;
        }
    }

    return offset;
}

test toKebabCaseBuffer {
    for ([_][]const u8{
        "foo1_bar",
        "FOO1_BAR",
        "foo1-bar",
        "foo1__bar",
        "Foo1Bar",
        "FOO1Bar",
        "FOO1_BAR",
    }) |identifier| {
        const buffer = try std.testing.allocator.alloc(u8, try getSnakeCaseLength(identifier));
        defer std.testing.allocator.free(buffer);

        try std.testing.expectEqual(8, try toKebabCaseBuffer(identifier, buffer));
        try std.testing.expectEqualStrings("foo1-bar", buffer);
    }
}

fn getCapitalCaseLength(identifier: []const u8) !usize {
    return computeLength(identifier, .delimited);
}

test getCapitalCaseLength {
    for ([_][]const u8{
        "foo1_bar",
        "FOO1_BAR",
        "foo1-bar",
        "foo1__bar",
        "Foo1Bar",
        "FOO1Bar",
        "FOO1_BAR",
    }) |identifier| {
        try std.testing.expectEqual(8, try getCapitalCaseLength(identifier));
    }
}

fn toCapitalCaseBuffer(identifier: []const u8, buffer: []u8) !usize {
    var it: SegmentIterator = try .init(identifier);

    var offset: usize = 0;
    var maybe_segment = try it.next();
    while (maybe_segment) |segment| {
        for (segment, 0..) |char, i| {
            if (offset + i >= buffer.len) {
                return error.Overflow;
            }

            buffer[offset + i] = if (i == 0)
                ascii.toUpper(char)
            else
                ascii.toLower(char);
        }

        offset += segment.len;
        maybe_segment = try it.next();
        if (maybe_segment != null) {
            if (offset >= buffer.len) {
                return error.Overflow;
            }

            buffer[offset] = '_';
            offset += 1;
        }
    }

    return offset;
}

test toCapitalCaseBuffer {
    for ([_][]const u8{
        "foo1_bar",
        "FOO1_BAR",
        "foo1-bar",
        "foo1__bar",
        "Foo1Bar",
        "FOO1Bar",
        "FOO1_BAR",
    }) |identifier| {
        const buffer = try std.testing.allocator.alloc(u8, try getCapitalCaseLength(identifier));
        defer std.testing.allocator.free(buffer);

        try std.testing.expectEqual(8, try toCapitalCaseBuffer(identifier, buffer));
        try std.testing.expectEqualStrings("Foo1_Bar", buffer);
    }
}

const ComputeLengthMode = enum {
    delimited,
    undelimited,
};

fn computeLength(identifier: []const u8, mode: ComputeLengthMode) !usize {
    var num_chars: usize = 0;
    var num_segments: usize = 0;

    var it: SegmentIterator = try .init(identifier);
    while (try it.next()) |segment| {
        num_chars += segment.len;
        num_segments += 1;
    }

    return num_chars + switch (mode) {
        .delimited => num_segments - 1,
        .undelimited => 0,
    };
}

const SegmentIterator = struct {
    const Error = error{
        InvalidIdentifier,
    };

    identifier: []const u8,
    offset: usize = 0,

    pub fn init(identifier: []const u8) Error!SegmentIterator {
        if (identifier.len <= 0) {
            return Error.InvalidIdentifier;
        }

        if (!ascii.isAlphabetic(identifier[0])) {
            return Error.InvalidIdentifier;
        }

        return .{ .identifier = identifier };
    }

    pub fn next(it: *SegmentIterator) Error!?[]const u8 {
        var char = try it.advance() orelse return null;

        while (char == '-' or char == '_') {
            char = try it.advance() orelse return null;
        }

        const start = it.offset - 1;

        if (ascii.isLower(char)) {
            char = try it.advance() orelse return it.identifier[start..];
            while (char != '_' and char != '-' and !ascii.isUpper(char)) {
                char = try it.advance() orelse return it.identifier[start..];
            }

            if (ascii.isUpper(char)) {
                it.rewind();
            }

            const end = it.offset - switch (char) {
                '-', '_' => @as(usize, 1),
                else => @as(usize, 0),
            };

            return it.identifier[start..end];
        }

        if (ascii.isUpper(char)) {
            char = try it.advance() orelse return it.identifier[start..];
            const upper_mode = ascii.isUpper(char);

            while (char != '_' and char != '-') {
                if (upper_mode and ascii.isLower(char)) {
                    it.rewind();
                    it.rewind();
                    break;
                }

                if (!upper_mode and ascii.isUpper(char)) {
                    it.rewind();
                    break;
                }

                char = try it.advance() orelse return it.identifier[start..];
            }

            const end = it.offset - switch (char) {
                '-', '_' => @as(usize, 1),
                else => @as(usize, 0),
            };

            return it.identifier[start..end];
        }

        return Error.InvalidIdentifier;
    }

    fn peek(it: SegmentIterator) ?u8 {
        return if (it.offset < it.identifier.len)
            it.identifier[it.offset]
        else
            null;
    }

    fn advance(it: *SegmentIterator) Error!?u8 {
        if (it.peek()) |char| {
            it.offset += 1;

            if (char != '_' and char != '-' and !ascii.isAlphanumeric(char)) {
                return Error.InvalidIdentifier;
            }

            return char;
        }

        return null;
    }

    fn rewind(it: *SegmentIterator) void {
        if (it.offset > 0) {
            it.offset -= 1;
        }
    }
};

test SegmentIterator {
    {
        var it: SegmentIterator = try .init("foo1_bar");
        try std.testing.expectEqualStrings("foo1", (try it.next()).?);
        try std.testing.expectEqualStrings("bar", (try it.next()).?);
        try std.testing.expectEqual(null, (try it.next()));
    }

    {
        var it: SegmentIterator = try .init("Foo1Bar");
        try std.testing.expectEqualStrings("Foo1", (try it.next()).?);
        try std.testing.expectEqualStrings("Bar", (try it.next()).?);
        try std.testing.expectEqual(null, (try it.next()));
    }

    {
        var it: SegmentIterator = try .init("foo1Bar");
        try std.testing.expectEqualStrings("foo1", (try it.next()).?);
        try std.testing.expectEqualStrings("Bar", (try it.next()).?);
        try std.testing.expectEqual(null, (try it.next()));
    }

    {
        var it: SegmentIterator = try .init("FOO1_BAR");
        try std.testing.expectEqualStrings("FOO1", (try it.next()).?);
        try std.testing.expectEqualStrings("BAR", (try it.next()).?);
        try std.testing.expectEqual(null, (try it.next()));
    }

    {
        var it: SegmentIterator = try .init("foo1-bar");
        try std.testing.expectEqualStrings("foo1", (try it.next()).?);
        try std.testing.expectEqualStrings("bar", (try it.next()).?);
        try std.testing.expectEqual(null, (try it.next()));
    }

    {
        var it: SegmentIterator = try .init("Foo1_Bar");
        try std.testing.expectEqualStrings("Foo1", (try it.next()).?);
        try std.testing.expectEqualStrings("Bar", (try it.next()).?);
        try std.testing.expectEqual(null, (try it.next()));
    }

    {
        var it: SegmentIterator = try .init("FOO1Bar");
        try std.testing.expectEqualStrings("FOO1", (try it.next()).?);
        try std.testing.expectEqualStrings("Bar", (try it.next()).?);
        try std.testing.expectEqual(null, (try it.next()));
    }
}
