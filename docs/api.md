
# Documentation

Namespaces: [ansi](#ansi) | [compress](#compress) | [core](#core) | [coro](#coro) | [crypto](#crypto) | [ext](#ext) | [fs](#fs) | [gc](#gc) | [html](#html) | [http](#http) | [io](#io) | [json](#json) | [log](#log) | [markdown](#markdown) | [math](#math) | [mem](#mem) | [net](#net) | [random](#random) | [regex](#regex) | [signal](#signal) | [sync](#sync) | [template](#template) | [thread](#thread) | [time](#time) | [url](#url) | [validate](#validate)

---

# ansi

## Functions for 'ansi'

```js
// Returns whether standard output shows ANSI escape codes as colors.
+ fn supported() bool
// Returns whether the console output expects UTF-8.
+ fn utf8_supported() bool
```

# compress

## Aliases for 'compress'

```js
// The compression level used when none is given, a balance of speed and size.
+ value COMPRESS_DEFAULT_LEVEL (6)
// Default Zstandard compression level used when none is given.
+ value ZSTD_DEFAULT_LEVEL (3)
```

## Enums for 'compress'

```js
// A compressed data format.
+ enum Format { deflate, zlib, gzip, zstd }
```

## Functions for 'compress'

```js
// Returns the Adler-32 checksum (as in zlib) of `data`.
+ fn adler32(data: local &[u8], adler: u32 (1)) u32
// Returns `data` compressed into `format` at `level` (0 stores, 1 is fastest, 9 is smallest).
+ fn compress(data: local &[u8], format: Format, level: ?uint (null)) String
// Writes `data` compressed into `format` at `level` to `out` and returns the bytes written.
+ fn compress_into(data: local &[u8], format: Format, out: Writer, level: ?uint (null)) uint !io:IoError
// Returns the CRC-32 (IEEE 802.3, as in gzip, zip and PNG) of `data`.
+ fn crc32(data: local &[u8], crc: u32 (0)) u32
+ fn decompress(data: local &[u8], format: Format, max_size: uint (0)) String !CompressError
// Writes the decompressed contents of `data` to `out` and returns the bytes written.
+ fn decompress_into(data: local &[u8], format: Format, out: Writer, max_size: uint (0)) uint !CompressError
// Returns `data` compressed as raw DEFLATE; see `compress`.
+ fn deflate(data: local &[u8], level: uint (COMPRESS_DEFAULT_LEVEL)) String
// Writes `data` compressed as raw DEFLATE to `out`; see `compress_into`.
+ fn deflate_into(data: local &[u8], out: Writer, level: uint (COMPRESS_DEFAULT_LEVEL)) uint !io:IoError
// Returns the decompressed contents of gzip `data`.
+ fn gunzip(data: local &[u8], max_size: uint (0)) String !CompressError
// Writes the decompressed contents of gzip `data` to `out`; see `decompress_into`.
+ fn gunzip_into(data: local &[u8], out: Writer, max_size: uint (0)) uint !CompressError
// Returns `data` compressed in the gzip format; see `compress`.
+ fn gzip(data: local &[u8], level: uint (COMPRESS_DEFAULT_LEVEL)) String
// Writes `data` compressed in the gzip format to `out`; see `compress_into`.
+ fn gzip_into(data: local &[u8], out: Writer, level: uint (COMPRESS_DEFAULT_LEVEL)) uint !io:IoError
// Returns the decompressed contents of raw DEFLATE `data`.
+ fn inflate(data: local &[u8], max_size: uint (0)) String !CompressError
// Writes the decompressed contents of raw DEFLATE `data` to `out`; see `decompress_into`.
+ fn inflate_into(data: local &[u8], out: Writer, max_size: uint (0)) uint !CompressError
// Returns the decompressed contents of zlib `data`.
+ fn unzlib(data: local &[u8], max_size: uint (0)) String !CompressError
// Writes the decompressed contents of zlib `data` to `out`; see `decompress_into`.
+ fn unzlib_into(data: local &[u8], out: Writer, max_size: uint (0)) uint !CompressError
// Returns the decompressed contents of Zstandard (RFC 8878) `data`.
+ fn unzstd(data: local &[u8], max_size: uint (0)) String !CompressError
// Writes the decompressed contents of Zstandard (RFC 8878) `data` to `out` and returns the bytes written.
+ fn unzstd_into(data: local &[u8], out: Writer, max_size: uint (0)) uint !CompressError
// Returns `data` compressed in the zlib format; see `compress`.
+ fn zlib(data: local &[u8], level: uint (COMPRESS_DEFAULT_LEVEL)) String
// Writes `data` compressed in the zlib format to `out`; see `compress_into`.
+ fn zlib_into(data: local &[u8], out: Writer, level: uint (COMPRESS_DEFAULT_LEVEL)) uint !io:IoError
// Returns `data` compressed in the Zstandard (RFC 8878) format at `level` (0 stores, 1 is fastest, 9 is smallest).
+ fn zstd(data: local &[u8], level: uint (ZSTD_DEFAULT_LEVEL)) String
// Writes `data` compressed in the Zstandard (RFC 8878) format at `level` to `out` and returns the bytes written.
+ fn zstd_into(data: local &[u8], out: Writer, level: uint (ZSTD_DEFAULT_LEVEL)) uint !io:IoError
```

## Classes for 'compress'

```js
// Thrown when decompressing DEFLATE, zlib, gzip or zstd data fails.
+ union CompressError {
    invalid_input
    checksum
    truncated
    too_large
    io(IoError) $auto

    + fn to_string() String
}
```

```js
// An `io.Writer` that compresses what is written to it and passes the result to `out`.
+ class Compressor is Writer, Closer {
    // Compresses the remaining input and writes the final block and trailer to `out`.
    + fn close() void !io:IoError
    // Returns a compressor writing `format` data to `out` at `level` (0 stores, 9 is smallest).
    + static fn new(out: Writer, format: Format, level: ?uint (null)) Compressor
    // Resets the compressor to write a new stream to `out`, reusing its internal buffers.
    + fn reset(out: Writer) void
    // Compresses `data` and returns its length, the number of input bytes accepted.
    + fn write(data: local &[u8]) uint !io:IoError
}
```

```js
// An `io.Reader` that decompresses a `format` stream read from `source`.
+ class Decompressor is Reader {
    // Returns the number of compressed bytes decoded so far.
    + fn consumed() uint
    // Returns a decompressor reading `format` data from `source`.
    + static fn new(source: Reader, format: Format) Decompressor
    // Fills `buf` with decompressed bytes and returns how many were written; 0 means the end.
    + fn read(buf: local mut &[u8]) uint !io:IoError
    // Resets the decompressor to read a new stream from `source`, reusing its internal buffers.
    + fn reset(source: Reader) void
}
```

# core

## Aliases for 'core'

```js
// The exit code `exec` returns when it cannot run the shell or collect its status.
+ value EXEC_FAILED (-1)
// The buffer size the `_in` float formatters require: the longest text any of them writes is 40 bytes, so 64 leaves room to spare.
+ value FLOAT_TEXT_SIZE (64)
// The buffer size `to_base_in` requires: a sign plus 64 binary digits.
+ value INT_TEXT_SIZE (65)
```

## Enums for 'core'

```js
// A CPU feature that `cpu_has` checks at run time, for code with a `$target_` variant.
+ enum CpuFeature { ssse3, sse41, avx2, avx512bw, pclmul }
// How `Process.start` connects one standard stream of a child.
+ enum Stdio { inherit, pipe, discard }
```

## Functions for 'core'

```js
// Writes `Warning: msg @ file:line` to stderr without allocating.
+ fn cleanup_warning(msg: String, file: String, line: uint) void
// Returns a deep copy of `value`, the same copy `clone value` makes.
+ fn clone_value(value: $T) T
// Returns the number of physical CPU cores; at least 1.
+ fn cpu_core_count() uint
// Returns whether the CPU this program runs on has `feature`.
+ fn cpu_has(feature: CpuFeature) bool
// Returns the number of logical CPUs (hardware threads) this process may run on; at least 1.
+ fn cpu_thread_count() uint
// Returns every environment variable of this process as a new map from name to value.
+ fn env_vars() Map[String]
// Runs `cmd` through the shell and returns its exit code and captured output.
+ fn exec(cmd: String, print_output: bool (false), capture_stderr: bool (true)) (i32, String)
// Ends the process with exit code `code`.
+ fn exit(code: i32) void
// Immediately terminates the process with exit code `code` without running exit hooks, C destructors, or thread teardown (`_exit`).
+ fn exit_fast(code: i32) void
// Formats floating-point `value` using format specifier `spec` (e.g. `".2f"`, `"08.2f"`, `".3e"`).
+ fn format_float(value: f64, spec: local &[u8]) String !SyntaxError
// Formats floating-point `value` using format specifier `spec` to `out` and returns the bytes written.
+ fn format_float_into(value: f64, spec: local &[u8], out: Writer) uint !FormatError
// Formats signed integer `value` using format specifier `spec` (e.g. `"05"`, `"#06x"`, `"+>8"`).
+ fn format_int(value: int, spec: local &[u8]) String !SyntaxError
// Formats signed integer `value` using format specifier `spec` to `out` and returns the bytes written.
+ fn format_int_into(value: int, spec: local &[u8], out: Writer) uint !FormatError
// Formats string `value` using format specifier `spec` (e.g. `">10"`, `"*^12"`, `".5"`).
+ fn format_string(value: String, spec: local &[u8]) String !SyntaxError
// Formats string `value` using format specifier `spec` to `out` and returns the bytes written.
+ fn format_string_into(value: local &[u8], spec: local &[u8], out: Writer) uint !FormatError
// Formats unsigned integer `value` using format specifier `spec` (e.g. `"05"`, `"#08x"`, `"b"`).
+ fn format_uint(value: uint, spec: local &[u8]) String !SyntaxError
// Formats unsigned integer `value` using format specifier `spec` to `out` and returns the bytes written.
+ fn format_uint_into(value: uint, spec: local &[u8], out: Writer) uint !FormatError
// Returns the value of the environment variable `var`.
+ fn getenv(var: String) String !LookupError
// Returns the host name of this machine.
+ fn hostname() String !SystemError
// Returns the memory this process may use in bytes; 0 when it cannot be determined.
+ fn memory_limit() uint
// Registers a callback to run in reverse registration order when the process exits normally or via `exit`.
+ fn on_exit(hook: atomic fn()()) void
// Registers a callback to run in reverse registration order when the current OS thread finishes.
+ fn on_thread_exit(hook: fn()()) void
// Prints `msg` to stderr and ends the process with exit code 1.
+ fn panic(msg: String, location: ?String (null)) void
// Returns the id of this process.
+ fn process_id() uint
// Sends signal `sig` to the current process.
+ fn raise(sig: i32) void
// Reads a `bytes`-long big-endian unsigned integer from `from`.
+ fn read_big_endian(from: *[u8], bytes: uint) uint
// Reads a `bytes`-long little-endian unsigned integer from `from`.
+ fn read_little_endian(from: *[u8], bytes: uint) uint
// Sets or replaces the environment variable `var` for this process and the children it starts.
+ fn setenv(var: String, value: String) void !SystemError
// Makes the process ignore signal number `sig` (`SIG_IGN`).
+ fn signal_ignore(sig: i32) void
// Removes the environment variable `var`; removing a variable that is not set succeeds.
+ fn unsetenv(var: String) void !SystemError
// Writes the low `bytes` bytes of `value` to `to`, most significant byte first.
+ fn write_big_endian(value: uint, to: *[u8], bytes: uint) void
// Writes the low `bytes` bytes of `value` to `to`, least significant byte first.
+ fn write_little_endian(value: uint, to: *[u8], bytes: uint) void
```

## Classes for 'core'

```js
+ extend &[T] {
    // The address of the first element.
    ~+ data: *[T]
    // The number of elements.
    ~+ length: uint
    // The allocation that keeps the elements alive; null for storage nobody owns, such as a literal or unsafe memory.
    ~+ owner: ?GcPtr

    // Returns a copy in its own storage holding a clone of every element.
    + fn clone() mut &[T]
    // Returns whether an element equal to `value` is present (a linear scan using `==`).
    + fn contains(value: T) bool
    // Returns a copy in its own storage holding the same elements; backs `copy s`.
    + fn copy() mut &[T]
    // Returns the first element without removing it.
    + fn first() T !LookupError
    // Returns the element at `index`.
    + fn get(index: uint) T !LookupError
    // Returns the index of the first element equal to `item` (compared with `==`).
    + fn index_of(item: T) uint !LookupError
    // Returns whether the slice has no elements.
    + fn is_empty() bool
    // Returns the last element without removing it.
    + fn last() T !LookupError
    // Returns a copy of `length` elements starting at `offset`; backs `s[offset .. length]`.
    + fn range(offset: uint, length: uint) mut &[T]
    // Stores `value` at `index`.
    + fn set(index: uint, value: T) void !LookupError
    // Stores `value` in every element.
    + fn set_all(value: T) void
    // Returns a view of `length` elements from `offset` that shares this slice's storage.
    + fn view(offset: uint (0), length: uint (uint.$max)) mut &[T]
}
```

```js
+ extend &[u8] {
    // Returns a new `String` with the bytes of `add` after these bytes; backs `+`.
    + fn add(add: local &[u8]) String
    // Compares this byte slice with `cmp` in unsigned byte order; returns negative, 0, or positive.
    + fn compare(cmp: local &[u8]) int
    // Returns whether `byte` occurs at or after `start_index`.
    + fn contains_byte(byte: u8, start_index: uint (0)) bool
    // Returns whether the slice ends with the bytes of `cmp`; an empty `cmp` always matches.
    + fn ends_with(cmp: local &[u8]) bool
    // Returns whether the bytes are exactly the bytes of `cmp`.
    + fn equals(cmp: local &[u8]) bool
    // Returns whether the `length` bytes at `offset` are exactly the bytes of `cmp`.
    + fn equals_at(offset: uint, length: uint, cmp: local &[u8]) bool
    // Returns whether the `length` bytes at `offset` equal `cmp`, ignoring ASCII case.
    + fn equals_at_ignore_ascii_case(offset: uint, length: uint, cmp: local &[u8]) bool
    // Returns whether the bytes equal `cmp` when ASCII letters are compared case-insensitively.
    + fn equals_ignore_ascii_case(cmp: local &[u8]) bool
    // Returns whether any byte is an ASCII control character (below 32, or 127 DEL).
    + fn has_ascii_control(allow_tab: bool (false)) bool
    // Returns the index of the first `byte` at or after `start_index`.
    + fn index_of_byte(byte: u8, start_index: uint (0)) uint !LookupError
    // Returns the index of the last occurrence of `part`.
    + fn last_index_of(part: local &[u8]) uint !LookupError
    // Returns the index of the last occurrence of `byte`.
    + fn last_index_of_byte(byte: u8) uint !LookupError
    // Returns a sub-view with leading whitespace, or repeated copies of `part`, removed without copying.
    + fn ltrim(part: ?local &[u8] (null), limit: uint (0)) local &[u8]
    // Returns the big-endian `u16` in the 2 bytes from `offset`.
    + fn read_u16_be(offset: uint) u16
    // Returns the little-endian `u16` in the 2 bytes from `offset`.
    + fn read_u16_le(offset: uint) u16
    // Returns the big-endian `u32` in the 4 bytes from `offset`.
    + fn read_u32_be(offset: uint) u32
    // Returns the little-endian `u32` in the 4 bytes from `offset`.
    + fn read_u32_le(offset: uint) u32
    // Returns the big-endian `u64` in the 8 bytes from `offset`.
    + fn read_u64_be(offset: uint) u64
    // Returns the little-endian `u64` in the 8 bytes from `offset`.
    + fn read_u64_le(offset: uint) u64
    // Returns a `ByteReader` that reads these bytes from the start without copying them.
    + fn reader() ByteReader
    // Returns a sub-view with trailing whitespace, or repeated copies of `part`, removed without copying.
    + fn rtrim(part: ?local &[u8] (null), limit: uint (0)) local &[u8]
    // Returns whether the slice begins with the bytes of `cmp`; an empty `cmp` always matches.
    + fn starts_with(cmp: local &[u8]) bool
    // Returns a new `String` holding a copy of the bytes with `A`-`Z` lowered to `a`-`z`.
    + fn to_ascii_lower_string() String
    // Parses the bytes as a decimal floating-point number, with the rules of `String.to_float`.
    + fn to_float() float !SyntaxError
    // Parses the bytes as a decimal signed integer with an optional `-` or `+` sign.
    + fn to_int() int !SyntaxError
    // Returns a new `String` holding a copy of the bytes.
    + fn to_string() String
    // Parses the bytes as a decimal unsigned integer, with an optional leading `+`.
    + fn to_uint() uint !SyntaxError
    // Returns a sub-view with leading and trailing whitespace, or repeated copies of `part`, removed without copying.
    + fn trim(part: ?local &[u8] (null), limit: uint (0)) local &[u8]
}
```

```js
// Items of one type in a single block that grows as needed, addressed with `Link[T]`.
+ class Arena[T] {
    // Adds `item` and returns a link to it.
    + fn add(item: T) Link[T]
    // Drops every item and keeps the block for reuse.
    + fn clear() void
    // Returns an independent copy; links to this arena reach the same items in the copy.
    + fn clone() Arena[T]
    // Returns a copy of the item behind `link`.
    + fn get(link: Link[T]) T
    // The number of items.
    + get length: uint
    // Returns the link to the item at `index`.
    + fn link(index: uint) Link[T]
    // Creates an empty arena with room for `capacity` items before it has to grow.
    + static fn new(capacity: uint (0)) Arena[T]
    // Returns the link the next `add` will return, for an item that refers to itself.
    + fn next_link() Link[T]
    // Returns a borrow of the item behind `link`, to change its fields in place.
    + fn ref(link: Link[T]) mut &T
    // Replaces the item behind `link`. Backs `arena[link] = item`.
    + fn set(link: Link[T], item: T) void
    // Returns a view of the items as they are now, for reading and writing through links in a loop that adds nothing: the view holds what an access through the arena has to load each time.
    + fn view() ArenaView[T]
}
```

```js
// The items of an `Arena[T]` at one moment, addressed with links; see `Arena.view`.
+ struct ArenaView[T] {
    // Returns a copy of the item behind `link`. Backs `view[link]`.
    + fn get(link: Link[T]) T
    // The number of items.
    + get length: uint
    // Returns a borrow of the item behind `link`, to change its fields in place.
    + fn ref(link: Link[T]) mut &T
    // Replaces the item behind `link`. Backs `view[link] = item`.
    + fn set(link: Link[T], item: T) void
    // Returns the items as a slice, in the order they were added.
    + fn slice() mut &[T]
}
```

```js
// A growable array of `T` stored in one contiguous block.
+ array Array[T] {
    // The storage block holding the elements; null until the first element is stored.
    ~ data: ?GcPtr
    // The number of elements.
    ~ length: uint
    // The number of element slots the storage block holds; `length` of them are in use.
    ~ size: uint

    // Returns whether `func` returns true for every element; true when empty.
    + fn all(func: local fn(T)(bool)) bool
    // Returns whether `func` returns true for at least one element; false when empty.
    + fn any(func: local fn(T)(bool)) bool
    // Appends `item` to the end, growing the storage when it is full.
    + fn append(item: T, unique: bool (false)) void
    // Appends every element of `items` in order; with `unique`, each one is skipped when an equal item is already present (tracked in a set for integers and types with `hash`).
    + fn append_many(items: local &[T], unique: bool (false)) void
    // Searches this sorted array for `value` in O(log n).
    + fn binary_search(value: T, func: ?local fn(T, T)(bool) (null)) (bool, uint)
    // Removes every element.
    + fn clear(reduce_size: bool (false)) void
    // Returns a deep copy: a new array holding a clone of every element.
    + fn clone() Array[T]
    // Returns whether an element equal to `value` is present (a linear scan using `==`).
    + fn contains(value: T) bool
    // Returns a shallow copy: a new array holding the same elements.
    + fn copy() Array[T]
    // Returns how many elements satisfy `func`.
    + fn count(func: local fn(T)(bool)) uint
    // Returns whether both arrays have the same length and equal elements at each index.
    + fn equals(array: Array[T]) bool
    // Returns whether both arrays hold the same elements the same number of times, in any order.
    + fn equals_ignore_order(array: Array[T]) bool
    // Removes the elements for which `func` returns true and returns them in their original order.
    + fn extract(func: ?local fn(T)(bool) (null)) Array[T]
    // Creates an array holding `amount` copies of `value`; backs `Array[T]{ value x amount }`.
    + static fn fill(value: T, amount: uint) Array[T]
    // Returns a new array of the elements for which `func` returns true; this array is unchanged.
    + fn filter(func: ?local fn(T)(bool) (null)) Array[T]
    // Returns the first element for which `func` returns true.
    + fn find(func: local fn(T)(bool)) T !LookupError
    // Returns the index of the first element for which `func` returns true.
    + fn find_index(func: local fn(T)(bool)) uint !LookupError
    // Returns the first element without removing it.
    + fn first() T !LookupError
    // Grows the storage, doubling its size, until `index` is a valid slot; the length does not change.
    + fn fit_index(index: uint) void
    // Applies `func` to each element and flattens the returned arrays into a single array.
    + fn flat_map[R](func: local fn(T)(Array[R])) Array[R]
    // Builds an array from a JSON array, converting each item with `to_type`.
    + static fn from_json_value_auto[X](value: X) Array[T] !LookupError
    // Returns the element at `index`.
    + fn get(index: uint) T !LookupError
    // Grows the storage to hold at least `new_size` elements; does nothing when it already does. The length does not change.
    + fn increase_size(new_size: uint) void
    // Returns the index of the first element equal to `item` (compared with `==`).
    + fn index_of(item: T) uint !LookupError
    // Inserts `value` at `index`, shifting the elements from there one slot up.
    + fn insert(index: uint, value: T) void !LookupError
    // Returns a new array of the elements that also occur in `with`, in this array's order and without duplicates.
    + fn intersect(with: Array[T]) Array[T]
    // Returns true when the array holds no elements.
    + fn is_empty() bool
    // Returns a raw pointer to the first element.
    + fn items() *[T]
    // Converts each element to a `String` and joins them with `divider` between each pair.
    + fn join(divider: local &[u8] ("")) String
    // Writes each element converted to `String` separated by `divider` to `out` and returns the bytes written.
    + fn join_into(divider: local &[u8], out: Writer) uint !io:IoError
    // Returns the last element without removing it.
    + fn last() T !LookupError
    // Returns a new array holding `func` applied to each element, in order.
    + fn map[R](func: local fn(T)(R)) Array[R]
    // Returns the element with the largest key; on a tie, the first of them.
    + fn max_by[K](key: local fn(T)(K)) T !LookupError
    // Returns a new array with the elements of this array followed by those of `items`.
    + fn merge(items: Array[T]) Array[T]
    // Returns the element with the smallest key; on a tie, the first of them.
    + fn min_by[K](key: local fn(T)(K)) T !LookupError
    // Creates an empty array with room for `capacity` elements before it has to grow.
    + static fn new(capacity: uint (0)) Array[T]
    // Removes and returns the first element, shifting the rest down (O(n)).
    + fn pop_first() T !LookupError
    // Removes and returns the last element.
    + fn pop_last() T !LookupError
    // Inserts `item` at the front, shifting every element one slot up.
    + fn prepend(item: T, unique: bool (false)) void
    // Inserts the elements of `items` at the front, keeping their order.
    + fn prepend_many(items: local &[T], unique: bool (false)) void
    // Returns a new array with a copy of up to `amount` elements starting at `start`.
    + fn range(offset: uint, length: uint) Array[T]
    // Folds the elements left to right into one value, starting from `init`.
    + fn reduce[R](init: R, func: local fn(R, T)(R)) R
    // Removes the element at `index` and shifts the following elements down.
    + fn remove(index: uint) void
    // Removes every element equal to an earlier one, keeping first occurrences in order.
    + fn remove_duplicates() void
    // Removes the first element equal to `value`, shifting the rest down; does nothing when it is absent.
    + fn remove_value(value: T) void
    // Removes the elements for which `func` returns true, keeping the order of the rest.
    + fn remove_where(func: ?local fn(T)(bool) (null)) void
    // Ensures room for at least `capacity` elements without changing `length`.
    + fn reserve(capacity: uint) void
    // Reverses the order of the elements in place.
    + fn reverse() void
    // Returns a copy with the elements in reverse order.
    + fn reversed() Array[T]
    // Replaces the element at `index` with `value`; an `index` equal to `length` appends.
    + fn set(index: uint, value: T) void !LookupError
    // Replaces every element with `value`; the length does not change.
    + fn set_all(value: T) void
    // Sets the element at `index`, first growing the array to that length with `filler_value` when `index` is past the end.
    + fn set_expand(index: uint, value: T, filler_value: T) void
    // Puts the elements in random order in place, every order equally likely (Fisher-Yates).
    + fn shuffle(rng: ?Rng (null)) void
    // Returns a copy with the elements in random order; see `shuffle`.
    + fn shuffled(rng: ?Rng (null)) Array[T]
    // Sorts the elements in place, ascending by default.
    + fn sort(func: ?local fn(T, T)(bool) (null)) void
    // Sorts the elements in place by the value `key` gives for each, ascending.
    + fn sort_by[K](key: local fn(T)(K)) void
    // Returns a sorted copy, ascending by default; `func` works as in `sort`.
    + fn sorted(func: ?local fn(T, T)(bool) (null)) Array[T]
    // Returns a copy sorted by `key`; see `sort_by`.
    + fn sorted_by[K](key: local fn(T)(K)) Array[T]
    // Exchanges the elements at `index_a` and `index_b`; does nothing when either is out of range.
    + fn swap(index_a: uint, index_b: uint) void
    // Removes the element at `index` by moving the last element into its slot.
    + fn swap_remove(index: uint) void
    // Shortens the array to `new_length` elements, keeping the allocated storage for reuse.
    + fn truncate(new_length: uint) void
    // Returns a copy without duplicates; see `remove_duplicates`.
    + fn unique() Array[T]
    // Returns a writable view of up to `amount` elements starting at `start`, without copying.
    + fn view(offset: uint (0), length: uint (uint.$max)) mut &[T]
}
```

```js
+ extend Array[uint] {
    // Returns the largest element.
    + fn max() uint !LookupError
    // Returns the smallest element.
    + fn min() uint !LookupError
    // Returns the sum of the elements, or 0 when the array is empty.
    + fn sum() uint
}
```

```js
// An ordered map backed by a B-tree: lookups, inserts, removals and order queries (`min`, `max`, `floor`, `ceil`, `at`) run in O(log n), and `each` visits entries in ascending key order.
+ class BTreeMap[K, T] {
    // Returns the `(key, value)` entry at 0-based sorted position `index` in O(log n).
    + fn at(index: uint) (K, T) !LookupError
    // Returns the smallest `(key, value)` entry with key `>= key` in O(log n).
    + fn ceil(key: K) (K, T) !LookupError
    // Removes every entry.
    + fn clear() void
    // Returns a deep copy: every key and value is cloned.
    + fn clone() BTreeMap[K, T]
    // Returns a shallow copy: a new map holding the same keys and values.
    + fn copy() BTreeMap[K, T]
    // Returns the greatest `(key, value)` entry with key `<= key` in O(log n).
    + fn floor(key: K) (K, T) !LookupError
    // Returns the value stored under `key`; backs `map[key]` (`$offset`).
    + fn get(key: K) T !LookupError
    // Returns true when `key` is in the map.
    + fn has(key: K) bool
    // Returns true when the map holds no entries.
    + fn is_empty() bool
    // Returns a new array of the keys in ascending order.
    + fn keys() Array[K]
    // The number of entries.
    + get length: uint
    // Returns the largest `(key, value)` entry in O(log n).
    + fn max() (K, T) !LookupError
    // Returns a new map with the entries of this map and of `map`; `map` wins on shared keys.
    + fn merge(map: BTreeMap[K, T]) BTreeMap[K, T]
    // Copies every entry of `map` into this map, replacing values of keys both maps have.
    + fn merge_in_place(map: BTreeMap[K, T]) void
    // Returns the smallest `(key, value)` entry in O(log n).
    + fn min() (K, T) !LookupError
    // Creates an empty map ordered by `before`, or by `<` when `before` is `null`.
    + static fn new(before: ?atomic fn(K, K)(bool) (null)) BTreeMap[K, T]
    // Removes and returns the largest `(key, value)` entry in O(log n).
    + fn pop_max() (K, T) !LookupError
    // Removes and returns the smallest `(key, value)` entry in O(log n).
    + fn pop_min() (K, T) !LookupError
    // Returns all entries with `from <= key <= to` in ascending key order, in O(log n + k).
    + fn range(from: K, to: K) BTreeRange[K, T]
    // Removes `key` and its value; does nothing when `key` is not in the map.
    + fn remove(key: K) void
    // Removes the entries for which `func` returns true.
    + fn remove_where(func: local fn(T, K)(bool)) void
    // Keeps only the entries for which `func` returns true.
    + fn retain(func: local fn(T, K)(bool)) void
    // Stores `value` under `key`, replacing the value of an existing entry in place.
    + fn set(key: K, value: T) void
    // Adds a new entry for `key`.
    + fn set_unique(key: K, value: T) void !LookupError
    // Replaces the value under `key` with what `change` returns and returns the new value.
    + fn update(key: K, change: local fn(?T)(T)) T
    // Returns a new array of the values in ascending key order.
    + fn values() Array[T]
}
```

```js
// A slice of entries from a `BTreeMap.range` query, in ascending key order.
+ class BTreeRange[K, T] {
    // Returns true when the range is empty.
    + fn is_empty() bool
    // Returns a copy of the keys in ascending order.
    + fn keys() Array[K]
    // The number of entries in the range.
    + get length: uint
    // Returns a copy of the values in ascending key order.
    + fn values() Array[T]
}
```

```js
// An ordered set of unique values backed by a `BTreeMap`.
+ class BTreeSet[T] {
    // Adds `value`; adding a value that is already present changes nothing.
    + fn add(value: T) void
    // Adds every value of `values`.
    + fn add_all(values: Array[T]) void
    // Returns the value at 0-based sorted position `index` in O(log n); throws `range` if out of bounds.
    + fn at(index: uint) T !LookupError
    // Returns the smallest value `>= value` in O(log n); throws `missing` when none exists.
    + fn ceil(value: T) T !LookupError
    // Removes every value.
    + fn clear() void
    // Returns a deep copy in which every value is cloned as well.
    + fn clone() BTreeSet[T]
    // Returns a shallow copy: a new set holding the same values.
    + fn copy() BTreeSet[T]
    // Returns a new set with the values of this set that are not in `other`; backs `a - b` (`$sub`).
    + fn difference(other: BTreeSet[T]) BTreeSet[T]
    // Returns true when both sets hold the same values; backs `==` (`$eq`).
    + fn equals(other: BTreeSet[T]) bool
    // Returns the greatest value `<= value` in O(log n); throws `missing` when none exists.
    + fn floor(value: T) T !LookupError
    // Returns true when `value` is in the set.
    + fn has(value: T) bool
    // Adds `value` and returns true when it was not present yet.
    + fn insert(value: T) bool
    // Returns a new set with the values that are in both sets.
    + fn intersection(other: BTreeSet[T]) BTreeSet[T]
    // Returns true when the two sets share no value.
    + fn is_disjoint(other: BTreeSet[T]) bool
    // Returns true when the set holds no values.
    + fn is_empty() bool
    // Returns true when every value of this set is also in `other`.
    + fn is_subset_of(other: BTreeSet[T]) bool
    // Returns the values as a new array in ascending order.
    + fn items() Array[T]
    // The number of values.
    + get length: uint
    // Returns the largest value in O(log n); throws `empty` when the set is empty.
    + fn max() T !LookupError
    // Returns the smallest value in O(log n); throws `empty` when the set is empty.
    + fn min() T !LookupError
    // Creates an empty set ordered by `before`, or by `<` when `before` is `null`.
    + static fn new(before: ?atomic fn(T, T)(bool) (null)) BTreeSet[T]
    // Removes and returns the largest value in O(log n); throws `empty` when empty.
    + fn pop_max() T !LookupError
    // Removes and returns the smallest value in O(log n); throws `empty` when empty.
    + fn pop_min() T !LookupError
    // Returns all values with `from <= value <= to` in ascending order, in O(log n + k).
    + fn range(from: T, to: T) BTreeSetRange[T]
    // Removes `value` and returns true when it was present.
    + fn remove(value: T) bool
    // Removes the values for which `func` returns true.
    + fn remove_where(func: local fn(T)(bool)) void
    // Keeps only the values for which `func` returns true; the opposite of `remove_where`.
    + fn retain(func: local fn(T)(bool)) void
    // Returns a new set with the values in this set or in `other`; backs `a + b` (`$add`).
    + fn union(other: BTreeSet[T]) BTreeSet[T]
}
```

```js
// A slice of values from a `BTreeSet.range` query, in ascending order.
+ class BTreeSetRange[T] {
    // Returns true when the range is empty.
    + fn is_empty() bool
    // Returns a copy of the values in ascending order.
    + fn items() Array[T]
    // The number of values in the range.
    + get length: uint
}
```

```js
// Controls timing and iteration inside a `bench "..." { ... }` block.
+ class Bencher {
    // Optional bytes processed per iteration, set via `set_bytes`.
    ~ bytes_per_op: uint
    // Completed iterations measured so far.
    ~ iters: uint

    // Prevents the optimizer from dead-code-eliminating `value`.
    + fn keep[T](value: T) void
    // Drives the timed benchmark loop, returning `true` while more iterations are needed.
    + fn loop() bool
    // Resets the elapsed timer, allocation counters, and iteration count to zero.
    + fn reset_timer() void
    // Records how many bytes each iteration processes, enabling throughput reporting (`MB/s`).
    + fn set_bytes(bytes: uint) void
    // Resumes the benchmark timer and allocation tracking after `stop_timer`.
    + fn start_timer() void
    // Pauses the benchmark timer and allocation tracking until `start_timer` is called.
    + fn stop_timer() void
}
```

```js
// A growable byte buffer for building binary or text data in memory.
+ class ByteBuffer is Writer {
    // Pointer to the first byte of the buffer's storage.
    ~ data: ptr
    // Number of bytes written.
    ~ length: uint
    // Capacity in bytes.
    ~ size: uint

    // Sets the length to 0; the capacity is kept.
    + fn clear() void
    // Zeroes the `amount` bytes after the contents, reserving room first.
    + fn clear_next_bytes(amount: uint) void
    // Removes `length` bytes starting at `offset` and moves the later bytes down.
    + fn clear_range(offset: uint, length: uint) void
    // Removes the first `index` bytes and moves the rest to the front.
    + fn clear_until(index: uint) void
    // Returns an independent copy with the same contents and capacity.
    + fn clone() ByteBuffer
    // Returns whether `part` occurs at or after byte offset `start_index`.
    + fn contains(part: local &[u8], start_index: uint (0)) bool
    // Returns whether the contents end with `part`.
    + fn ends_with(part: local &[u8]) bool
    // Grows the capacity to at least `minimum_capacity` bytes.
    + fn ensure_capacity(minimum_capacity: uint) void
    // Returns whether the contents equal the bytes of `part`.
    + fn equals(part: local &[u8]) bool
    // Returns whether the contents equal the bytes of `str`; backs `buffer == str` (`$eq`).
    + fn equals_string(str: String) bool
    // Appends `amount` copies of the byte `with`.
    + fn fill(with: u8, amount: uint) void
    // Returns the byte at `index`, or 0 when `index` is at or past the length.
    + fn get(index: uint) u8
    // Returns the index of the first `byte` at or after `start_index`.
    + fn index_of(byte: u8, start_index: uint (0)) uint !LookupError
    // Returns the index of the first byte at or after `start_index` that differs from `byte`.
    + fn index_where_byte_is_not(byte: u8, start_index: uint (0)) uint !LookupError
    // Hands the storage over as a `String` without copying, and leaves the buffer consumed.
    + fn into_string() String
    // Returns whether the buffer has no bytes.
    + fn is_empty() bool
    // Removes leading bytes for which `filter` returns true and moves the rest to the front.
    + fn ltrim(filter: fnptr(u8)(bool)) void
    // Creates an empty buffer with room for `capacity` bytes (at least 32). A `capacity` of 0 allocates nothing until the first write.
    + static fn new(capacity: uint (128)) ByteBuffer
    // Returns a copy of `length` bytes starting at `offset`, clamped to the contents.
    + fn range(offset: uint, length: uint) String
    // Returns a `ByteReader` over the current contents.
    + fn reader() ByteReader
    // Empties the buffer and lets go of its storage without allocating; the next write allocates new storage. Views taken before keep the old bytes.
    + fn release_storage() void
    // Ensures room for `amount` more bytes after the contents, growing the capacity if needed.
    + fn reserve(amount: uint) void
    // Sets the length to `length`, growing the capacity when needed.
    + fn resize(length: uint) void
    // Removes trailing bytes for which `filter` returns true.
    + fn rtrim(filter: fnptr(u8)(bool)) void
    // Replaces the byte at `index`; backs `buffer[index] = value` (`$offset_assign`).
    + fn set(index: uint, value: u8) void
    // Reduces the capacity to `size` bytes, but never below the length or 32.
    + fn shrink_capacity(size: uint) void
    // Grows the length by `amount` bytes without writing them.
    + fn skip(amount: uint) void
    // Returns whether the contents at byte `offset` begin with `part`.
    + fn starts_with(part: local &[u8], offset: uint (0)) bool
    // Exchanges the contents and storage with `other`, without copying.
    + fn swap(other: ByteBuffer) void
    // Returns a copy of the contents as a new `String`.
    + fn to_string() String
    // Removes the bytes for which `filter` returns true from both ends.
    + fn trim(filter: fnptr(u8)(bool)) void
    // Shortens the contents to `length` bytes; does nothing when they are not longer.
    + fn truncate(length: uint) void
    // Returns a writable view of `length` bytes starting at `offset`, clamped to the contents.
    + fn view(offset: uint (0), length: uint (uint.$max)) mut &[u8]
    // Returns a writable view of up to `amount` bytes of unused capacity after the contents.
    + fn view_spare(amount: uint) mut &[u8]
    // Appends the bytes of `data` and returns how many were written (`data.length`).
    + fn write(data: local &[u8]) uint
    // Appends `length` bytes from `src` starting at `offset` (clamped to `src.length`).
    + fn write_atomic_bytes(src: atomic Array[u8], offset: uint (0), length: uint (uint.$max)) uint
    // Appends the low `bytes` bytes of `value`, most significant first.
    + fn write_big_endian(value: uint, bytes: uint) void
    // Appends one byte.
    + fn write_byte(value: u8) void
    // Appends the bytes of the C string `str`, plus its zero terminator when `include_zero_byte`.
    + fn write_cstring(str: cstring, include_zero_byte: bool (true)) void
    // Appends the IEEE 754 bits of `value` as 4 bytes, most significant first.
    + fn write_f32_be(value: f32) void
    // Appends the IEEE 754 bits of `value` as 4 bytes, least significant first.
    + fn write_f32_le(value: f32) void
    // Appends `value` in fixed notation with `decimals` digits after the point.
    + fn write_f64_ascii(value: f64, decimals: uint, trim_zeros: bool (false)) void
    // Appends `value` in exponent form with `decimals` digits after the point, e.g. `1.234567e6`.
    + fn write_f64_ascii_scientific(value: f64, decimals: uint (6), trim_zeros: bool (false)) void
    // Appends `value` with the fewest digits that parse back to the same value.
    + fn write_f64_ascii_shortest(value: f64, force_exponent: bool (false)) void
    // Appends the IEEE 754 bits of `value` as 8 bytes, most significant first.
    + fn write_f64_be(value: f64) void
    // Appends the IEEE 754 bits of `value` as 8 bytes, least significant first.
    + fn write_f64_le(value: f64) void
    // Appends `value` as text in `base`, with a leading `-` when negative.
    + fn write_int_ascii(value: int, base: u8 (10), lowercase: bool (false)) void
    // Appends the low `bytes` bytes of `value`, least significant first.
    + fn write_little_endian(value: uint, bytes: uint) void
    // Appends the bytes of `text`.
    + fn write_string(text: String) void
    // Appends `value` as 2 bytes, most significant first.
    + fn write_u16_be(value: u16) void
    // Appends `value` as 2 bytes, least significant first.
    + fn write_u16_le(value: u16) void
    // Appends `value` as 4 bytes, most significant first.
    + fn write_u32_be(value: u32) void
    // Appends `value` as 4 bytes, least significant first.
    + fn write_u32_le(value: u32) void
    // Appends `value` as 8 bytes, most significant first.
    + fn write_u64_be(value: u64) void
    // Appends `value` as 8 bytes, least significant first.
    + fn write_u64_le(value: u64) void
    // Appends `value` as text in `base`, using uppercase digits above 9 unless `lowercase` is set.
    + fn write_uint_ascii(value: uint, base: u8 (10), lowercase: bool (false)) void
}
```

```js
// A read cursor over bytes, for parsing binary or text data.
+ class ByteReader is Reader, Seeker {
    // Byte offset of the next read. May be set directly; a position past the end reads as the end.
    + pos: uint
    // The bytes being read.
    + source: &[u8]

    // Returns the current position in bytes.
    + fn get_pos() uint
    // Creates a reader at position 0 over `source`.
    + static fn new(source: &[u8]) ByteReader
    // Parses a decimal float like `read_float` and advances past it.
    + fn parse_float() float !SyntaxError
    // Parses a decimal integer like `read_int` and advances past it.
    + fn parse_int() int !SyntaxError
    // Parses an unsigned decimal integer like `read_uint` and advances past it.
    + fn parse_uint() uint !SyntaxError
    // Copies up to `buf.length` unread bytes into `buf` and advances past them.
    + fn read(buf: local mut &[u8]) uint !io:IoError
    // Reads `bytes` bytes as an unsigned big-endian integer (meant for 1 to 8 bytes).
    + fn read_big_endian(bytes: uint) uint
    // Reads one byte, or returns 0 without advancing at the end.
    + fn read_byte() u8
    // Reads the bytes up to the next zero byte into a `String` and advances past the zero.
    + fn read_cstring() String
    // Reads a big-endian IEEE 754 `f32`; returns 0.0 without advancing when fewer than 4 bytes remain.
    + fn read_f32_be() f32
    // Reads a little-endian IEEE 754 `f32`; returns 0.0 without advancing when fewer than 4 bytes remain.
    + fn read_f32_le() f32
    // Reads a big-endian IEEE 754 `f64`; returns 0.0 without advancing when fewer than 8 bytes remain.
    + fn read_f64_be() f64
    // Reads a little-endian IEEE 754 `f64`; returns 0.0 without advancing when fewer than 8 bytes remain.
    + fn read_f64_le() f64
    // Parses a decimal float and advances past it.
    + fn read_float() float
    // Parses a hexadecimal integer with an optional `-` or `+` sign and `0x`/`0X` prefix, advancing past it.
    + fn read_hex_int() int
    // Parses an unsigned hexadecimal integer with an optional `+` sign and `0x`/`0X` prefix, advancing past it.
    + fn read_hex_uint() uint
    // Parses a decimal integer with an optional `-` or `+` sign and advances past it.
    + fn read_int() int
    // Reads `bytes` bytes as an unsigned little-endian integer (meant for 1 to 8 bytes).
    + fn read_little_endian(bytes: uint) uint
    // Parses an octal integer with an optional `-` or `+` sign and `0c` prefix and advances past it.
    + fn read_octal_int() int
    // Parses an unsigned octal integer with an optional `+` sign and `0c` prefix and advances past it.
    + fn read_octal_uint() uint
    // Reads all remaining bytes into a new `String`.
    + fn read_remaining_string() String
    // Reads `len` bytes into a new `String`, or all remaining bytes when fewer are left.
    + fn read_string(len: uint) String
    // Reads a big-endian `u16`; returns 0 without advancing when fewer than 2 bytes remain.
    + fn read_u16_be() u16
    // Reads a little-endian `u16`; returns 0 without advancing when fewer than 2 bytes remain.
    + fn read_u16_le() u16
    // Reads a big-endian `u32`; returns 0 without advancing when fewer than 4 bytes remain.
    + fn read_u32_be() u32
    // Reads a little-endian `u32`; returns 0 without advancing when fewer than 4 bytes remain.
    + fn read_u32_le() u32
    // Reads a big-endian `u64`; returns 0 without advancing when fewer than 8 bytes remain.
    + fn read_u64_be() u64
    // Reads a little-endian `u64`; returns 0 without advancing when fewer than 8 bytes remain.
    + fn read_u64_le() u64
    // Parses an unsigned decimal integer with an optional `+` sign and advances past it.
    + fn read_uint() uint
    // Reads a big-endian `uint` of `size_of(uint)` bytes.
    + fn read_uint_be() uint
    // Reads a little-endian `uint` of `size_of(uint)` bytes.
    + fn read_uint_le() uint
    // Returns a view of the bytes that have not been read yet, without advancing.
    + fn remaining() &[u8]
    // Moves the position back to the start.
    + fn reset() void
    // Moves the position back by `amount` bytes, stopping at the start.
    + fn rewind(amount: uint) void
    // Moves the position to `offset` bytes relative to `from` and returns the new position.
    + fn seek(offset: int, from: SeekFrom (io.SeekFrom.start)) uint !io:IoError
    // Sets the position to `index`, clamped to the source length.
    + fn set_pos(index: uint) void
    // Advances the position by `amount` bytes, stopping at the end.
    + fn skip(amount: uint) void
}
```

```js
// A double-ended queue: pushes and pops at both ends in constant time.
+ class Deque[T] {
    // Removes every item; the storage is kept.
    + fn clear() void
    // Returns a deep copy in which every item is cloned as well.
    + fn clone() Deque[T]
    // Returns true when an item equals `value` (compared with `==`), in linear time.
    + fn contains(value: T) bool
    // Returns a shallow copy: a new deque holding the same items.
    + fn copy() Deque[T]
    // Builds a deque from a JSON array, front first, converting each item with `to_type`.
    + static fn from_json_value_auto[X](value: X) Deque[T] !LookupError
    // Returns the item `index` places from the front; backs `deque[index]` (`$offset`).
    + fn get(index: uint) T !LookupError
    // Returns true when the deque holds no items.
    + fn is_empty() bool
    // The number of items.
    + get length: uint
    // Creates an empty deque with room for `capacity` items.
    + static fn new(capacity: uint (0)) Deque[T]
    // Returns the item at the back without removing it.
    + fn peek_back() T !LookupError
    // Returns the item at the front without removing it.
    + fn peek_front() T !LookupError
    // Removes and returns the item at the back.
    + fn pop_back() T !LookupError
    // Removes and returns the item at the front.
    + fn pop_front() T !LookupError
    // Adds `item` at the back.
    + fn push_back(item: T) void
    // Adds `item` at the front.
    + fn push_front(item: T) void
    // Replaces the item `index` places from the front; backs `deque[index] = value` (`$offset_assign`).
    + fn set(index: uint, value: T) void !LookupError
    // Returns a new array with the items from front to back.
    + fn to_array() Array[T]
}
```

```js
// A map that keeps its keys and values in two arrays and finds keys by linear search.
+ class FlatMap[K, T] {
    // Removes every entry.
    + fn clear() void
    // Returns a deep copy: every key and value is cloned.
    + fn clone() FlatMap[K, T]
    // Returns a shallow copy: a new map holding the same keys and values.
    + fn copy() FlatMap[K, T]
    // Returns the value stored under `key`; backs `map[key]`.
    + fn get(key: K) T !LookupError
    // Returns whether an entry for `key` exists.
    + fn has(key: K) bool
    // Returns whether any entry holds a value equal to `value`.
    + fn has_value(value: T) bool
    // Returns true when the map holds no entries.
    + fn is_empty() bool
    // Returns a new array of the keys, in entry order.
    + fn keys() Array[K]
    // The number of entries.
    + get length: uint
    // Returns a new map with the entries of this map and of `map`; `map` wins on shared keys.
    + fn merge(map: FlatMap[K, T]) FlatMap[K, T]
    // Copies every entry of `map` into this map, replacing values of keys both maps have.
    + fn merge_in_place(map: FlatMap[K, T]) void
    // Creates an empty map.
    + static fn new() FlatMap[K, T]
    // Removes the entry for `key`, keeping the order of the rest; does nothing when absent.
    + fn remove(key: K) void
    // Removes the entries for which `func` returns true; the rest keep their order.
    + fn remove_where(func: local fn(T, K)(bool)) void
    // Keeps only the entries for which `func` returns true; the opposite of `remove_where`.
    + fn retain(func: local fn(T, K)(bool)) void
    // Stores `value` under `key`, replacing the value of an existing entry in place.
    + fn set(key: K, value: T) void
    // Adds a new entry for `key` at the end.
    + fn set_unique(key: K, value: T) void !LookupError
    // Reorders the entries so iteration, `keys` and `values` follow ascending key order.
    + fn sort_keys() void
    // Returns a new array of the values, in entry order.
    + fn values() Array[T]
}
```

```js
// Thrown by `format_*_into`: `syntax` for an invalid format specifier, `io` when writing fails.
+ union FormatError {
    syntax
    io(IoError) $auto

    + fn to_string() String
}
```

```js
// A general-purpose error with the single variant `error`.
+ union GenericError {
    error

    + fn to_string() String
}
```

```js
// A hash table from keys of type `K` to values of type `T`.
+ class HashMap[K, T] {
    // Removes every entry.
    + fn clear() void
    // Returns a deep copy: every key and value is cloned.
    + fn clone() HashMap[K, T]
    // Returns a shallow copy: a new map holding the same keys and values.
    + fn copy() HashMap[K, T]
    + fn get(key: K) T !LookupError
    // Looks up `key`; when it is absent, removes `remove_key` and stores `replacement` under `key` instead, without probing for `key` twice.
    + fn get_or_replace(key: K, remove_key: K, replacement: T) (T, bool) !LookupError
    + fn has(key: K) bool
    // Returns whether any entry holds a value equal to `value` (a linear scan using `==`).
    + fn has_value(value: T) bool
    // Returns true when the map holds no entries.
    + fn is_empty() bool
    // Returns a new array of the keys, in entry order.
    + fn keys() Array[K]
    // The number of entries.
    + get length: uint
    // Returns a new map with the entries of this map and of `map`; `map` wins on shared keys.
    + fn merge(map: HashMap[K, T]) HashMap[K, T]
    // Copies every entry of `map` into this map, replacing values of keys both maps have.
    + fn merge_in_place(map: HashMap[K, T]) void
    // Creates an empty map with room for `capacity` entries, without rehashing.
    + static fn new(capacity: uint (0)) HashMap[K, T]
    + fn remove(key: K) void
    // Removes the entries for which `func` returns true; the rest keep their order.
    + fn remove_where(func: local fn(T, K)(bool)) void
    // Keeps only the entries for which `func` returns true; the opposite of `remove_where`.
    + fn retain(func: local fn(T, K)(bool)) void
    // Stores `value` under `key`, replacing the value of an existing entry in place.
    + fn set(key: K, value: T) void
    // Adds a new entry for `key`.
    + fn set_unique(key: K, value: T) void !LookupError
    // Reorders the entries so iteration, `keys` and `values` follow ascending key order.
    + fn sort_keys() void
    // Stores what `change` makes of the current value (`null` when there is none), and returns it.
    + fn update(key: K, change: local fn(?T)(T)) T
    // Returns a new array of the values, in entry order.
    + fn values() Array[T]
}
```

```js
+ extend HashMap[K, uint] {
    // Adds `amount` to the value of `key`, which starts at 0, and returns the new value.
    + fn add(key: K, amount: uint) uint
}
```

```js
+ extend HashMap[String, T] {
    // Builds a map from a JSON object, converting each member with `to_type`.
    + static fn from_json_value_auto[X](value: X) HashMap[String, T] !LookupError
}
```

```js
+ extend HashMap[u32, T] {
    // Builds a map from a JSON object whose member names are integers, converting each member with `to_type`.
    + static fn from_json_value_auto[X](value: X) HashMap[u32, T] !LookupError
}
```

```js
// A set of unique values, hashed and compared like `HashMap` keys.
+ class HashSet[T] {
    // Adds `value`; adding a value that is already present changes nothing.
    + fn add(value: T) void
    // Adds every value of `values`.
    + fn add_all(values: Array[T]) void
    // Removes every value.
    + fn clear() void
    // Returns a deep copy in which every value is cloned as well.
    + fn clone() HashSet[T]
    // Returns a shallow copy: a new set holding the same values.
    + fn copy() HashSet[T]
    // Returns a new set with the values of this set that are not in `other`; backs `a - b` (`$sub`).
    + fn difference(other: HashSet[T]) HashSet[T]
    // Returns true when both sets hold the same values, in any order; backs `==` (`$eq`).
    + fn equals(other: HashSet[T]) bool
    // Builds a set from a JSON array, converting each item with `to_type`.
    + static fn from_json_value_auto[X](value: X) HashSet[T] !LookupError
    + fn has(value: T) bool
    // Adds `value` and returns true when it was not present yet.
    + fn insert(value: T) bool
    // Returns a new set with the values that are in both sets.
    + fn intersection(other: HashSet[T]) HashSet[T]
    // Returns true when the two sets share no value.
    + fn is_disjoint(other: HashSet[T]) bool
    // Returns true when the set holds no values.
    + fn is_empty() bool
    // Returns true when every value of this set is also in `other`.
    + fn is_subset_of(other: HashSet[T]) bool
    // Returns the values as a new array, in iteration order.
    + fn items() Array[T]
    // The number of values.
    + get length: uint
    // Creates an empty set with room for `capacity` values.
    + static fn new(capacity: uint (0)) HashSet[T]
    + fn remove(value: T) bool
    // Removes the values for which `func` returns true; the rest keep their order.
    + fn remove_where(func: local fn(T)(bool)) void
    // Keeps only the values for which `func` returns true; the opposite of `remove_where`.
    + fn retain(func: local fn(T)(bool)) void
    // Returns a new set with the values in this set or in `other`; backs `a + b` (`$add`).
    + fn union(other: HashSet[T]) HashSet[T]
}
```

```js
// A binary heap: `pop` returns the item that sorts first.
+ class Heap[T] {
    // Removes every item.
    + fn clear() void
    // Returns a deep copy: every item is cloned, the order function is shared.
    + fn clone() Heap[T]
    // Returns a shallow copy with the same items and the same order function.
    + fn copy() Heap[T]
    // Removes every item and returns them sorted, first item first.
    + fn drain() Array[T]
    // Returns true when the heap holds no items.
    + fn is_empty() bool
    // The number of items.
    + get length: uint
    // Creates an empty heap ordered by `before`, or smallest first when `before` is `null`.
    + static fn new(before: ?atomic fn(T, T)(bool) (null)) Heap[T]
    // Returns the first item without removing it.
    + fn peek() T !LookupError
    // Removes and returns the first item, in O(log n).
    + fn pop() T !LookupError
    // Adds `item` in O(log n); backs the `Heap[T]{ a, b }` list literal (`$append`).
    + fn push(item: T) void
    // Pushes `item` and pops the first item in one step.
    + fn replace(item: T) T !LookupError
    // Returns the items as a new array in heap order, which is not sorted.
    + fn to_array() Array[T]
}
```

```js
// A resource could not be created or set up (`init`).
+ union InitError {
    init

    + fn to_string() String
}
```

```js
// Ends an iteration: an iterator's `_each_next` method throws `end` when no items are left.
+ union IterError {
    end

    + fn to_string() String
}
```

```js
// A typed reference to an item of an `Arena[T]`: one 32-bit number, and `?Link[T]` takes no more room, so items can refer to each other at a fraction of the cost of objects.
+ struct Link[T] {
    // Returns the same link: it holds nothing that can be shared.
    + fn clone() Link[T]
    // Returns whether both links reach the same item. Backs `==`.
    + fn equals(other: Link[T]) bool
    // Returns the index of the item in its arena.
    + get index: uint
}
```

```js
// Mutable data shared between threads. The value can only be reached inside a `lock` block, which holds the mutex for the length of the block:
+ class Lock[T] {
    // Creates a lock holding `value`.
    + static fn new(value: T) Lock[T] !InitError
}
```

```js
// A lookup failed: `missing` (no such key or item), `exists` (already present), `range` (index out of range) or `empty` (the container is empty).
+ union LookupError {
    missing
    exists
    range
    empty

    + fn to_string() String
}
```

```js
// A `HashMap` with `String` keys, compatible with `HashMap[String, T]` in both directions.
+ mode Map[T] for HashMap[String, T] {
    // Returns a deep copy as a `Map`: every key and value is cloned.
    + fn clone() Map[T]
    // Creates an empty map with room for `capacity` entries before it has to grow.
    + static fn new(capacity: uint (0)) Map[T]
}
```

```js
// A mutual-exclusion lock whose waiters yield to other coroutines instead of blocking the thread.
+ class Mutex {
    // Waits until the mutex is unlocked, without keeping it locked.
    + fn await_unlock() void
    // Returns this same mutex, so clones of an object that holds it share it.
    + fn clone() Mutex
    // Takes the mutex, waiting while it is locked.
    + fn lock() void
    // Creates an unlocked mutex.
    + static fn new() Mutex !InitError
    // Releases the mutex and wakes the longest waiting waiter.
    + fn unlock() void
}
```

```js
// A stack of plain values in one manually allocated block, for recycling items.
+ class Pool[T] {
    // The number of items currently stored.
    ~ count: uint

    // Stores `item`, doubling the storage when it is full.
    + fn add(item: T) void
    // Removes and returns the most recently added item.
    + fn get() T !LookupError
    // Creates an empty pool with room for `capacity` items (at least 2).
    + static fn new(capacity: uint (2)) Pool[T]
}
```

```js
// A child process started with `Process.start`, `Process.run` or `Process.output`.
+ class Process {
    // The child's stderr when it was started with `stderr: Stdio.pipe`.
    ~ stderr: ProcessPipe
    // The child's stdin when it was started with `stdin: Stdio.pipe`; close it to end the child's input.
    ~ stdin: ProcessPipe
    // The child's stdout when it was started with `stdout: Stdio.pipe`.
    ~ stdout: ProcessPipe

    // Gives up control of the child, which keeps running on its own.
    + fn detach() void !io:IoError
    // Returns true when the child has exited, without waiting.
    + fn did_exit() bool !io:IoError
    // Waits for the child to exit and returns its exit code; `wait` without a timeout.
    + fn exit_code() i32 !io:IoError
    // Returns the child's process id.
    + fn id() uint
    // Runs `exe` with `args` to its end and returns its exit code, stdout and stderr.
    + static fn output(exe: String, args: ?Array[String] (null), input: ?String (null), cwd: ?String (null), env: ?Map[String] (null)) ProcessOutput !io:IoError
    // Starts `exe` with `args` and returns without waiting for it.
    + static fn run(exe: String, args: ?Array[String] (null), print_output: bool (false)) Process !io:IoError
    // Sends `sig` to the child; does nothing once it has exited.
    + fn signal(sig: Signal) void !io:IoError
    // Starts `exe` with `args` and returns without waiting for it.
    + static fn start(exe: String, args: ?Array[String] (null), stdin: Stdio (Stdio.inherit), stdout: Stdio (Stdio.inherit), stderr: Stdio (Stdio.inherit), cwd: ?String (null), env: ?Map[String] (null)) Process !io:IoError
    // Kills the child and waits for it to exit; inside a coroutine only the coroutine waits.
    + fn stop() void !io:IoError
    // Waits for the child to exit and returns its exit code.
    + fn wait(timeout_ms: uint (0)) i32 !io:IoError
}
```

```js
// What `Process.output` collected from a child that ran to its end.
+ struct ProcessOutput {
    // The exit code; see `Process.wait`.
    + code: i32
    // Everything the child wrote to stderr.
    + stderr: String
    // Everything the child wrote to stdout.
    + stdout: String
}
```

```js
// This process's end of a pipe to one standard stream of a child, see `Process.start`.
+ class ProcessPipe is Reader, Writer, Closer {
    // Closes this end; closing `stdin` ends the child's input. Does nothing when closed.
    + fn close() void !io:IoError
    // Reads up to `buf.length` bytes of the child's output into `buf` and returns the count.
    + fn read(buf: local mut &[u8]) uint !io:IoError
    // Reads until the child's end is closed and returns everything read as text.
    + fn read_all() String !io:IoError
    // Writes all of `data` to the child's stdin and returns `data.length`.
    + fn write(data: local &[u8]) uint !io:IoError
}
```

```js
// Data shared between threads with concurrent readers and exclusive writers.
+ class RwLock[T] {
    // Creates a reader-writer lock holding `value`.
    + static fn new(value: T) RwLock[T] !InitError
}
```

```js
// An immutable string of bytes, normally UTF-8: a view of `length` bytes that `owner` keeps alive, with no terminator.
+ slice String of u8 {
    // The address of the first element.
    ~ data: *[u8]
    // The number of elements.
    ~ length: uint
    // The allocation that keeps the elements alive; null for storage nobody owns, such as a literal or unsafe memory.
    ~ owner: ?GcPtr

    // Returns a new string with the bytes of `add` after this one; backs the `+` operator.
    + fn add(add: local &[u8]) String
    // Allocates a string of `length` zero bytes, to fill in `@unsafe` code.
    + static fn alloc(length: uint) String
    // Returns the string colored black with ANSI codes, then a reset; `bold` makes it bold.
    + fn ansi.black(bold: bool (false)) String
    // Returns the string colored blue with ANSI codes, then a reset; `bold` makes it bold.
    + fn ansi.blue(bold: bool (false)) String
    // Returns the string colored cyan with ANSI codes, then a reset; `bold` makes it bold.
    + fn ansi.cyan(bold: bool (false)) String
    // Returns the string at reduced intensity, for text that matters less.
    + fn ansi.dim() String
    // Returns the string colored green with ANSI codes, then a reset; `bold` makes it bold.
    + fn ansi.green(bold: bool (false)) String
    // Returns the string colored purple with ANSI codes, then a reset; `bold` makes it bold.
    + fn ansi.purple(bold: bool (false)) String
    // Returns the string colored red with ANSI codes, then a reset; `bold` makes it bold.
    + fn ansi.red(bold: bool (false)) String
    // Returns the string colored white with ANSI codes, then a reset; `bold` makes it bold.
    + fn ansi.white(bold: bool (false)) String
    // Returns the string colored yellow with ANSI codes, then a reset; `bold` makes it bold.
    + fn ansi.yellow(bold: bool (false)) String
    // The number of bytes in the string.
    + get bytes: uint
    // Returns a copy of the string in new storage.
    + fn clone() String
    // Returns whether `part` occurs at or after byte offset `start_index`.
    + fn contains(part: local &[u8], start_index: uint (0)) bool
    // Returns whether `byte` occurs at or after byte offset `start_index`.
    + fn contains_byte(byte: u8, start_index: uint (0)) bool
    // Returns a new string holding a copy of the `length` bytes at `data`.
    + static fn copy_from_ptr(data: ptr, length: uint) String
    // Returns how many times `part` occurs, without overlaps; 0 for an empty `part`.
    + fn count(part: local &[u8]) uint
    // The bytes as a zero-terminated C string, in a buffer that belongs to the thread.
    + get data_cstring: cstring @unsafe
    // Returns whether the string ends with the bytes of `part`; an empty `part` always matches.
    + fn ends_with(part: local &[u8]) bool
    // Returns whether both strings hold the same bytes; backs `==`.
    + fn equals(cmp: String) bool
    // Returns whether both strings are equal when ASCII letters are compared case-insensitively.
    + fn equals_ignore_ascii_case(other: local &[u8]) bool
    // Returns a copy with special characters written as backslash escapes, as in a string literal.
    + fn escape() String
    // Writes `escape()` to `out` and returns the bytes written.
    + fn escape_into(out: Writer) uint !io:IoError
    // Returns the byte at byte offset `index`; backs `str[i]`.
    + fn get(index: uint) u8
    // Returns whether the string sorts after `cmp` in byte order; backs `>`.
    + fn gt(cmp: String) bool
    // Returns whether the string equals `cmp` or sorts after it in byte order; backs `>=`.
    + fn gte(cmp: String) bool
    // Returns a hash of the bytes; what `HashMap` and `HashSet` keys use.
    + fn hash() uint
    // Parses the string as a hexadecimal signed integer: optional `-` or `+`, optional `0x`, digits.
    + fn hex_to_int() int !SyntaxError
    // Parses the string as a hexadecimal unsigned integer: optional `+`, optional `0x`, digits.
    + fn hex_to_uint() uint !SyntaxError
    // Returns the byte offset of the first occurrence of `part` at or after `start_index`.
    + fn index_of(part: local &[u8], start_index: uint (0)) uint !LookupError
    // Returns the byte offset of the first `byte` at or after `start_index`.
    + fn index_of_byte(byte: u8, start_index: uint (0)) uint !LookupError
    // Returns whether every character is a Unicode letter or a byte in `allow_extra_bytes`.
    + fn is_alpha(allow_extra_bytes: ?local &[u8] (null)) bool
    // Returns whether every character is a Unicode letter, a number, or a byte in `allow_extra_bytes`.
    + fn is_alpha_numeric(allow_extra_bytes: ?local &[u8] (null)) bool
    // Returns whether the string has no bytes.
    + fn is_empty() bool
    // Returns whether the string is non-empty and holds only the digits `0`-`9`.
    + fn is_integer() bool
    // Returns whether no character in the string has a lower-case mapping.
    + fn is_lower() bool
    // Returns whether the string holds only digits `0`-`9` and at most one `.`, with at least one digit.
    + fn is_number() bool
    // Returns whether every byte is allowed by `mask`, or with `mask_is_exclude`, whether none is.
    + fn is_syntax(mask: local &[u8], mask_is_exclude: bool (false)) bool
    // Returns whether no character in the string has an upper-case mapping.
    + fn is_upper() bool
    // Returns the byte offset of the last occurrence of `part`.
    + fn last_index_of(part: local &[u8]) uint !LookupError
    // Splits the string into lines at `\n` and `\r\n`, without the line breaks.
    + fn lines() Array[String]
    // Returns the string with every character mapped to lower case by the Unicode case mappings.
    + fn lower() String
    // Writes `lower()` to `out` and returns the bytes written.
    + fn lower_into(out: Writer) uint !io:IoError
    // Returns whether the string sorts before `cmp`; backs `<`.
    + fn lt(cmp: String) bool
    // Returns whether the string equals `cmp` or sorts before it in byte order; backs `<=`.
    + fn lte(cmp: String) bool
    // Removes whitespace, or repeated copies of `part`, from the start of the string.
    + fn ltrim(part: ?local &[u8] (null), limit: uint (0)) String
    // Parses the string as an octal signed integer: optional `-` or `+`, optional `0c`, digits.
    + fn octal_to_int() int !SyntaxError
    // Parses the string as an octal unsigned integer: optional `+`, optional `0c`, digits.
    + fn octal_to_uint() uint !SyntaxError
    // Returns the string prefixed with the byte `char` (space by default) until it is `length` bytes long.
    + fn pad_left(length: uint, char: u8 (' ')) String
    // Writes `pad_left(length, char)` to `out` and returns the bytes written.
    + fn pad_left_into(length: uint, out: Writer, char: u8 (' ')) uint !io:IoError
    // Returns the string followed by the byte `char` (space by default) until it is `length` bytes long.
    + fn pad_right(length: uint, char: u8 (' ')) String
    // Writes `pad_right(length, char)` to `out` and returns the bytes written.
    + fn pad_right_into(length: uint, out: Writer, char: u8 (' ')) uint !io:IoError
    // Returns `len` random bytes, each drawn uniformly from the bytes of `characters`.
    + static fn random(len: uint, characters: local &[u8] ("0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ")) String
    // Returns a substring of `length` bytes from `offset`; backs `str[offset .. length]`.
    + fn range(offset: uint, length: uint) String
    // Returns a `ByteReader` that reads the string's bytes from the start without copying them.
    + fn reader() ByteReader
    // Returns the string `count` times in a row; an empty string for 0.
    + fn repeat(count: uint) String
    // Writes the string `count` times in a row to `out` and returns the bytes written.
    + fn repeat_into(count: uint, out: Writer) uint !io:IoError
    // Returns a copy with every occurrence of `part` replaced by `with`.
    + fn replace(part: local &[u8], with: local &[u8]) String
    // Writes `replace(part, with)` to `out` and returns the bytes written.
    + fn replace_into(part: local &[u8], with: local &[u8], out: Writer) uint !io:IoError
    // Removes whitespace, or repeated copies of `part`, from the end of the string.
    + fn rtrim(part: ?local &[u8] (null), limit: uint (0)) String
    // Splits the string on every occurrence of `on` and returns the parts, empty ones included.
    + fn split(on: local &[u8], limit: uint (0)) Array[String]
    // Returns whether the string begins with the bytes of `part`; an empty `part` always matches.
    + fn starts_with(part: local &[u8]) bool
    // Parses the string as a decimal floating-point number.
    + fn to_float() f64 !SyntaxError
    // Parses the string as a decimal signed integer with an optional `-` or `+` sign.
    + fn to_int() int !SyntaxError
    // Parses the string as the number type `T`; the compiler lowers `"100".to(u8)` to this method.
    + fn to_number[T]() T !SyntaxError
    // Returns the string itself, without copying.
    + fn to_string() String
    // Parses the string as a decimal unsigned integer, with an optional leading `+`.
    + fn to_uint() uint !SyntaxError
    // Removes whitespace, or repeated copies of `part`, from both ends of the string.
    + fn trim(part: ?local &[u8] (null), limit: uint (0)) String
    // Returns a copy with backslash escapes turned back into the bytes they stand for.
    + fn unescape() String
    // Writes `unescape()` to `out` and returns the bytes written.
    + fn unescape_into(out: Writer) uint !io:IoError
    // Returns the string with every character mapped to upper case by the Unicode case mappings.
    + fn upper() String
    // Writes `upper()` to `out` and returns the bytes written.
    + fn upper_into(out: Writer) uint !io:IoError
    // Returns an iterator that yields each UTF-8 character as its own `String`, for `each`.
    + fn utf8.chars() StringChars
    // Returns whether `part` occurs in the string starting on a character boundary.
    + fn utf8.contains(part: local &[u8]) bool
    // Returns the character at character index `index` as a `String`, or `""` past the end.
    + fn utf8.get(index: uint) String
    // Returns the character index of the first `part` at or after character `start_index`.
    + fn utf8.index_of(part: local &[u8], start_index: uint (0)) uint !LookupError
    // The number of UTF-8 characters, counted by walking the string from the start.
    + get utf8.length: uint
    // Returns a substring of `length` characters starting at character index `offset`.
    + fn utf8.range(offset: uint, length: uint) String
    // Splits the string on every occurrence of `on` that starts on a character boundary.
    + fn utf8.split(on: local &[u8], limit: uint (0)) Array[String]
    // Returns a read-only view of `length` bytes from `offset`, sharing the storage.
    + fn view(offset: uint (0), length: uint (uint.$max)) &[u8]
    // Returns an iterator over the words, for `each`: the parts between ASCII whitespace, empty ones skipped. Unlike `split`, nothing is allocated.
    + fn words() StringWords
}
```

```js
// An iterator over the UTF-8 characters of a string, returned by `str.utf8.chars()`.
+ struct StringChars {
}
```

```js
// An iterator over the words of a string, returned by `str.words()`.
+ struct StringWords {
}
```

```js
// A mutex backed by an OS mutex (pthread, or a Win32 mutex object on Windows).
+ class SyncMutex {
    // Returns this same mutex, so clones of an object that holds it share it.
    + fn clone() SyncMutex
    // Takes the mutex, blocking the thread until it is free.
    + fn lock() void
    // Creates an unlocked mutex; panics when the OS cannot create one.
    + static fn new() SyncMutex
    // Releases the mutex; panics when the OS rejects the unlock.
    + fn unlock() void
}
```

```js
// Text could not be parsed (`syntax`), as thrown by the number parsers such as `to_int`.
+ union SyntaxError {
    syntax

    + fn to_string() String
}
```

```js
// An operating-system call failed (`failed`) or is not available on this platform (`unsupported`).
+ union SystemError {
    failed
    unsupported

    + fn to_string() String
}
```

```js
// A boolean value, `true` or `false`, stored in one byte.
+ class bool {
    // Returns `"true"` or `"false"`.
    + fn to_string() String
}
```

```js
// A character: a `u8` that renders as the character instead of its decimal code.
+ mode char for u8 {
    // Returns a read-only one-byte view holding this character.
    + fn to_bytes() &[u8]
    // Returns a one-byte `String` holding this character.
    + fn to_string() String
}
```

```js
// A pointer to zero-terminated bytes with no stored length, as used by C APIs.
+ class cstring {
    // Returns the byte at `index`, or 0 at or past the zero terminator; backs `s[i]`.
    + fn get(index: uint) u8
    // Returns the index of the first `find` byte before the zero terminator.
    + fn index_of(find: u8) uint !LookupError
    // Returns the number of bytes before the zero terminator.
    + fn length() uint
    // Returns a new `String` holding a copy of the bytes before the zero terminator.
    + fn to_string() String
}
```

```js
// A 32-bit IEEE 754 floating-point number.
+ class f32 {
    // Returns the absolute value. `-0.0` becomes `0.0` and NaN stays NaN.
    + fn abs() f32
    // Returns the value limited to the range `minimum` to `maximum`, both inclusive.
    + fn clamp(minimum: f32, maximum: f32) f32
    // Returns true when `str` parses as a float equal to this value.
    + fn equals_string(str: String) bool
    // Reinterprets the raw IEEE 754 `bits` as an `f32`.
    + static fn from_bits(bits: u32) f32
    // Returns true when the value is neither infinite nor NaN.
    + fn is_finite() bool
    // Returns true when the value is positive or negative infinity.
    + fn is_infinite() bool
    // Returns true when the value is NaN.
    + fn is_nan() bool
    // Returns the larger of `this` and `other`; when one of them is NaN, returns the other.
    + fn max(other: f32) f32
    // Returns the smaller of `this` and `other`; when one of them is NaN, returns the other.
    + fn min(other: f32) f32
    // Returns the raw IEEE 754 bit representation of this float.
    + fn to_bits() u32
    // Returns the value in exponent form with `decimals` digits after the dot, e.g. `1.234567e6` for `1234567.0` and `1.234e-5` for `0.00001234`.
    + fn to_scientific_string(decimals: uint (6), trim_zeros: bool (false)) String
    // Writes the value like `to_scientific_string` into `buf` and returns the byte count.
    + fn to_scientific_string_in(buf: local mut &[u8], decimals: uint (6), trim_zeros: bool (false)) uint
    // Writes the value like `to_scientific_string` to `out` and returns the bytes written.
    + fn to_scientific_string_into(out: Writer, decimals: uint (6), trim_zeros: bool (false)) uint !io:IoError
    // Returns the shortest decimal text that parses back to the same value.
    + fn to_shortest_string() String
    // Writes the value like `to_shortest_string` into `buf` and returns the byte count.
    + fn to_shortest_string_in(buf: local mut &[u8], force_exponent: bool (false)) uint
    // Writes the value like `to_shortest_string` to `out` and returns the bytes written.
    + fn to_shortest_string_into(out: Writer, force_exponent: bool (false)) uint !io:IoError
    // Returns the value as text; with `decimals`, with exactly that many digits after the dot.
    + fn to_string(decimals: ?uint (null), trim_zeros: bool (false)) String
    // Writes the value like `to_string` into `buf` and returns the byte count.
    + fn to_string_in(buf: local mut &[u8], decimals: ?uint (null), trim_zeros: bool (false)) uint
    // Writes the value like `to_string` to `out` and returns the bytes written.
    + fn to_string_into(out: Writer, decimals: ?uint (null), trim_zeros: bool (false)) uint !io:IoError
}
```

```js
// A 64-bit IEEE 754 floating-point number.
+ class f64 {
    // Returns the absolute value. `-0.0` becomes `0.0` and NaN stays NaN.
    + fn abs() f64
    // Returns the value limited to the range `minimum` to `maximum`, both inclusive.
    + fn clamp(minimum: f64, maximum: f64) f64
    // Returns true when `str` parses as a float equal to this value.
    + fn equals_string(str: String) bool
    // Reinterprets the raw IEEE 754 `bits` as an `f64`.
    + static fn from_bits(bits: u64) f64
    // Returns true when the value is neither infinite nor NaN.
    + fn is_finite() bool
    // Returns true when the value is positive or negative infinity.
    + fn is_infinite() bool
    // Returns true when the value is NaN.
    + fn is_nan() bool
    // Returns the larger of `this` and `other`; when one of them is NaN, returns the other.
    + fn max(other: f64) f64
    // Returns the smaller of `this` and `other`; when one of them is NaN, returns the other.
    + fn min(other: f64) f64
    // Returns the raw IEEE 754 bit representation of this float.
    + fn to_bits() u64
    // Returns the value in exponent form with `decimals` digits after the dot, e.g. `1.234567e6` for `1234567.0` and `1.234e-5` for `0.00001234`.
    + fn to_scientific_string(decimals: uint (6), trim_zeros: bool (false)) String
    // Writes the value like `to_scientific_string` into `buf` and returns the byte count.
    + fn to_scientific_string_in(buf: local mut &[u8], decimals: uint (6), trim_zeros: bool (false)) uint
    // Writes the value like `to_scientific_string` to `out` and returns the bytes written.
    + fn to_scientific_string_into(out: Writer, decimals: uint (6), trim_zeros: bool (false)) uint !io:IoError
    // Returns the shortest decimal text that parses back to the same value.
    + fn to_shortest_string() String
    // Writes the value like `to_shortest_string` into `buf` and returns the byte count.
    + fn to_shortest_string_in(buf: local mut &[u8], force_exponent: bool (false)) uint
    // Writes the value like `to_shortest_string` to `out` and returns the bytes written.
    + fn to_shortest_string_into(out: Writer, force_exponent: bool (false)) uint !io:IoError
    // Returns the value as text; with `decimals`, with exactly that many digits after the dot.
    + fn to_string(decimals: ?uint (null), trim_zeros: bool (false)) String
    // Writes the value like `to_string` into `buf` and returns the byte count.
    + fn to_string_in(buf: local mut &[u8], decimals: ?uint (null), trim_zeros: bool (false)) uint
    // Writes the value like `to_string` to `out` and returns the bytes written.
    + fn to_string_into(out: Writer, decimals: ?uint (null), trim_zeros: bool (false)) uint !io:IoError
}
```

```js
// A float as wide as a pointer: `f64` on 64-bit targets, `f32` on 32-bit ones.
+ class float {
    // Returns the absolute value. `-0.0` becomes `0.0` and NaN stays NaN.
    + fn abs() float
    // Returns the value limited to the range `minimum` to `maximum`, both inclusive.
    + fn clamp(minimum: float, maximum: float) float
    // Returns true when `str` parses as a float equal to this value.
    + fn equals_string(str: String) bool
    // Returns true when the value is neither infinite nor NaN.
    + fn is_finite() bool
    // Returns true when the value is positive or negative infinity.
    + fn is_infinite() bool
    // Returns true when the value is NaN.
    + fn is_nan() bool
    // Returns the larger of `this` and `other`; when one of them is NaN, returns the other.
    + fn max(other: float) float
    // Returns the smaller of `this` and `other`; when one of them is NaN, returns the other.
    + fn min(other: float) float
    // Returns the value in exponent form with `decimals` digits after the dot, e.g. `1.234567e6` for `1234567.0` and `1.234e-5` for `0.00001234`.
    + fn to_scientific_string(decimals: uint (6), trim_zeros: bool (false)) String
    // Writes the value like `to_scientific_string` into `buf` and returns the byte count.
    + fn to_scientific_string_in(buf: local mut &[u8], decimals: uint (6), trim_zeros: bool (false)) uint
    // Writes the value like `to_scientific_string` to `out` and returns the bytes written.
    + fn to_scientific_string_into(out: Writer, decimals: uint (6), trim_zeros: bool (false)) uint !io:IoError
    // Returns the shortest decimal text that parses back to the same value.
    + fn to_shortest_string() String
    // Writes the value like `to_shortest_string` into `buf` and returns the byte count.
    + fn to_shortest_string_in(buf: local mut &[u8], force_exponent: bool (false)) uint
    // Writes the value like `to_shortest_string` to `out` and returns the bytes written.
    + fn to_shortest_string_into(out: Writer, force_exponent: bool (false)) uint !io:IoError
    // Returns the value as text; with `decimals`, with exactly that many digits after the dot.
    + fn to_string(decimals: ?uint (null), trim_zeros: bool (false)) String
    // Writes the value like `to_string` into `buf` and returns the byte count.
    + fn to_string_in(buf: local mut &[u8], decimals: ?uint (null), trim_zeros: bool (false)) uint
    // Writes the value like `to_string` to `out` and returns the bytes written.
    + fn to_string_into(out: Writer, decimals: ?uint (null), trim_zeros: bool (false)) uint !io:IoError
}
```

```js
// A 16-bit signed integer.
+ class i16 {
    // Returns the absolute value. Unsigned values are returned unchanged.
    + fn abs() i16
    // Returns how many bytes `to_base_to_ptr` writes for this value in `base`, sign included.
    + fn character_length(base: i16) uint
    // Returns the value limited to the range `minimum` to `maximum`, both inclusive.
    + fn clamp(minimum: i16, maximum: i16) i16
    // Returns how many bits are one.
    + fn count_ones() uint
    // Returns true when `str` parses as an integer equal to this value.
    + fn equals_string(str: String) bool
    // Returns how many zero bits come before the highest one bit; the bit width for 0.
    + fn leading_zeros() uint
    // Returns the larger of `this` and `other`.
    + fn max(other: i16) i16
    // Returns the smaller of `this` and `other`.
    + fn min(other: i16) i16
    // Writes the value as text in `base` to stdout, without a newline.
    + fn print(base: i16) void
    // Returns a random value from the operating system's secure entropy source.
    + static fn random() i16
    // Reads a value from the first `size_of(SELF)` bytes of `from`, most significant first. Panics when `from` is shorter.
    + static fn read_big_endian(from: local &[u8]) i16
    // Reads a value from the first `size_of(SELF)` bytes of `from`, least significant first. Panics when `from` is shorter.
    + static fn read_little_endian(from: local &[u8]) i16
    // Rounds down, toward negative infinity, to a multiple of `modulo`; multiples are returned unchanged.
    + fn round_down(modulo: i16) i16
    // Rounds up, toward positive infinity, to a multiple of `modulo`; multiples are returned unchanged.
    + fn round_up(modulo: i16) i16
    // Returns the value as text in `base` (2 to 36), with a leading `-` when negative.
    + fn to_base(base: i16, lowercase: bool (false)) String
    // Writes the value as text in `base` into `buf` and returns the byte count.
    + fn to_base_in(base: i16, buf: local mut &[u8], lowercase: bool (false)) uint
    // Writes the value as text in `base` to `out` and returns the bytes written.
    + fn to_base_into(base: i16, out: Writer, lowercase: bool (false)) uint !io:IoError
    // Returns the value in hexadecimal without a `0x` prefix, e.g. `FF` or `-FF`.
    + fn to_hex(lowercase: bool (false)) String
    // Writes the hexadecimal text into `out` (at least `INT_TEXT_SIZE` bytes) and returns the byte count.
    + fn to_hex_in(out: local mut &[u8], lowercase: bool (false)) uint
    // Writes the hexadecimal text to `out` and returns the bytes written.
    + fn to_hex_into(out: Writer, lowercase: bool (false)) uint !io:IoError
    // Returns the value in decimal, with a leading `-` when negative.
    + fn to_string() String
    // Writes the decimal text into `out` (at least `INT_TEXT_SIZE` bytes) and returns the byte count.
    + fn to_string_in(out: local mut &[u8]) uint
    // Writes the decimal text to `out` and returns the bytes written.
    + fn to_string_into(out: Writer) uint !io:IoError
    // Returns how many zero bits come after the lowest one bit; the bit width for 0.
    + fn trailing_zeros() uint
    // Writes `value` to the first `size_of(SELF)` bytes of `to`, most significant first. Panics when `to` is shorter.
    + static fn write_big_endian(value: i16, to: local mut &[u8]) void
    // Writes `value` to the first `size_of(SELF)` bytes of `to`, least significant first. Panics when `to` is shorter.
    + static fn write_little_endian(value: i16, to: local mut &[u8]) void
}
```

```js
// A 32-bit signed integer.
+ class i32 {
    // Returns the absolute value. Unsigned values are returned unchanged.
    + fn abs() i32
    // Returns how many bytes `to_base_to_ptr` writes for this value in `base`, sign included.
    + fn character_length(base: i32) uint
    // Returns the value limited to the range `minimum` to `maximum`, both inclusive.
    + fn clamp(minimum: i32, maximum: i32) i32
    // Returns how many bits are one.
    + fn count_ones() uint
    // Returns true when `str` parses as an integer equal to this value.
    + fn equals_string(str: String) bool
    // Returns how many zero bits come before the highest one bit; the bit width for 0.
    + fn leading_zeros() uint
    // Returns the larger of `this` and `other`.
    + fn max(other: i32) i32
    // Returns the smaller of `this` and `other`.
    + fn min(other: i32) i32
    // Writes the value as text in `base` to stdout, without a newline.
    + fn print(base: i32) void
    // Returns a random value from the operating system's secure entropy source.
    + static fn random() i32
    // Reads a value from the first `size_of(SELF)` bytes of `from`, most significant first. Panics when `from` is shorter.
    + static fn read_big_endian(from: local &[u8]) i32
    // Reads a value from the first `size_of(SELF)` bytes of `from`, least significant first. Panics when `from` is shorter.
    + static fn read_little_endian(from: local &[u8]) i32
    // Rounds down, toward negative infinity, to a multiple of `modulo`; multiples are returned unchanged.
    + fn round_down(modulo: i32) i32
    // Rounds up, toward positive infinity, to a multiple of `modulo`; multiples are returned unchanged.
    + fn round_up(modulo: i32) i32
    // Returns the value as text in `base` (2 to 36), with a leading `-` when negative.
    + fn to_base(base: i32, lowercase: bool (false)) String
    // Writes the value as text in `base` into `buf` and returns the byte count.
    + fn to_base_in(base: i32, buf: local mut &[u8], lowercase: bool (false)) uint
    // Writes the value as text in `base` to `out` and returns the bytes written.
    + fn to_base_into(base: i32, out: Writer, lowercase: bool (false)) uint !io:IoError
    // Returns the value in hexadecimal without a `0x` prefix, e.g. `FF` or `-FF`.
    + fn to_hex(lowercase: bool (false)) String
    // Writes the hexadecimal text into `out` (at least `INT_TEXT_SIZE` bytes) and returns the byte count.
    + fn to_hex_in(out: local mut &[u8], lowercase: bool (false)) uint
    // Writes the hexadecimal text to `out` and returns the bytes written.
    + fn to_hex_into(out: Writer, lowercase: bool (false)) uint !io:IoError
    // Returns the value in decimal, with a leading `-` when negative.
    + fn to_string() String
    // Writes the decimal text into `out` (at least `INT_TEXT_SIZE` bytes) and returns the byte count.
    + fn to_string_in(out: local mut &[u8]) uint
    // Writes the decimal text to `out` and returns the bytes written.
    + fn to_string_into(out: Writer) uint !io:IoError
    // Returns how many zero bits come after the lowest one bit; the bit width for 0.
    + fn trailing_zeros() uint
    // Writes `value` to the first `size_of(SELF)` bytes of `to`, most significant first. Panics when `to` is shorter.
    + static fn write_big_endian(value: i32, to: local mut &[u8]) void
    // Writes `value` to the first `size_of(SELF)` bytes of `to`, least significant first. Panics when `to` is shorter.
    + static fn write_little_endian(value: i32, to: local mut &[u8]) void
}
```

```js
// A 64-bit signed integer.
+ class i64 {
    // Returns the absolute value. Unsigned values are returned unchanged.
    + fn abs() i64
    // Returns how many bytes `to_base_to_ptr` writes for this value in `base`, sign included.
    + fn character_length(base: i64) uint
    // Returns the value limited to the range `minimum` to `maximum`, both inclusive.
    + fn clamp(minimum: i64, maximum: i64) i64
    // Returns how many bits are one.
    + fn count_ones() uint
    // Returns true when `str` parses as an integer equal to this value.
    + fn equals_string(str: String) bool
    // Returns how many zero bits come before the highest one bit; the bit width for 0.
    + fn leading_zeros() uint
    // Returns the larger of `this` and `other`.
    + fn max(other: i64) i64
    // Returns the smaller of `this` and `other`.
    + fn min(other: i64) i64
    // Writes the value as text in `base` to stdout, without a newline.
    + fn print(base: i64) void
    // Returns a random value from the operating system's secure entropy source.
    + static fn random() i64
    // Reads a value from the first `size_of(SELF)` bytes of `from`, most significant first. Panics when `from` is shorter.
    + static fn read_big_endian(from: local &[u8]) i64
    // Reads a value from the first `size_of(SELF)` bytes of `from`, least significant first. Panics when `from` is shorter.
    + static fn read_little_endian(from: local &[u8]) i64
    // Rounds down, toward negative infinity, to a multiple of `modulo`; multiples are returned unchanged.
    + fn round_down(modulo: i64) i64
    // Rounds up, toward positive infinity, to a multiple of `modulo`; multiples are returned unchanged.
    + fn round_up(modulo: i64) i64
    // Returns the value as text in `base` (2 to 36), with a leading `-` when negative.
    + fn to_base(base: i64, lowercase: bool (false)) String
    // Writes the value as text in `base` into `buf` and returns the byte count.
    + fn to_base_in(base: i64, buf: local mut &[u8], lowercase: bool (false)) uint
    // Writes the value as text in `base` to `out` and returns the bytes written.
    + fn to_base_into(base: i64, out: Writer, lowercase: bool (false)) uint !io:IoError
    // Returns the value in hexadecimal without a `0x` prefix, e.g. `FF` or `-FF`.
    + fn to_hex(lowercase: bool (false)) String
    // Writes the hexadecimal text into `out` (at least `INT_TEXT_SIZE` bytes) and returns the byte count.
    + fn to_hex_in(out: local mut &[u8], lowercase: bool (false)) uint
    // Writes the hexadecimal text to `out` and returns the bytes written.
    + fn to_hex_into(out: Writer, lowercase: bool (false)) uint !io:IoError
    // Returns the value in decimal, with a leading `-` when negative.
    + fn to_string() String
    // Writes the decimal text into `out` (at least `INT_TEXT_SIZE` bytes) and returns the byte count.
    + fn to_string_in(out: local mut &[u8]) uint
    // Writes the decimal text to `out` and returns the bytes written.
    + fn to_string_into(out: Writer) uint !io:IoError
    // Returns how many zero bits come after the lowest one bit; the bit width for 0.
    + fn trailing_zeros() uint
    // Writes `value` to the first `size_of(SELF)` bytes of `to`, most significant first. Panics when `to` is shorter.
    + static fn write_big_endian(value: i64, to: local mut &[u8]) void
    // Writes `value` to the first `size_of(SELF)` bytes of `to`, least significant first. Panics when `to` is shorter.
    + static fn write_little_endian(value: i64, to: local mut &[u8]) void
}
```

```js
// An 8-bit signed integer.
+ class i8 {
    // Returns the absolute value. Unsigned values are returned unchanged.
    + fn abs() i8
    // Returns how many bytes `to_base_to_ptr` writes for this value in `base`, sign included.
    + fn character_length(base: i8) uint
    // Returns the value limited to the range `minimum` to `maximum`, both inclusive.
    + fn clamp(minimum: i8, maximum: i8) i8
    // Returns how many bits are one.
    + fn count_ones() uint
    // Returns true when `str` parses as an integer equal to this value.
    + fn equals_string(str: String) bool
    // Returns how many zero bits come before the highest one bit; the bit width for 0.
    + fn leading_zeros() uint
    // Returns the larger of `this` and `other`.
    + fn max(other: i8) i8
    // Returns the smaller of `this` and `other`.
    + fn min(other: i8) i8
    // Writes the value as text in `base` to stdout, without a newline.
    + fn print(base: i8) void
    // Returns a random value from the operating system's secure entropy source.
    + static fn random() i8
    // Reads a value from the first `size_of(SELF)` bytes of `from`, most significant first. Panics when `from` is shorter.
    + static fn read_big_endian(from: local &[u8]) i8
    // Reads a value from the first `size_of(SELF)` bytes of `from`, least significant first. Panics when `from` is shorter.
    + static fn read_little_endian(from: local &[u8]) i8
    // Rounds down, toward negative infinity, to a multiple of `modulo`; multiples are returned unchanged.
    + fn round_down(modulo: i8) i8
    // Rounds up, toward positive infinity, to a multiple of `modulo`; multiples are returned unchanged.
    + fn round_up(modulo: i8) i8
    // Returns the value as text in `base` (2 to 36), with a leading `-` when negative.
    + fn to_base(base: i8, lowercase: bool (false)) String
    // Writes the value as text in `base` into `buf` and returns the byte count.
    + fn to_base_in(base: i8, buf: local mut &[u8], lowercase: bool (false)) uint
    // Writes the value as text in `base` to `out` and returns the bytes written.
    + fn to_base_into(base: i8, out: Writer, lowercase: bool (false)) uint !io:IoError
    // Returns the value in hexadecimal without a `0x` prefix, e.g. `FF` or `-FF`.
    + fn to_hex(lowercase: bool (false)) String
    // Writes the hexadecimal text into `out` (at least `INT_TEXT_SIZE` bytes) and returns the byte count.
    + fn to_hex_in(out: local mut &[u8], lowercase: bool (false)) uint
    // Writes the hexadecimal text to `out` and returns the bytes written.
    + fn to_hex_into(out: Writer, lowercase: bool (false)) uint !io:IoError
    // Returns the value in decimal, with a leading `-` when negative.
    + fn to_string() String
    // Writes the decimal text into `out` (at least `INT_TEXT_SIZE` bytes) and returns the byte count.
    + fn to_string_in(out: local mut &[u8]) uint
    // Writes the decimal text to `out` and returns the bytes written.
    + fn to_string_into(out: Writer) uint !io:IoError
    // Returns how many zero bits come after the lowest one bit; the bit width for 0.
    + fn trailing_zeros() uint
    // Writes `value` to the first `size_of(SELF)` bytes of `to`, most significant first. Panics when `to` is shorter.
    + static fn write_big_endian(value: i8, to: local mut &[u8]) void
    // Writes `value` to the first `size_of(SELF)` bytes of `to`, least significant first. Panics when `to` is shorter.
    + static fn write_little_endian(value: i8, to: local mut &[u8]) void
}
```

```js
// A signed integer as wide as a pointer: 64 bits on 64-bit targets, 32 on 32-bit ones.
+ class int {
    // Returns the absolute value. Unsigned values are returned unchanged.
    + fn abs() int
    // Returns how many bytes `to_base_to_ptr` writes for this value in `base`, sign included.
    + fn character_length(base: int) uint
    // Returns the value limited to the range `minimum` to `maximum`, both inclusive.
    + fn clamp(minimum: int, maximum: int) int
    // Returns how many bits are one.
    + fn count_ones() uint
    // Returns true when `str` parses as an integer equal to this value.
    + fn equals_string(str: String) bool
    // Returns how many zero bits come before the highest one bit; the bit width for 0.
    + fn leading_zeros() uint
    // Returns the larger of `this` and `other`.
    + fn max(other: int) int
    // Returns the smaller of `this` and `other`.
    + fn min(other: int) int
    // Writes the value as text in `base` to stdout, without a newline.
    + fn print(base: int) void
    // Returns a random value from the operating system's secure entropy source.
    + static fn random() int
    // Reads a value from the first `size_of(SELF)` bytes of `from`, most significant first. Panics when `from` is shorter.
    + static fn read_big_endian(from: local &[u8]) int
    // Reads a value from the first `size_of(SELF)` bytes of `from`, least significant first. Panics when `from` is shorter.
    + static fn read_little_endian(from: local &[u8]) int
    // Rounds down, toward negative infinity, to a multiple of `modulo`; multiples are returned unchanged.
    + fn round_down(modulo: int) int
    // Rounds up, toward positive infinity, to a multiple of `modulo`; multiples are returned unchanged.
    + fn round_up(modulo: int) int
    // Returns the value as text in `base` (2 to 36), with a leading `-` when negative.
    + fn to_base(base: int, lowercase: bool (false)) String
    // Writes the value as text in `base` into `buf` and returns the byte count.
    + fn to_base_in(base: int, buf: local mut &[u8], lowercase: bool (false)) uint
    // Writes the value as text in `base` to `out` and returns the bytes written.
    + fn to_base_into(base: int, out: Writer, lowercase: bool (false)) uint !io:IoError
    // Returns the value in hexadecimal without a `0x` prefix, e.g. `FF` or `-FF`.
    + fn to_hex(lowercase: bool (false)) String
    // Writes the hexadecimal text into `out` (at least `INT_TEXT_SIZE` bytes) and returns the byte count.
    + fn to_hex_in(out: local mut &[u8], lowercase: bool (false)) uint
    // Writes the hexadecimal text to `out` and returns the bytes written.
    + fn to_hex_into(out: Writer, lowercase: bool (false)) uint !io:IoError
    // Returns the value in decimal, with a leading `-` when negative.
    + fn to_string() String
    // Writes the decimal text into `out` (at least `INT_TEXT_SIZE` bytes) and returns the byte count.
    + fn to_string_in(out: local mut &[u8]) uint
    // Writes the decimal text to `out` and returns the bytes written.
    + fn to_string_into(out: Writer) uint !io:IoError
    // Returns how many zero bits come after the lowest one bit; the bit width for 0.
    + fn trailing_zeros() uint
    // Writes `value` to the first `size_of(SELF)` bytes of `to`, most significant first. Panics when `to` is shorter.
    + static fn write_big_endian(value: int, to: local mut &[u8]) void
    // Writes `value` to the first `size_of(SELF)` bytes of `to`, least significant first. Panics when `to` is shorter.
    + static fn write_little_endian(value: int, to: local mut &[u8]) void
}
```

```js
// A raw, untyped memory address. Reading and writing through it is unchecked.
+ class ptr {
    // Sets `amount` bytes starting at this address to zero.
    + fn clear_bytes(amount: uint) void
    // Returns the length of the float text at this address, up to `max_bytes`.
    + fn determine_float_length(max_bytes: uint) uint
    // Returns the length of an optional `-` or `+` sign, `0x`/`0X` prefix and hex digits, up to `max_bytes`.
    + fn determine_hex_int_length(max_bytes: uint) uint
    // Returns the length of an optional `+` sign, `0x`/`0X` prefix and hex digits, up to `max_bytes`.
    + fn determine_hex_uint_length(max_bytes: uint) uint
    // Returns the length of an optional `-` or `+` sign and decimal digits, up to `max_bytes`.
    + fn determine_int_length(max_bytes: uint) uint
    // Returns the length of an optional `-` or `+` sign, `0c` prefix and octal digits, up to `max_bytes`.
    + fn determine_octal_int_length(max_bytes: uint) uint
    // Returns the length of an optional `+` sign, `0c` prefix and octal digits, up to `max_bytes`.
    + fn determine_octal_uint_length(max_bytes: uint) uint
    // Returns the length of an optional `+` and decimal digits, up to `max_bytes`.
    + fn determine_uint_length(max_bytes: uint) uint
    // Returns true when the first `len` bytes here equal the first `len` bytes at `data`.
    + fn equals(data: ptr, len: uint) bool
    // Returns true when the bytes at this address start with the bytes of `str`.
    + fn equals_string(str: String) bool
    // Sets `amount` bytes starting at this address to `byte`.
    + fn fill_bytes(byte: u8, amount: uint) void
    // Returns the offset of the first `byte` within the first `memory_size` bytes.
    + fn index_of_byte(byte: u8, memory_size: uint) uint !LookupError
    // Returns the offset of the first `byte`, scanning without any length limit.
    + fn index_of_byte_inf(byte: u8) uint
    // Prints the first `length` bytes to stdout as a comma-separated list like `0x01,0xAB`.
    + fn print_bytes(length: uint, end_with_newline: bool (true)) void
    // Reads a `bytes`-long big-endian unsigned integer from this address.
    + fn read_big_endian(bytes: uint) uint
    // Returns the byte at this address.
    + fn read_byte() u8
    // Returns a copy of the zero-terminated string at this address, without the zero byte.
    + fn read_cstring(memory_size: uint) String
    // Returns a copy of the zero-terminated string at this address, without the zero byte.
    + fn read_cstring_inf() String
    // Parses the first `len` bytes as a decimal floating-point number, e.g. `-12.5e-3`.
    + fn read_float(len: uint) float !SyntaxError
    // Parses a float like `read_float`, stopping at the first byte not part of it.
    + fn read_float_dynamic(max_bytes: uint) (float, uint)
    // Parses the first `len` bytes as a hexadecimal `int`: an optional `-` or `+` sign, an optional `0x` or `0X` prefix, then hex digits.
    + fn read_hex_int(len: uint) int !SyntaxError
    // Parses a hex `int` like `read_hex_int`, stopping at the first byte not part of it.
    + fn read_hex_int_dynamic(max_bytes: uint) (int, uint)
    // Parses the first `len` bytes as a hexadecimal `uint`: an optional `+` sign, an optional `0x` or `0X` prefix, then hex digits.
    + fn read_hex_uint(len: uint) uint !SyntaxError
    // Parses a hex `uint` like `read_hex_uint`, stopping at the first byte not part of it.
    + fn read_hex_uint_dynamic(max_bytes: uint) (uint, uint)
    // Parses the first `len` bytes as a decimal `int` with an optional `-` or `+` sign.
    + fn read_int(len: uint) int !SyntaxError
    // Parses a decimal `int` like `read_int`, stopping at the first byte not part of it.
    + fn read_int_dynamic(max_bytes: uint) (int, uint)
    // Reads a `bytes`-long little-endian unsigned integer from this address.
    + fn read_little_endian(bytes: uint) uint
    // Parses the first `len` bytes as an octal `int`: an optional `-` or `+` sign, an optional `0c` prefix, then octal digits.
    + fn read_octal_int(len: uint) int !SyntaxError
    // Parses an octal `int` like `read_octal_int`, stopping at the first byte not part of it.
    + fn read_octal_int_dynamic(max_bytes: uint) (int, uint)
    // Parses the first `len` bytes as an octal `uint`: an optional `+` sign, an optional `0c` prefix, then octal digits.
    + fn read_octal_uint(len: uint) uint !SyntaxError
    // Parses an octal `uint` like `read_octal_uint`, stopping at the first byte not part of it.
    + fn read_octal_uint_dynamic(max_bytes: uint) (uint, uint)
    // Returns a new `String` holding a copy of the first `length` bytes.
    + fn read_string(length: uint) String
    // Reads a big-endian `u16` from this address.
    + fn read_u16_be() u16
    // Reads a little-endian `u16` from this address.
    + fn read_u16_le() u16
    // Reads a big-endian `u32` from this address.
    + fn read_u32_be() u32
    // Reads a little-endian `u32` from this address.
    + fn read_u32_le() u32
    // Reads a big-endian `u64` from this address.
    + fn read_u64_be() u64
    // Reads a little-endian `u64` from this address.
    + fn read_u64_le() u64
    // Parses the first `len` bytes as a decimal `uint` with an optional `+` sign.
    + fn read_uint(len: uint) uint !SyntaxError
    // Reads a big-endian `uint` (`size_of(uint)` bytes) from this address.
    + fn read_uint_be() uint
    // Parses a decimal `uint` like `read_uint`, stopping at the first byte not part of it.
    + fn read_uint_dynamic(max_bytes: uint) (uint, uint)
    // Reads a little-endian `uint` (`size_of(uint)` bytes) from this address.
    + fn read_uint_le() uint
    // Returns the address as uppercase hexadecimal digits, without a `0x` prefix.
    + fn to_hex() String
    // Copies the bytes of `data` to this address.
    + fn write(data: local &[u8]) void
    // Writes the low `bytes` bytes of `value` to this address, most significant first.
    + fn write_big_endian(value: uint, bytes: uint) void
    // Copies `length` bytes from `from` to this address.
    + fn write_bytes(from: ptr, length: uint) void
    // Copies the bytes of `str` here, plus its zero byte when `include_zero_byte` is true.
    + fn write_cstring(str: cstring, include_zero_byte: bool (true)) void
    // Writes `value` as text in `base` (2 to 16) to this address and returns the byte count.
    + fn write_int_ascii(value: int, base: u8 (10), lowercase: bool (false)) uint
    // Writes the low `bytes` bytes of `value` to this address, least significant first.
    + fn write_little_endian(value: uint, bytes: uint) void
    // Writes `value` as 2 big-endian bytes to this address.
    + fn write_u16_be(value: u16) void
    // Writes `value` as 2 little-endian bytes to this address.
    + fn write_u16_le(value: u16) void
    // Writes `value` as 4 big-endian bytes to this address.
    + fn write_u32_be(value: u32) void
    // Writes `value` as 4 little-endian bytes to this address.
    + fn write_u32_le(value: u32) void
    // Writes `value` as 8 big-endian bytes to this address.
    + fn write_u64_be(value: u64) void
    // Writes `value` as 8 little-endian bytes to this address.
    + fn write_u64_le(value: u64) void
    // Stores the byte `value` at this address.
    + fn write_u8(value: u8) void
    // Writes `value` as text in `base` (2 to 16) to this address and returns the byte count.
    + fn write_uint_ascii(value: uint, base: u8 (10), lowercase: bool (false)) uint
    // Writes `value` as `size_of(uint)` big-endian bytes to this address.
    + fn write_uint_be(value: uint) void
    // Writes `value` as `size_of(uint)` little-endian bytes to this address.
    + fn write_uint_le(value: uint) void
}
```

```js
// A 16-bit unsigned integer.
+ class u16 {
    // Returns the absolute value. Unsigned values are returned unchanged.
    + fn abs() u16
    // Returns how many bytes `to_base_to_ptr` writes for this value in `base`, sign included.
    + fn character_length(base: u16) uint
    // Returns the value limited to the range `minimum` to `maximum`, both inclusive.
    + fn clamp(minimum: u16, maximum: u16) u16
    // Returns how many bits are one.
    + fn count_ones() uint
    // Returns true when `str` parses as an integer equal to this value.
    + fn equals_string(str: String) bool
    // Returns how many zero bits come before the highest one bit; the bit width for 0.
    + fn leading_zeros() uint
    // Returns the larger of `this` and `other`.
    + fn max(other: u16) u16
    // Returns the smaller of `this` and `other`.
    + fn min(other: u16) u16
    // Writes the value as text in `base` to stdout, without a newline.
    + fn print(base: u16) void
    // Returns a random value from the operating system's secure entropy source.
    + static fn random() u16
    // Reads a value from the first `size_of(SELF)` bytes of `from`, most significant first. Panics when `from` is shorter.
    + static fn read_big_endian(from: local &[u8]) u16
    // Reads a value from the first `size_of(SELF)` bytes of `from`, least significant first. Panics when `from` is shorter.
    + static fn read_little_endian(from: local &[u8]) u16
    // Rounds down, toward negative infinity, to a multiple of `modulo`; multiples are returned unchanged.
    + fn round_down(modulo: u16) u16
    // Rounds up, toward positive infinity, to a multiple of `modulo`; multiples are returned unchanged.
    + fn round_up(modulo: u16) u16
    // Returns the value as text in `base` (2 to 36), with a leading `-` when negative.
    + fn to_base(base: u16, lowercase: bool (false)) String
    // Writes the value as text in `base` into `buf` and returns the byte count.
    + fn to_base_in(base: u16, buf: local mut &[u8], lowercase: bool (false)) uint
    // Writes the value as text in `base` to `out` and returns the bytes written.
    + fn to_base_into(base: u16, out: Writer, lowercase: bool (false)) uint !io:IoError
    // Returns the value in hexadecimal without a `0x` prefix, e.g. `FF` or `-FF`.
    + fn to_hex(lowercase: bool (false)) String
    // Writes the hexadecimal text into `out` (at least `INT_TEXT_SIZE` bytes) and returns the byte count.
    + fn to_hex_in(out: local mut &[u8], lowercase: bool (false)) uint
    // Writes the hexadecimal text to `out` and returns the bytes written.
    + fn to_hex_into(out: Writer, lowercase: bool (false)) uint !io:IoError
    // Returns the value in decimal, with a leading `-` when negative.
    + fn to_string() String
    // Writes the decimal text into `out` (at least `INT_TEXT_SIZE` bytes) and returns the byte count.
    + fn to_string_in(out: local mut &[u8]) uint
    // Writes the decimal text to `out` and returns the bytes written.
    + fn to_string_into(out: Writer) uint !io:IoError
    // Returns how many zero bits come after the lowest one bit; the bit width for 0.
    + fn trailing_zeros() uint
    // Writes `value` to the first `size_of(SELF)` bytes of `to`, most significant first. Panics when `to` is shorter.
    + static fn write_big_endian(value: u16, to: local mut &[u8]) void
    // Writes `value` to the first `size_of(SELF)` bytes of `to`, least significant first. Panics when `to` is shorter.
    + static fn write_little_endian(value: u16, to: local mut &[u8]) void
}
```

```js
// A 32-bit unsigned integer.
+ class u32 {
    // Returns the absolute value. Unsigned values are returned unchanged.
    + fn abs() u32
    // Returns how many bytes `to_base_to_ptr` writes for this value in `base`, sign included.
    + fn character_length(base: u32) uint
    // Returns the value limited to the range `minimum` to `maximum`, both inclusive.
    + fn clamp(minimum: u32, maximum: u32) u32
    // Returns how many bits are one.
    + fn count_ones() uint
    // Returns true when `str` parses as an integer equal to this value.
    + fn equals_string(str: String) bool
    // Returns how many zero bits come before the highest one bit; the bit width for 0.
    + fn leading_zeros() uint
    // Returns the larger of `this` and `other`.
    + fn max(other: u32) u32
    // Returns the smaller of `this` and `other`.
    + fn min(other: u32) u32
    // Writes the value as text in `base` to stdout, without a newline.
    + fn print(base: u32) void
    // Returns a random value from the operating system's secure entropy source.
    + static fn random() u32
    // Reads a value from the first `size_of(SELF)` bytes of `from`, most significant first. Panics when `from` is shorter.
    + static fn read_big_endian(from: local &[u8]) u32
    // Reads a value from the first `size_of(SELF)` bytes of `from`, least significant first. Panics when `from` is shorter.
    + static fn read_little_endian(from: local &[u8]) u32
    // Rounds down, toward negative infinity, to a multiple of `modulo`; multiples are returned unchanged.
    + fn round_down(modulo: u32) u32
    // Rounds up, toward positive infinity, to a multiple of `modulo`; multiples are returned unchanged.
    + fn round_up(modulo: u32) u32
    // Returns the value as text in `base` (2 to 36), with a leading `-` when negative.
    + fn to_base(base: u32, lowercase: bool (false)) String
    // Writes the value as text in `base` into `buf` and returns the byte count.
    + fn to_base_in(base: u32, buf: local mut &[u8], lowercase: bool (false)) uint
    // Writes the value as text in `base` to `out` and returns the bytes written.
    + fn to_base_into(base: u32, out: Writer, lowercase: bool (false)) uint !io:IoError
    // Returns the value in hexadecimal without a `0x` prefix, e.g. `FF` or `-FF`.
    + fn to_hex(lowercase: bool (false)) String
    // Writes the hexadecimal text into `out` (at least `INT_TEXT_SIZE` bytes) and returns the byte count.
    + fn to_hex_in(out: local mut &[u8], lowercase: bool (false)) uint
    // Writes the hexadecimal text to `out` and returns the bytes written.
    + fn to_hex_into(out: Writer, lowercase: bool (false)) uint !io:IoError
    // Returns the value in decimal, with a leading `-` when negative.
    + fn to_string() String
    // Writes the decimal text into `out` (at least `INT_TEXT_SIZE` bytes) and returns the byte count.
    + fn to_string_in(out: local mut &[u8]) uint
    // Writes the decimal text to `out` and returns the bytes written.
    + fn to_string_into(out: Writer) uint !io:IoError
    // Returns how many zero bits come after the lowest one bit; the bit width for 0.
    + fn trailing_zeros() uint
    // Writes `value` to the first `size_of(SELF)` bytes of `to`, most significant first. Panics when `to` is shorter.
    + static fn write_big_endian(value: u32, to: local mut &[u8]) void
    // Writes `value` to the first `size_of(SELF)` bytes of `to`, least significant first. Panics when `to` is shorter.
    + static fn write_little_endian(value: u32, to: local mut &[u8]) void
}
```

```js
// A 64-bit unsigned integer.
+ class u64 {
    // Returns the absolute value. Unsigned values are returned unchanged.
    + fn abs() u64
    // Returns how many bytes `to_base_to_ptr` writes for this value in `base`, sign included.
    + fn character_length(base: u64) uint
    // Returns the value limited to the range `minimum` to `maximum`, both inclusive.
    + fn clamp(minimum: u64, maximum: u64) u64
    // Returns how many bits are one.
    + fn count_ones() uint
    // Returns true when `str` parses as an integer equal to this value.
    + fn equals_string(str: String) bool
    // Returns how many zero bits come before the highest one bit; the bit width for 0.
    + fn leading_zeros() uint
    // Returns the larger of `this` and `other`.
    + fn max(other: u64) u64
    // Returns the smaller of `this` and `other`.
    + fn min(other: u64) u64
    // Returns the full 128-bit product of this value and `other` as its high and low halves.
    + fn mul_wide(other: u64) (u64, u64)
    // Writes the value as text in `base` to stdout, without a newline.
    + fn print(base: u64) void
    // Returns a random value from the operating system's secure entropy source.
    + static fn random() u64
    // Reads a value from the first `size_of(SELF)` bytes of `from`, most significant first. Panics when `from` is shorter.
    + static fn read_big_endian(from: local &[u8]) u64
    // Reads a value from the first `size_of(SELF)` bytes of `from`, least significant first. Panics when `from` is shorter.
    + static fn read_little_endian(from: local &[u8]) u64
    // Rounds down, toward negative infinity, to a multiple of `modulo`; multiples are returned unchanged.
    + fn round_down(modulo: u64) u64
    // Rounds up, toward positive infinity, to a multiple of `modulo`; multiples are returned unchanged.
    + fn round_up(modulo: u64) u64
    // Returns the value as text in `base` (2 to 36), with a leading `-` when negative.
    + fn to_base(base: u64, lowercase: bool (false)) String
    // Writes the value as text in `base` into `buf` and returns the byte count.
    + fn to_base_in(base: u64, buf: local mut &[u8], lowercase: bool (false)) uint
    // Writes the value as text in `base` to `out` and returns the bytes written.
    + fn to_base_into(base: u64, out: Writer, lowercase: bool (false)) uint !io:IoError
    // Returns the value in hexadecimal without a `0x` prefix, e.g. `FF` or `-FF`.
    + fn to_hex(lowercase: bool (false)) String
    // Writes the hexadecimal text into `out` (at least `INT_TEXT_SIZE` bytes) and returns the byte count.
    + fn to_hex_in(out: local mut &[u8], lowercase: bool (false)) uint
    // Writes the hexadecimal text to `out` and returns the bytes written.
    + fn to_hex_into(out: Writer, lowercase: bool (false)) uint !io:IoError
    // Returns the value in decimal, with a leading `-` when negative.
    + fn to_string() String
    // Writes the decimal text into `out` (at least `INT_TEXT_SIZE` bytes) and returns the byte count.
    + fn to_string_in(out: local mut &[u8]) uint
    // Writes the decimal text to `out` and returns the bytes written.
    + fn to_string_into(out: Writer) uint !io:IoError
    // Returns how many zero bits come after the lowest one bit; the bit width for 0.
    + fn trailing_zeros() uint
    // Writes `value` to the first `size_of(SELF)` bytes of `to`, most significant first. Panics when `to` is shorter.
    + static fn write_big_endian(value: u64, to: local mut &[u8]) void
    // Writes `value` to the first `size_of(SELF)` bytes of `to`, least significant first. Panics when `to` is shorter.
    + static fn write_little_endian(value: u64, to: local mut &[u8]) void
}
```

```js
// An 8-bit unsigned integer, also used for bytes.
+ class u8 {
    // Returns the absolute value. Unsigned values are returned unchanged.
    + fn abs() u8
    // Returns how many bytes `to_base_to_ptr` writes for this value in `base`, sign included.
    + fn character_length(base: u8) uint
    // Returns the value limited to the range `minimum` to `maximum`, both inclusive.
    + fn clamp(minimum: u8, maximum: u8) u8
    // Returns how many bits are one.
    + fn count_ones() uint
    // Returns true when `str` parses as an integer equal to this value.
    + fn equals_string(str: String) bool
    // Returns the value (0 to 15) of a hex digit byte like `7`, `a` or `F`.
    + fn hex_byte_to_hex_value() u8
    // Returns true for the ASCII letters `a-z` and `A-Z`.
    + fn is_alpha() bool
    // Returns true for the ASCII letters and digits.
    + fn is_alpha_numeric() bool
    // Returns true for bytes below 128.
    + fn is_ascii() bool
    // Returns true for the ASCII hex digits `0-9`, `a-f` and `A-F`.
    + fn is_hex() bool
    // Returns true for HTML whitespace other than newlines: space, tab and form feed.
    + fn is_html_spacing() bool
    // Returns true for the HTML whitespace bytes: space, `\n`, `\r`, tab and form feed.
    + fn is_html_whitespace() bool
    // Returns true for the ASCII lowercase letters `a-z`.
    + fn is_lower() bool
    // Returns true for `\n` only.
    + fn is_newline() bool
    // Returns true for the ASCII digits `0-9`.
    + fn is_number() bool
    // Returns true for the ASCII octal digits `0-7`.
    + fn is_octal() bool
    // Returns true for a space or a tab.
    + fn is_space_or_tab() bool
    // Returns true for the ASCII uppercase letters `A-Z`.
    + fn is_upper() bool
    // Returns true for space, `\t`, `\n`, `\v`, `\f` and `\r`.
    + fn is_whitespace() bool
    // Returns how many zero bits come before the highest one bit; the bit width for 0.
    + fn leading_zeros() uint
    // Returns the larger of `this` and `other`.
    + fn max(other: u8) u8
    // Returns the smaller of `this` and `other`.
    + fn min(other: u8) u8
    // Writes the value as text in `base` to stdout, without a newline.
    + fn print(base: u8) void
    // Returns a random value from the operating system's secure entropy source.
    + static fn random() u8
    // Reads a value from the first `size_of(SELF)` bytes of `from`, most significant first. Panics when `from` is shorter.
    + static fn read_big_endian(from: local &[u8]) u8
    // Reads a value from the first `size_of(SELF)` bytes of `from`, least significant first. Panics when `from` is shorter.
    + static fn read_little_endian(from: local &[u8]) u8
    // Rounds down, toward negative infinity, to a multiple of `modulo`; multiples are returned unchanged.
    + fn round_down(modulo: u8) u8
    // Rounds up, toward positive infinity, to a multiple of `modulo`; multiples are returned unchanged.
    + fn round_up(modulo: u8) u8
    // Returns a one-byte `String` holding this byte.
    + fn to_ascii_string() String
    // Returns the value as text in `base` (2 to 36), with a leading `-` when negative.
    + fn to_base(base: u8, lowercase: bool (false)) String
    // Writes the value as text in `base` into `buf` and returns the byte count.
    + fn to_base_in(base: u8, buf: local mut &[u8], lowercase: bool (false)) uint
    // Writes the value as text in `base` to `out` and returns the bytes written.
    + fn to_base_into(base: u8, out: Writer, lowercase: bool (false)) uint !io:IoError
    // Returns the value in hexadecimal without a `0x` prefix, e.g. `FF` or `-FF`.
    + fn to_hex(lowercase: bool (false)) String
    // Writes the hexadecimal text into `out` (at least `INT_TEXT_SIZE` bytes) and returns the byte count.
    + fn to_hex_in(out: local mut &[u8], lowercase: bool (false)) uint
    // Writes the hexadecimal text to `out` and returns the bytes written.
    + fn to_hex_into(out: Writer, lowercase: bool (false)) uint !io:IoError
    // Returns the value in decimal, with a leading `-` when negative.
    + fn to_string() String
    // Writes the decimal text into `out` (at least `INT_TEXT_SIZE` bytes) and returns the byte count.
    + fn to_string_in(out: local mut &[u8]) uint
    // Writes the decimal text to `out` and returns the bytes written.
    + fn to_string_into(out: Writer) uint !io:IoError
    // Returns how many zero bits come after the lowest one bit; the bit width for 0.
    + fn trailing_zeros() uint
    // Returns the byte an escape letter stands for, e.g. `n` gives `\n`.
    + fn unescape() u8
    // Writes `value` to the first `size_of(SELF)` bytes of `to`, most significant first. Panics when `to` is shorter.
    + static fn write_big_endian(value: u8, to: local mut &[u8]) void
    // Writes `value` to the first `size_of(SELF)` bytes of `to`, least significant first. Panics when `to` is shorter.
    + static fn write_little_endian(value: u8, to: local mut &[u8]) void
}
```

```js
// An unsigned integer as wide as a pointer: 64 bits on 64-bit targets, 32 on 32-bit ones.
+ class uint {
    // Returns the absolute value. Unsigned values are returned unchanged.
    + fn abs() uint
    // Returns how many bytes `to_base_to_ptr` writes for this value in `base`, sign included.
    + fn character_length(base: uint) uint
    // Returns `this + other`, throwing `range` instead of wrapping on overflow.
    + fn checked_add(other: uint) uint !LookupError
    // Returns `this * other`, throwing `range` instead of wrapping on overflow.
    + fn checked_multiply(other: uint) uint !LookupError
    // Returns the value limited to the range `minimum` to `maximum`, both inclusive.
    + fn clamp(minimum: uint, maximum: uint) uint
    // Returns how many bits are one.
    + fn count_ones() uint
    // Returns true when `str` parses as an integer equal to this value.
    + fn equals_string(str: String) bool
    // Returns how many zero bits come before the highest one bit; the bit width for 0.
    + fn leading_zeros() uint
    // Returns the larger of `this` and `other`.
    + fn max(other: uint) uint
    // Returns the smaller of `this` and `other`.
    + fn min(other: uint) uint
    // Returns the full 128-bit product of this value and `other` as its high and low halves.
    + fn mul_wide(other: uint) (u64, u64)
    // Writes the value as text in `base` to stdout, without a newline.
    + fn print(base: uint) void
    // Returns a random value from the operating system's secure entropy source.
    + static fn random() uint
    // Reads a value from the first `size_of(SELF)` bytes of `from`, most significant first. Panics when `from` is shorter.
    + static fn read_big_endian(from: local &[u8]) uint
    // Reads a value from the first `size_of(SELF)` bytes of `from`, least significant first. Panics when `from` is shorter.
    + static fn read_little_endian(from: local &[u8]) uint
    // Rounds down, toward negative infinity, to a multiple of `modulo`; multiples are returned unchanged.
    + fn round_down(modulo: uint) uint
    // Rounds up, toward positive infinity, to a multiple of `modulo`; multiples are returned unchanged.
    + fn round_up(modulo: uint) uint
    // Returns the value as text in `base` (2 to 36), with a leading `-` when negative.
    + fn to_base(base: uint, lowercase: bool (false)) String
    // Writes the value as text in `base` into `buf` and returns the byte count.
    + fn to_base_in(base: uint, buf: local mut &[u8], lowercase: bool (false)) uint
    // Writes the value as text in `base` to `out` and returns the bytes written.
    + fn to_base_into(base: uint, out: Writer, lowercase: bool (false)) uint !io:IoError
    // Returns the value in hexadecimal without a `0x` prefix, e.g. `FF` or `-FF`.
    + fn to_hex(lowercase: bool (false)) String
    // Writes the hexadecimal text into `out` (at least `INT_TEXT_SIZE` bytes) and returns the byte count.
    + fn to_hex_in(out: local mut &[u8], lowercase: bool (false)) uint
    // Writes the hexadecimal text to `out` and returns the bytes written.
    + fn to_hex_into(out: Writer, lowercase: bool (false)) uint !io:IoError
    // Returns the value in decimal, with a leading `-` when negative.
    + fn to_string() String
    // Writes the decimal text into `out` (at least `INT_TEXT_SIZE` bytes) and returns the byte count.
    + fn to_string_in(out: local mut &[u8]) uint
    // Writes the decimal text to `out` and returns the bytes written.
    + fn to_string_into(out: Writer) uint !io:IoError
    // Returns how many zero bits come after the lowest one bit; the bit width for 0.
    + fn trailing_zeros() uint
    // Writes `value` to the first `size_of(SELF)` bytes of `to`, most significant first. Panics when `to` is shorter.
    + static fn write_big_endian(value: uint, to: local mut &[u8]) void
    // Writes `value` to the first `size_of(SELF)` bytes of `to`, least significant first. Panics when `to` is shorter.
    + static fn write_little_endian(value: uint, to: local mut &[u8]) void
}
```

## Globals for 'core'

```js
// The number of `lock` blocks held on this thread, by any of its coroutines.
~+ global held_locks : uint
```

# coro

## Aliases for 'coro'

```js
// The stack size in bytes of the program's main coroutine: 8 MiB, like a native main thread.
+ value MAIN_STACK_SIZE (8 * 1024 * 1024)
```

## Functions for 'coro'

```js
// Waits until `coro` has finished; returns at once when it already has.
+ fn await_coro(coro: Coro) void
// Moves the current coroutine to the back of the run queue and suspends it.
+ fn await_last() void
// Yields the current coroutine once it has run for at least `slice_ms` milliseconds since its last resume or yield, and returns whether it yielded.
+ fn makeway(slice_ms: uint (5)) bool
// Releases the coroutine stacks this thread keeps for reuse; called when the thread stops.
+ fn stack_cache_release() void
// Takes the calling thread's alternate signal stack down; the runtime calls it at thread end.
+ fn stack_guard_free() void
// Sets up stack-overflow reporting for the calling thread; the runtime calls it at thread start.
+ fn stack_guard_init(is_main: bool, stack_low: uint) void
```

## Globals for 'coro'

```js
// The stack size in bytes for the next coroutine created on this thread; 0 uses the default.
+ global next_stack_size : uint
```

# crypto

## Aliases for 'crypto'

```js
// Buffer size required by `argon2id_hash_in` for PHC-formatted Argon2id hashes.
+ value ARGON2_HASH_TEXT_SIZE (128)
// Length in bytes of a bcrypt hash string (`$2a$...`, 60 bytes).
+ value BCRYPT_HASH_SIZE (60)
// The nonce size in bytes of every `Cipher`.
+ value CIPHER_NONCE_SIZE (12)
// The size in bytes of the authentication tag every `Cipher` appends.
+ value CIPHER_TAG_SIZE (16)
type c_long (int)
```

## Enums for 'crypto'

```js
// An authenticated encryption algorithm (AEAD) for `encrypt` and `decrypt`.
+ enum Cipher { aes_128_gcm, aes_256_gcm, chacha20_poly1305 }
// An elliptic curve for ECDSA keys: NIST P-256, P-384 or P-521.
+ enum Curve { p256, p384, p521 }
// The hash functions available through `hasher`, `hash` and `Hmac`.
+ enum HashAlgorithm { md5, sha1, sha256, sha384, sha512 }
// The kind of a `PrivateKey` or `PublicKey`.
+ enum KeyType { rsa, ec, ed25519 }
// How `PrivateKey.sign` and `PublicKey.verify` hash and pad.
+ enum SignatureAlgorithm { ed25519, ecdsa_sha256, ecdsa_sha384, ecdsa_sha512, rsa_pkcs1_sha256, rsa_pkcs1_sha384, rsa_pkcs1_sha512, rsa_pss_sha256, rsa_pss_sha384, rsa_pss_sha512 }
```

## Functions for 'crypto'

```js
// Derives `length` raw bytes using Argon2id (RFC 9106 v1.3).
+ fn argon2id(password: local &[u8], salt: local &[u8], memory_kib: uint (65536), iterations: uint (3), parallelism: uint (1), length: uint (32)) String !CryptoError
// Hashes `password` with Argon2id and a fresh 16-byte random salt in PHC string format.
+ fn argon2id_hash(password: local &[u8], memory_kib: uint (19456), iterations: uint (2), parallelism: uint (1)) String !CryptoError
// Hashes `password` with Argon2id in PHC string format into `out` and returns the bytes written.
+ fn argon2id_hash_in(password: local &[u8], out: local mut &[u8], memory_kib: uint (19456), iterations: uint (2), parallelism: uint (1)) uint !CryptoError
// Hashes `password` with Argon2id in PHC string format to `out` and returns the bytes written.
+ fn argon2id_hash_into(password: local &[u8], out: Writer, memory_kib: uint (19456), iterations: uint (2), parallelism: uint (1)) uint !CryptoError
// Derives `length` raw bytes using Argon2id into `out` and returns `length`.
+ fn argon2id_in(password: local &[u8], salt: local &[u8], out: local mut &[u8], memory_kib: uint (65536), iterations: uint (3), parallelism: uint (1), length: uint (32)) uint !CryptoError
// Derives `length` raw bytes using Argon2id to `out` and returns `length`.
+ fn argon2id_into(password: local &[u8], salt: local &[u8], out: Writer, memory_kib: uint (65536), iterations: uint (3), parallelism: uint (1), length: uint (32)) uint !CryptoError
// Returns whether `password` matches an Argon2id PHC string (`$argon2id$v=19$...`).
+ fn argon2id_verify(password: local &[u8], encoded: local &[u8]) bool
// Decodes standard base64 (`+` and `/`) into the raw bytes it represents.
+ fn base64_decode(data: local &[u8]) String !CryptoError
// Decodes standard base64 into `out` and returns the bytes written.
+ fn base64_decode_in(data: local &[u8], out: local mut &[u8]) uint !CryptoError
// Decodes standard base64 into `out` and returns the bytes written.
+ fn base64_decode_into(data: local &[u8], out: Writer) uint !CryptoError
// Returns the most bytes that `length` base64 characters can decode to.
+ fn base64_decoded_size(length: uint) uint
// Returns `data` encoded as standard base64 (`+` and `/`), `=` padded, without line breaks.
+ fn base64_encode(data: local &[u8]) String
// Writes `data` encoded as standard padded base64 into `out` and returns the bytes written.
+ fn base64_encode_in(data: local &[u8], out: local mut &[u8]) uint
// Writes `data` encoded as standard padded base64 to `out` and returns the bytes written.
+ fn base64_encode_into(data: local &[u8], out: Writer) uint !io:IoError
// Returns the number of base64 characters that encode `length` bytes, padding included.
+ fn base64_encoded_size(length: uint) uint
// Decodes URL-safe base64 (`-` and `_`), with or without `=` padding.
+ fn base64url_decode(text: local &[u8]) String !CryptoError
// Decodes URL-safe base64 into `out` and returns the bytes written, like `base64url_decode` without allocating.
+ fn base64url_decode_in(text: local &[u8], out: local mut &[u8]) uint !CryptoError
// Decodes URL-safe base64 to `out` and returns the bytes written.
+ fn base64url_decode_into(text: local &[u8], out: Writer) uint !CryptoError
// Returns `data` encoded as URL-safe base64 (`-` and `_`) without `=` padding, the form JWT, JWK and WebAuthn use.
+ fn base64url_encode(data: local &[u8]) String
// Writes `data` encoded as URL-safe base64 (`-` and `_`) without `=` padding into `out` and returns the bytes written.
+ fn base64url_encode_in(data: local &[u8], out: local mut &[u8]) uint
// Writes `data` encoded as URL-safe base64 without `=` padding to `out` and returns the bytes written.
+ fn base64url_encode_into(data: local &[u8], out: Writer) uint !io:IoError
// Returns the number of URL-safe unpadded base64 characters that encode `length` bytes.
+ fn base64url_encoded_size(length: uint) uint
// Computes the 60-character `$2a$` bcrypt hash of `password` with the given `salt` and `cost`.
+ fn bcrypt(password: local &[u8], salt: local &[u8], cost: uint) String !CryptoError
// Hashes `password` with bcrypt and a fresh random salt, for storing credentials.
+ fn bcrypt_hash(password: local &[u8], cost: uint (12)) String !CryptoError
// Hashes `password` with bcrypt and a fresh random salt into `out` and returns the bytes written (60).
+ fn bcrypt_hash_in(password: local &[u8], out: local mut &[u8], cost: uint (12)) uint !CryptoError
// Hashes `password` with bcrypt and a fresh random salt to `out` and returns the bytes written (60).
+ fn bcrypt_hash_into(password: local &[u8], out: Writer, cost: uint (12)) uint !CryptoError
// Computes the bcrypt hash of `password` with `salt` and `cost` into `out` and returns the bytes written (60).
+ fn bcrypt_in(password: local &[u8], salt: local &[u8], cost: uint, out: local mut &[u8]) uint !CryptoError
// Computes the bcrypt hash of `password` with `salt` and `cost` to `out` and returns the bytes written (60).
+ fn bcrypt_into(password: local &[u8], salt: local &[u8], cost: uint, out: Writer) uint !CryptoError
// Returns whether `password` matches the bcrypt `hash` string.
+ fn bcrypt_verify(password: local &[u8], hash: local &[u8]) bool
// Returns the key size in bytes that `cipher` takes: 16 for AES-128-GCM, 32 for the others.
+ fn cipher_key_size(cipher: Cipher) uint
// Returns whether `a` and `b` hold the same bytes, in time that depends only on their length.
+ fn constant_time_equals(a: local &[u8], b: local &[u8]) bool
// Decrypts `ciphertext`, as returned by `encrypt`, with the same `key`, `nonce` and `aad`.
+ fn decrypt(ciphertext: local &[u8], cipher: Cipher, key: local &[u8], nonce: local &[u8], aad: local &[u8] ("")) String !CipherError
// Decrypts `ciphertext` into `out` and returns the plaintext length (`ciphertext.length - CIPHER_TAG_SIZE`).
+ fn decrypt_in(ciphertext: local &[u8], cipher: Cipher, key: local &[u8], nonce: local &[u8], out: local mut &[u8], aad: local &[u8] ("")) uint !CipherError
// Returns the digest size in bytes of `algorithm`.
+ fn digest_size(algorithm: HashAlgorithm) uint
// Converts a fixed-size ECDSA signature (`r` and `s` side by side, as in JWT) into the DER form `verify` takes.
+ fn ecdsa_signature_from_raw(raw: local &[u8]) String !KeyError
// Converts a DER encoded ECDSA signature, as `sign` returns it, into the fixed-size form JWT and WebCrypto use: `r` and `s` side by side, each as long as the curve's size.
+ fn ecdsa_signature_to_raw(der: local &[u8], curve: Curve) String !KeyError
// Encrypts `plaintext` with `key` and the 12-byte `nonce`, and returns the ciphertext with the 16-byte tag appended.
+ fn encrypt(plaintext: local &[u8], cipher: Cipher, key: local &[u8], nonce: local &[u8], aad: local &[u8] ("")) String !CipherError
// Encrypts `plaintext` into `out` (ciphertext followed by the 16-byte tag) and returns the bytes written (`plaintext.length + CIPHER_TAG_SIZE`).
+ fn encrypt_in(plaintext: local &[u8], cipher: Cipher, key: local &[u8], nonce: local &[u8], out: local mut &[u8], aad: local &[u8] ("")) uint !CipherError
// Returns the raw digest of `data` as binary bytes (not text).
+ fn hash(data: local &[u8], algorithm: HashAlgorithm) String
// Returns the digest of `data` as lowercase hex.
+ fn hash_hex(data: local &[u8], algorithm: HashAlgorithm) String
// Writes the digest of `data` as lowercase hex into `out` and returns the bytes written.
+ fn hash_hex_in(data: local &[u8], algorithm: HashAlgorithm, out: local mut &[u8]) uint
// Writes the digest of `data` as lowercase hex to `out` and returns the bytes written.
+ fn hash_hex_into(data: local &[u8], algorithm: HashAlgorithm, out: Writer) uint !io:IoError
// Writes the raw digest of `data` into `out` and returns the bytes written.
+ fn hash_in(data: local &[u8], algorithm: HashAlgorithm, out: local mut &[u8]) uint
// Writes the raw digest of `data` to `out` and returns the bytes written.
+ fn hash_into(data: local &[u8], algorithm: HashAlgorithm, out: Writer) uint !io:IoError
// Returns a fresh `Hasher` for `algorithm`.
+ fn hasher(algorithm: HashAlgorithm) Hasher
// Decodes hex text (either case) into the raw bytes it represents.
+ fn hex_decode(text: local &[u8]) String !CryptoError
// Decodes hex text (either case) into `out` and returns the bytes written.
+ fn hex_decode_in(text: local &[u8], out: local mut &[u8]) uint !CryptoError
// Decodes hex text (either case) into `out` and returns the bytes written.
+ fn hex_decode_into(text: local &[u8], out: Writer) uint !CryptoError
// Returns `data` encoded as lowercase hex, two characters per byte.
+ fn hex_encode(data: local &[u8]) String
// Writes `data` as lowercase hex into `out` and returns the bytes written.
+ fn hex_encode_in(data: local &[u8], out: local mut &[u8]) uint
// Writes `data` as lowercase hex to `out` and returns the bytes written.
+ fn hex_encode_into(data: local &[u8], out: Writer) uint !io:IoError
// Derives `length` bytes from `ikm` with HKDF (RFC 5869): extract with `salt`, expand with `info`.
+ fn hkdf(ikm: local &[u8], algorithm: HashAlgorithm, salt: local &[u8], info: local &[u8], length: uint) String !CryptoError
// Returns `length` bytes of HKDF-Expand (RFC 5869) output from the pseudorandom key `prk`.
+ fn hkdf_expand(prk: local &[u8], algorithm: HashAlgorithm, info: local &[u8], length: uint) String !CryptoError
// Writes `length` bytes of HKDF-Expand output into `out` and returns `length`.
+ fn hkdf_expand_in(prk: local &[u8], algorithm: HashAlgorithm, info: local &[u8], out: local mut &[u8], length: uint) uint !CryptoError
// Writes `length` bytes of HKDF-Expand output to `out` and returns `length`.
+ fn hkdf_expand_into(prk: local &[u8], algorithm: HashAlgorithm, info: local &[u8], out: Writer, length: uint) uint !CryptoError
// Returns the HKDF-Extract (RFC 5869) pseudorandom key of `ikm` under `salt`.
+ fn hkdf_extract(ikm: local &[u8], algorithm: HashAlgorithm, salt: local &[u8]) String
// Writes the HKDF-Extract pseudorandom key of `ikm` under `salt` into `out` and returns its size.
+ fn hkdf_extract_in(ikm: local &[u8], algorithm: HashAlgorithm, salt: local &[u8], out: local mut &[u8]) uint
// Writes the HKDF-Extract pseudorandom key of `ikm` under `salt` to `out` and returns its size.
+ fn hkdf_extract_into(ikm: local &[u8], algorithm: HashAlgorithm, salt: local &[u8], out: Writer) uint !io:IoError
// Derives `length` bytes from `ikm` with HKDF into `out` and returns `length`.
+ fn hkdf_in(ikm: local &[u8], algorithm: HashAlgorithm, salt: local &[u8], info: local &[u8], out: local mut &[u8], length: uint) uint !CryptoError
// Derives `length` bytes from `ikm` with HKDF to `out` and returns `length`.
+ fn hkdf_into(ikm: local &[u8], algorithm: HashAlgorithm, salt: local &[u8], info: local &[u8], out: Writer, length: uint) uint !CryptoError
// Returns the MD5 digest of `data` as lowercase hex.
+ fn md5_hex(data: local &[u8]) String
// Writes the MD5 digest of `data` as hex into `out`; see `hash_hex_in`.
+ fn md5_hex_in(data: local &[u8], out: local mut &[u8]) uint
// Writes the MD5 digest of `data` as lowercase hex to `out`; returns the bytes written.
+ fn md5_hex_into(data: local &[u8], out: Writer) uint !io:IoError
// Derives `length` bytes from `password` and `salt` with PBKDF2-HMAC (RFC 8018).
+ fn pbkdf2(password: local &[u8], algorithm: HashAlgorithm, salt: local &[u8], iterations: uint, length: uint) String !CryptoError
// Derives `length` bytes with PBKDF2-HMAC into `out` and returns `length`.
+ fn pbkdf2_in(password: local &[u8], algorithm: HashAlgorithm, salt: local &[u8], iterations: uint, out: local mut &[u8], length: uint) uint !CryptoError
// Derives `length` bytes with PBKDF2-HMAC to `out` and returns `length`.
+ fn pbkdf2_into(password: local &[u8], algorithm: HashAlgorithm, salt: local &[u8], iterations: uint, out: Writer, length: uint) uint !CryptoError
// Returns a string of `length` cryptographically secure random bytes.
+ fn random_bytes(length: uint) String
// Fills all of `out` with cryptographically secure random bytes and returns its length.
+ fn random_bytes_in(out: local mut &[u8]) uint
// Writes `length` cryptographically secure random bytes to `out`; returns the bytes written.
+ fn random_bytes_into(out: Writer, length: uint) uint !io:IoError
// Encrypts `plaintext` with AES-256-GCM under the 32-byte `key` and a random nonce, and returns the nonce, ciphertext and tag together, ready for `unseal`.
+ fn seal(plaintext: local &[u8], key: local &[u8], aad: local &[u8] ("")) String !CipherError
// Encrypts `plaintext` with AES-256-GCM and a random nonce into `out` (nonce + ciphertext + tag) and returns the bytes written (`plaintext.length + CIPHER_NONCE_SIZE + CIPHER_TAG_SIZE`).
+ fn seal_in(plaintext: local &[u8], key: local &[u8], out: local mut &[u8], aad: local &[u8] ("")) uint !CipherError
// Returns the SHA-1 digest of `data` as lowercase hex.
+ fn sha1_hex(data: local &[u8]) String
// Writes the SHA-1 digest of `data` as hex into `out`; see `hash_hex_in`.
+ fn sha1_hex_in(data: local &[u8], out: local mut &[u8]) uint
// Writes the SHA-1 digest of `data` as lowercase hex to `out`; returns the bytes written.
+ fn sha1_hex_into(data: local &[u8], out: Writer) uint !io:IoError
// Returns the SHA-256 digest of `data` as lowercase hex.
+ fn sha256_hex(data: local &[u8]) String
// Writes the SHA-256 digest of `data` as hex into `out`; see `hash_hex_in`.
+ fn sha256_hex_in(data: local &[u8], out: local mut &[u8]) uint
// Writes the SHA-256 digest of `data` as lowercase hex to `out`; returns the bytes written.
+ fn sha256_hex_into(data: local &[u8], out: Writer) uint !io:IoError
// Returns the SHA-384 digest of `data` as lowercase hex.
+ fn sha384_hex(data: local &[u8]) String
// Writes the SHA-384 digest of `data` as hex into `out`; see `hash_hex_in`.
+ fn sha384_hex_in(data: local &[u8], out: local mut &[u8]) uint
// Writes the SHA-384 digest of `data` as lowercase hex to `out`; returns the bytes written.
+ fn sha384_hex_into(data: local &[u8], out: Writer) uint !io:IoError
// Returns the raw 32-byte SHA3-256 digest of `data`.
+ fn sha3_256(data: local &[u8]) String
// Returns the SHA3-256 digest of `data` as 64 lowercase hex characters.
+ fn sha3_256_hex(data: local &[u8]) String
// Writes the SHA3-256 digest of `data` as 64 lowercase hex characters into `out` and returns 64.
+ fn sha3_256_hex_in(data: local &[u8], out: local mut &[u8]) uint
// Writes the SHA3-256 digest of `data` as 64 lowercase hex characters to `out` and returns 64.
+ fn sha3_256_hex_into(data: local &[u8], out: Writer) uint !io:IoError
// Writes the raw 32-byte SHA3-256 digest of `data` into `out` and returns 32.
+ fn sha3_256_in(data: local &[u8], out: local mut &[u8]) uint
// Writes the raw 32-byte SHA3-256 digest of `data` to `out` and returns 32.
+ fn sha3_256_into(data: local &[u8], out: Writer) uint !io:IoError
// Returns the raw 64-byte SHA3-512 digest of `data`.
+ fn sha3_512(data: local &[u8]) String
// Returns the SHA3-512 digest of `data` as 128 lowercase hex characters.
+ fn sha3_512_hex(data: local &[u8]) String
// Writes the SHA3-512 digest of `data` as 128 lowercase hex characters into `out` and returns 128.
+ fn sha3_512_hex_in(data: local &[u8], out: local mut &[u8]) uint
// Writes the SHA3-512 digest of `data` as 128 lowercase hex characters to `out` and returns 128.
+ fn sha3_512_hex_into(data: local &[u8], out: Writer) uint !io:IoError
// Writes the raw 64-byte SHA3-512 digest of `data` into `out` and returns 64.
+ fn sha3_512_in(data: local &[u8], out: local mut &[u8]) uint
// Writes the raw 64-byte SHA3-512 digest of `data` to `out` and returns 64.
+ fn sha3_512_into(data: local &[u8], out: Writer) uint !io:IoError
// Returns the SHA-512 digest of `data` as lowercase hex.
+ fn sha512_hex(data: local &[u8]) String
// Writes the SHA-512 digest of `data` as hex into `out`; see `hash_hex_in`.
+ fn sha512_hex_in(data: local &[u8], out: local mut &[u8]) uint
// Writes the SHA-512 digest of `data` as lowercase hex to `out`; returns the bytes written.
+ fn sha512_hex_into(data: local &[u8], out: Writer) uint !io:IoError
// Decrypts what `seal` returned, with the same `key` and `aad`.
+ fn unseal(sealed: local &[u8], key: local &[u8], aad: local &[u8] ("")) String !CipherError
// Decrypts what `seal` returned into `out` and returns the plaintext length.
+ fn unseal_in(sealed: local &[u8], key: local &[u8], out: local mut &[u8], aad: local &[u8] ("")) uint !CipherError
// Overwrites every byte of `buf` with zero in a way the compiler will not optimize away.
+ fn zero_bytes(buf: local mut &[u8]) void
```

## Classes for 'crypto'

```js
// A pre-keyed AEAD cipher context that reuses its key schedule across many messages.
+ class Aead {
    // Decrypts `ciphertext` with `nonce` and `aad`.
    + fn decrypt(ciphertext: local &[u8], nonce: local &[u8], aad: local &[u8] ("")) String !CipherError
    // Decrypts `ciphertext` into `out` and returns the plaintext length.
    + fn decrypt_in(ciphertext: local &[u8], nonce: local &[u8], out: local mut &[u8], aad: local &[u8] ("")) uint !CipherError
    // Encrypts `plaintext` with `nonce` and `aad`, returning ciphertext + 16-byte tag.
    + fn encrypt(plaintext: local &[u8], nonce: local &[u8], aad: local &[u8] ("")) String !CipherError
    // Encrypts `plaintext` into `out` and returns `plaintext.length + CIPHER_TAG_SIZE`.
    + fn encrypt_in(plaintext: local &[u8], nonce: local &[u8], out: local mut &[u8], aad: local &[u8] ("")) uint !CipherError
    // Creates a pre-keyed AEAD instance for `cipher` and `key`.
    + static fn new(cipher: Cipher, key: local &[u8]) Aead !CipherError
    // Encrypts `plaintext` with a random 12-byte nonce, returning nonce + ciphertext + tag.
    + fn seal(plaintext: local &[u8], aad: local &[u8] ("")) String !CipherError
    // Encrypts `plaintext` with a random 12-byte nonce into `out`, returning total bytes written.
    + fn seal_in(plaintext: local &[u8], out: local mut &[u8], aad: local &[u8] ("")) uint !CipherError
    // Decrypts what `seal` returned with `aad`.
    + fn unseal(sealed: local &[u8], aad: local &[u8] ("")) String !CipherError
    // Decrypts what `seal` returned into `out` and returns the plaintext length.
    + fn unseal_in(sealed: local &[u8], out: local mut &[u8], aad: local &[u8] ("")) uint !CipherError
}
```

```js
// A streaming BLAKE2b hash with a digest of 1 to 64 bytes and an optional key.
+ class Blake2b is Hasher {
    // Returns the BLAKE2b block size in bytes (128).
    + fn block_size() uint
    // Returns the configured digest size in bytes (1 to 64).
    + fn digest_size() uint
    // Writes the `hash_size`-byte digest to the start of `out` and returns `hash_size`.
    + fn finish(out: local mut &[u8]) uint
    // Returns the raw `hash_size`-byte BLAKE2b digest of `data` (64 bytes by default).
    + static fn hash(data: local &[u8], hash_size: uint (64), key: ?local &[u8] (null)) String !CryptoError
    // Returns the 64-byte BLAKE2b digest of `data` as 128 hex characters.
    + static fn hash_hex(data: local &[u8], key: ?local &[u8] (null), lowercase: bool (true)) String !CryptoError
    // Writes the 64-byte BLAKE2b digest of `data` as 128 hex characters into `out` and returns 128.
    + static fn hash_hex_in(data: local &[u8], out: local mut &[u8], key: ?local &[u8] (null), lowercase: bool (true)) uint !CryptoError
    // Writes the 64-byte BLAKE2b digest of `data` as 128 hex characters to `out` and returns 128.
    + static fn hash_hex_into(data: local &[u8], out: Writer, key: ?local &[u8] (null), lowercase: bool (true)) uint !CryptoError
    // Writes the raw `hash_size`-byte BLAKE2b digest of `data` into `out` and returns `hash_size`.
    + static fn hash_in(data: local &[u8], out: local mut &[u8], hash_size: uint (64), key: ?local &[u8] (null)) uint !CryptoError
    // Writes the raw `hash_size`-byte BLAKE2b digest of `data` to `out` and returns `hash_size`.
    + static fn hash_into(data: local &[u8], out: Writer, hash_size: uint (64), key: ?local &[u8] (null)) uint !CryptoError
    // Returns a BLAKE2b hasher producing `hash_size` bytes, keyed with `key` when given.
    + static fn new(hash_size: uint (64), key: ?local &[u8] (null)) Blake2b !CryptoError
    // Resets the hasher to its initial state (preserving its digest size and key).
    + fn reset() void
    // Feeds more input into the hash.
    + fn update(data: local &[u8]) void
}
```

```js
// Thrown by `encrypt`, `decrypt`, `seal` and `unseal`.
+ union CipherError {
    invalid_input
    auth
    failed

    + fn to_string() String
}
```

```js
// Thrown by the decoders, password hashes and key derivation functions of `crypto`.
+ union CryptoError {
    invalid_input
    write

    + fn to_string() String
}
```

```js
// A streaming hash function: feed input with `update`, then read the digest with `finish`.
+ interface Hasher {
    // Returns the size in bytes of the blocks the hash function processes (64 or 128).
    + fn block_size() uint
    // Returns the digest size in bytes.
    + fn digest_size() uint
    // Writes the digest into `out` and returns its size in bytes.
    + fn finish(out: local mut &[u8]) uint
    // Returns the hasher to its initial state, discarding all input fed so far.
    + fn reset() void
    // Feeds more input into the hash.
    + fn update(data: local &[u8]) void
}
```

```js
// A streaming HMAC (RFC 2104) over any `HashAlgorithm`, usable wherever a `Hasher` is.
+ class Hmac is Hasher {
    // Returns the block size in bytes of the underlying hash.
    + fn block_size() uint
    // Returns the MAC size in bytes, the digest size of the underlying hash.
    + fn digest_size() uint
    // Writes the MAC into `out` and returns its size in bytes.
    + fn finish(out: local mut &[u8]) uint
    // Returns an HMAC ready for input, keyed with `key`.
    + static fn new(algorithm: HashAlgorithm, key: local &[u8]) Hmac
    // Discards all input and starts a new MAC with the same key.
    + fn reset() void
    // Returns the raw MAC of `data` under `key` as binary bytes (not text).
    + static fn sign(data: local &[u8], algorithm: HashAlgorithm, key: local &[u8]) String
    // Returns the MAC of `data` under `key` as lowercase hex.
    + static fn sign_hex(data: local &[u8], algorithm: HashAlgorithm, key: local &[u8]) String
    // Writes the MAC of `data` under `key` as lowercase hex into `out` and returns the bytes written.
    + static fn sign_hex_in(data: local &[u8], algorithm: HashAlgorithm, key: local &[u8], out: local mut &[u8]) uint
    // Writes the MAC of `data` under `key` as lowercase hex to `out` and returns the bytes written.
    + static fn sign_hex_into(data: local &[u8], algorithm: HashAlgorithm, key: local &[u8], out: Writer) uint !io:IoError
    // Writes the raw MAC of `data` under `key` into `out` and returns the bytes written.
    + static fn sign_in(data: local &[u8], algorithm: HashAlgorithm, key: local &[u8], out: local mut &[u8]) uint
    // Writes the raw MAC of `data` under `key` to `out` and returns the bytes written.
    + static fn sign_into(data: local &[u8], algorithm: HashAlgorithm, key: local &[u8], out: Writer) uint !io:IoError
    // Feeds more input into the MAC.
    + fn update(data: local &[u8]) void
    // Returns whether `mac` is the raw MAC of `data` under `key`, compared in constant time.
    + static fn verify(data: local &[u8], mac: local &[u8], algorithm: HashAlgorithm, key: local &[u8]) bool
}
```

```js
// Thrown by `PrivateKey`, `PublicKey` and the ECDSA signature conversions.
+ union KeyError {
    invalid_input
    key
    failed

    + fn to_string() String
}
```

```js
+ class Md5 is Hasher, KeyedHasher {
    // Returns 64, the MD5 block size in bytes.
    + fn block_size() uint
    // Returns 16, the MD5 digest size in bytes.
    + fn digest_size() uint
    // Writes the 16-byte digest into `out` and returns 16.
    + fn finish(out: local mut &[u8]) uint
    // Returns the hasher to its initial state, discarding all input fed so far.
    + fn reset() void
    // Feeds more input into the hash.
    + fn update(data: local &[u8]) void
}
```

```js
// A private key for signing: RSA, ECDSA or Ed25519.
+ class PrivateKey {
    // Returns the key size in bits: the modulus for RSA, the curve size for EC, 253 for Ed25519.
    + fn bits() uint
    // Derives a shared secret with `peer` using ECDH (P-256, P-384, or P-521).
    + fn derive_secret(peer: PublicKey) String !KeyError
    // Reads a DER private key, PKCS#8 or the older RSA and EC forms.
    + static fn from_der(der: local &[u8]) PrivateKey !KeyError
    // Returns the Ed25519 key whose 32-byte private seed is `seed`.
    + static fn from_ed25519_seed(seed: local &[u8]) PrivateKey !KeyError
    // Reads a PEM private key: PKCS#8 (`BEGIN PRIVATE KEY`, or `ENCRYPTED PRIVATE KEY` with `password`) or the older RSA and EC forms.
    + static fn from_pem(pem: local &[u8], password: ?String (null)) PrivateKey !KeyError
    // Generates an ECDSA key on `curve`.
    + static fn generate_ec(curve: Curve (Curve.p256)) PrivateKey !KeyError
    // Generates an Ed25519 key.
    + static fn generate_ed25519() PrivateKey !KeyError
    // Generates an RSA key of `bits` bits, 2048 to 16384.
    + static fn generate_rsa(bits: uint (2048)) PrivateKey !KeyError
    // Returns the kind of key.
    + fn key_type() KeyType
    // Returns the public half of the key.
    + fn public_key() PublicKey !KeyError
    // Signs `data` with `algorithm` and returns the signature.
    + fn sign(data: local &[u8], algorithm: SignatureAlgorithm) String !KeyError
    // Returns the key as unencrypted PKCS#8 PEM text (`BEGIN PRIVATE KEY`).
    + fn to_pem() String !KeyError
}
```

```js
// A public key for checking signatures: RSA, ECDSA or Ed25519.
+ class PublicKey {
    // Returns the key size in bits: the modulus for RSA, the curve size for EC, 253 for Ed25519.
    + fn bits() uint
    // Reads a DER public key in the SubjectPublicKeyInfo form.
    + static fn from_der(der: local &[u8]) PublicKey !KeyError
    // Returns the Ed25519 public key with the 32 bytes `raw`.
    + static fn from_ed25519(raw: local &[u8]) PublicKey !KeyError
    // Reads a public key in JSON Web Key form (RFC 7517), as found in the JWKS documents of OAuth and OpenID providers.
    + static fn from_jwk(jwk: local &[u8]) PublicKey !KeyError
    // Reads a PEM public key (`BEGIN PUBLIC KEY`) or the key of a certificate (`BEGIN CERTIFICATE`).
    + static fn from_pem(pem: local &[u8]) PublicKey !KeyError
    // Returns the kind of key.
    + fn key_type() KeyType
    // Returns the key as PEM text (`BEGIN PUBLIC KEY`).
    + fn to_pem() String !KeyError
    // Returns whether `signature` is a valid signature of `data` by this key with `algorithm`.
    + fn verify(data: local &[u8], signature: local &[u8], algorithm: SignatureAlgorithm) bool
}
```

```js
+ class Sha1 is Hasher, KeyedHasher {
    // Returns 64, the SHA-1 block size in bytes.
    + fn block_size() uint
    // Returns 20, the SHA-1 digest size in bytes.
    + fn digest_size() uint
    // Writes the 20-byte digest into `out` and returns 20.
    + fn finish(out: local mut &[u8]) uint
    // Returns the hasher to its initial state, discarding all input fed so far.
    + fn reset() void
    // Feeds more input into the hash.
    + fn update(data: local &[u8]) void
}
```

```js
+ class Sha256 is Hasher, KeyedHasher {
    // Returns 64, the SHA-256 block size in bytes.
    + fn block_size() uint
    // Returns 32, the SHA-256 digest size in bytes.
    + fn digest_size() uint
    // Writes the 32-byte digest into `out` and returns 32.
    + fn finish(out: local mut &[u8]) uint
    // Returns the hasher to its initial state, discarding all input fed so far.
    + fn reset() void
    // Feeds more input into the hash.
    + fn update(data: local &[u8]) void
}
```

```js
+ class Sha3 is Hasher {
    // Returns the sponge block rate in bytes (136 for SHA3-256, 72 for SHA3-512).
    + fn block_size() uint
    // Returns the digest size in bytes (32 or 64).
    + fn digest_size() uint
    // Writes the digest into `out` and returns its size in bytes.
    + fn finish(out: local mut &[u8]) uint
    // Discards all input fed so far and resets the sponge state.
    + fn reset() void
    // Creates a streaming SHA3-256 hasher (32-byte digest, 136-byte block rate).
    + static fn sha3_256() Sha3
    // Creates a streaming SHA3-512 hasher (64-byte digest, 72-byte block rate).
    + static fn sha3_512() Sha3
    // Feeds more input bytes into the hash.
    + fn update(data: local &[u8]) void
}
```

```js
+ class Sha512 is Hasher, KeyedHasher {
    // Returns 128, the SHA-512 block size in bytes.
    + fn block_size() uint
    // Returns the digest size in bytes: 64 for SHA-512, 48 for SHA-384.
    + fn digest_size() uint
    // Writes the digest into `out` and returns its size in bytes.
    + fn finish(out: local mut &[u8]) uint
    // Returns the hasher to its initial state for its variant, discarding all input fed so far.
    + fn reset() void
    // Returns a hasher that computes SHA-384.
    + static fn sha384() Sha512
    // Feeds more input into the hash.
    + fn update(data: local &[u8]) void
}
```

```js
// An X25519 (RFC 7748) key pair for Diffie-Hellman key agreement.
+ class X25519Key {
    // Computes the 32-byte X25519 shared secret with `peer_public_key` (32 bytes).
    + fn derive(peer_public_key: local &[u8]) String !KeyError
    // Loads an X25519 key pair from a 32-byte raw private scalar.
    + static fn from_raw(private_bytes: local &[u8]) X25519Key !KeyError
    // Generates a new random X25519 key pair.
    + static fn generate() X25519Key !KeyError
    // Returns the 32-byte raw private key.
    + fn private_key() String !KeyError
    // Returns the 32-byte raw public key.
    + fn public_key() String !KeyError
}
```

# ext

## Aliases for 'ext'

```js
alias DIR for ptr
alias FILE for ptr
type libc_addrinfo (libc_gen_addrinfo)
alias libc_addrinfo_fix for libc_gen_addrinfo
type libc_dirent (libc_gen_dirent)
type libc_jmp_buf (libc_gen___jmp_buf_tag)
type libc_pollfd (libc_gen_pollfd)
type libc_sockaddr (libc_gen_sockaddr)
type libc_stat (libc_gen_stat)
type libc_timespec (libc_gen_timespec)
type libc_timeval (libc_gen_timeval)
type libc_timezone (libc_gen_timezone)
alias pid_t for i32
```

## Functions for 'ext'

```js
// Returns the calling thread's C `errno` value.
+ fn get_errno() i32
// Sets the calling thread's C `errno` to `value`.
+ fn set_errno(value: i32) void
```

## Classes for 'ext'

```js
// Mirrors liburing `struct io_uring`: one ring, set up by `io_uring_queue_init`; used by `io` and `coro` on Linux.
+ struct io_uring {
    // Completion queue.
    + cq: io_uring_cq
    // `IORING_FEAT_*` bits reported by the kernel.
    + features: u32
    // Setup flags (`IORING_SETUP_*`).
    + flags: u32
    // liburing-internal fields (`enter_ring_fd`, `int_flags`) and padding.
    + pad: [u32 x 3]
    // File descriptor of the ring.
    + ring_fd: i32
    // Submission queue.
    + sq: io_uring_sq
}
```

```js
// Mirrors liburing `struct io_uring_cq`: the completion ring's mapped pointers.
+ struct io_uring_cq {
    // The completion queue entries.
    + cqes: *io_uring_cqe
    // `IORING_CQ_*` flags.
    + kflags: *u32
    // Head index, advanced by the application as it consumes completions.
    + khead: *u32
    // Number of completions dropped because the ring was full.
    + koverflow: *u32
    // Number of ring entries.
    + kring_entries: *u32
    // Mask that turns an index into a ring slot.
    + kring_mask: *u32
    // Tail index, advanced by the kernel as it posts completions.
    + ktail: *u32
    // Cached ring mask/entry count and padding, used by liburing.
    + pad: [u32 x 4]
    // Start of the mmap'd ring.
    + ring_ptr: ptr
    // Size of the mmap'd ring in bytes.
    + ring_sz: uint
}
```

```js
// Mirrors the kernel `struct io_uring_cqe`: one completion queue entry.
+ struct io_uring_cqe {
    // `IORING_CQE_F_*` flags.
    + flags: u32
    // Result: the operation's return value, or a negative errno.
    + res: i32
    // The `user_data` of the submission this completes.
    + user_data: u64
}
```

```js
// Mirrors liburing `struct io_uring_sq`: the submission ring's mapped pointers and local state.
+ struct io_uring_sq {
    // Index array mapping ring slots to entries in `sqes`.
    + array: *u32
    // Number of invalid entries the kernel dropped.
    + kdropped: *u32
    // `IORING_SQ_*` status flags (e.g. `IORING_SQ_NEED_WAKEUP`).
    + kflags: *u32
    // Head index, advanced by the kernel as it consumes entries.
    + khead: *u32
    // Number of ring entries.
    + kring_entries: *u32
    // Mask that turns an index into a ring slot.
    + kring_mask: *u32
    // Tail index, advanced by the application to submit.
    + ktail: *u32
    // Cached ring mask/entry count and padding, used by liburing.
    + pad: [u32 x 4]
    // Start of the mmap'd ring.
    + ring_ptr: ptr
    // Size of the mmap'd ring in bytes.
    + ring_sz: uint
    // Local head: first entry not yet submitted to the kernel.
    + sqe_head: u32
    // Local tail: next entry `io_uring_get_sqe` hands out.
    + sqe_tail: u32
    // The submission queue entries.
    + sqes: *io_uring_sqe
}
```

```js
// Mirrors the kernel `struct io_uring_sqe` (64 bytes): one submission queue entry, filled in by `io`.
+ struct io_uring_sqe {
    // Buffer address or pointer argument; aka `splice_off_in`.
    + addr: u64
    // Registered buffer index; aka `buf_group` with buffer selection.
    + buf_index: u16
    // Target file descriptor, or a registered file index with `IOSQE_FIXED_FILE`.
    + fd: i32
    // Direct descriptor slot; aka `splice_fd_in`.
    + file_index: u32
    // `IOSQE_*` flags.
    + flags: u8
    // I/O priority; some operations reuse it for their own flags.
    + ioprio: u16
    // Buffer size in bytes, or number of iovecs.
    + len: u32
    // File offset; aka `addr2`.
    + off: u64
    // Operation (`IORING_OP`).
    + opcode: u8
    // `addr3` and trailing padding.
    + pad2: [u64 x 2]
    // Registered credentials ID, 0 for the current ones.
    + personality: u16
    // Per-operation flags (`rw_flags`, `msg_flags`, `accept_flags`, ...).
    + rw_flags: u32
    // Opaque value copied to the completion's `user_data`.
    + user_data: u64
}
```

```js
// Mirrors glibc `struct __jmp_buf_tag` (one `jmp_buf`) on linux-x64; aliased as `libc_jmp_buf`.
+ struct libc_gen___jmp_buf_tag {
    // Saved registers.
    + __jmpbuf: [int x 8]
    // Nonzero when `__saved_mask` holds a mask saved by `sigsetjmp`.
    + __mask_was_saved: i32
    // Signal mask saved by `sigsetjmp`.
    + __saved_mask: libc_gen_anon_struct_2
}
```

```js
// Mirrors glibc `struct addrinfo` on Linux; aliased as `libc_addrinfo` and `libc_addrinfo_fix`, used by `getaddrinfo` in `net`.
+ struct libc_gen_addrinfo {
    // The socket address.
    + ai_addr: *libc_gen_sockaddr
    // Length of `ai_addr` in bytes.
    + ai_addrlen: u32
    // Canonical host name (only with `AI_CANONNAME`), otherwise null.
    + ai_canonname: ?cstring
    // Address family (`AF_*`).
    + ai_family: i32
    // `AI_*` flags.
    + ai_flags: i32
    // Next result in the list, null on the last one.
    + ai_next: ?*libc_gen_addrinfo
    // Protocol (`IPPROTO_*`), 0 for any.
    + ai_protocol: i32
    // Socket type (`SOCK_*`).
    + ai_socktype: i32
}
```

```js
// Mirrors glibc `__sigset_t` (1024 signal bits); the saved mask in `libc_gen___jmp_buf_tag`.
+ struct libc_gen_anon_struct_2 {
    // Signal bits, one per signal number.
    + __val: [uint x 16]
}
```

```js
// Mirrors glibc `struct dirent` on Linux; aliased as `libc_dirent`, returned by `readdir`.
+ struct libc_gen_dirent {
    // Inode number.
    + d_ino: uint
    // Null-terminated file name.
    + d_name: [i8 x 256]
    // Opaque position of the next entry (a `telldir` value).
    + d_off: int
    // Length of this record in bytes.
    + d_reclen: u16
    // File type (`DT_*`), or `DT_UNKNOWN` when the file system does not say.
    + d_type: u8
}
```

```js
// Mirrors `struct pollfd` on Linux; aliased as `libc_pollfd`, passed to `poll`.
+ struct libc_gen_pollfd {
    // Requested events (`POLLIN`, `POLLOUT`, ...).
    + events: i16
    // File descriptor to watch; negative entries are ignored.
    + fd: i32
    // Events that occurred, filled in by `poll`.
    + revents: i16
}
```

```js
// Mirrors the generic `struct sockaddr` on Linux; aliased as `libc_sockaddr`.
+ struct libc_gen_sockaddr {
    // Family-specific address bytes.
    + sa_data: [i8 x 14]
    // Address family (`AF_*`).
    + sa_family: u16
}
```

```js
// Mirrors glibc `struct stat` on linux-x64; aliased as `libc_stat`, filled by `stat`/`fstat`/`lstat` in `fs`.
+ struct libc_gen_stat {
    // Reserved.
    + __glibc_reserved: [int x 3]
    // Padding.
    + __pad0: i32
    // Time of last access.
    + st_atim: libc_gen_timespec
    // Preferred block size for file system I/O, in bytes.
    + st_blksize: int
    // Number of 512-byte blocks allocated.
    + st_blocks: int
    // Time of last status change.
    + st_ctim: libc_gen_timespec
    // ID of the device containing the file.
    + st_dev: uint
    // Owner group ID.
    + st_gid: u32
    // Inode number.
    + st_ino: uint
    // File type and permission bits (`S_IF*` and mode bits).
    + st_mode: u32
    // Time of last modification.
    + st_mtim: libc_gen_timespec
    // Number of hard links.
    + st_nlink: uint
    // Device ID, for character and block special files.
    + st_rdev: uint
    // Size in bytes (for a symlink: length of the target path).
    + st_size: int
    // Owner user ID.
    + st_uid: u32
}
```

```js
// Mirrors `struct timespec` on Linux; aliased as `libc_timespec`.
+ struct libc_gen_timespec {
    // Nanoseconds, 0 to 999,999,999.
    + tv_nsec: int
    // Whole seconds.
    + tv_sec: int
}
```

```js
// Mirrors `struct timeval` on Linux; aliased as `libc_timeval`.
+ struct libc_gen_timeval {
    // Whole seconds.
    + tv_sec: int
    // Microseconds, 0 to 999,999.
    + tv_usec: int
}
```

```js
// Mirrors `struct timezone` for `gettimeofday` (obsolete; normally all zero).
+ struct libc_gen_timezone {
    // Type of DST correction; nonzero if DST is ever in effect.
    + tz_dsttime: i32
    // Minutes west of Greenwich.
    + tz_minuteswest: i32
}
```

```js
// Opaque storage for glibc `pthread_attr_t` (64 bytes, C needs 56); `gc` fills it with `pthread_getattr_np` to find a thread's stack.
+ struct pthread_attr_t {
    // Opaque attribute bytes, zero by default.
    + data: [uint x 8]
}
```

```js
// Opaque storage for a `pthread_cond_t`; initialize with `pthread_cond_init`.
+ struct pthread_cond_t {
    // Opaque condition variable bytes, zero by default.
    + data: [uint x 12]
}
```

```js
// Mirrors glibc `pthread_condattr_t` on Linux; `thread` uses it to make timed waits use `CLOCK_MONOTONIC`.
+ struct pthread_condattr_t {
    // Opaque attribute bits.
    + data: i32
}
```

```js
// Opaque storage for a `pthread_mutex_t`; initialize with `pthread_mutex_init`.
+ struct pthread_mutex_t {
    // Opaque mutex bytes, zero by default.
    + data: [uint x 10]
}
```

```js
// Holds a `pthread_t` thread handle, filled by `pthread_create`; used by `thread` and `core`.
+ struct pthread_t {
    // The handle (an integer on Linux, a pointer on macOS).
    + data: uint
}
```

```js
// Mirrors glibc `struct sigaction` on linux-x64; passed to `sigaction` by `coro` (stack overflow handler) and `signal`.
+ struct sigaction_t {
    // `SA_*` flags, e.g. `SA_SIGINFO`, `SA_ONSTACK`.
    + flags: i32
    // Handler (`sa_handler`, or `sa_sigaction` with `SA_SIGINFO`); 0 is `SIG_DFL`, 1 is `SIG_IGN`.
    + handler: ptr
    // Signals blocked while the handler runs (`sa_mask`, a 1024-bit `sigset_t`).
    + mask: [u64 x 16]
    // `sa_restorer`; filled in by libc, leave null.
    + restorer: ?ptr
}
```

```js
// Mirrors glibc `stack_t` on Linux: the alternate signal stack passed to `sigaltstack` by `coro`.
+ struct stack_t {
    // `SS_*` flags (`ss_flags`); 0 enables the stack.
    + flags: i32
    // Size of the stack in bytes (`ss_size`).
    + size: uint
    // Lowest address of the stack memory (`ss_sp`).
    + sp: ptr
}
```

# fs

## Aliases for 'fs'

```js
// The path separator of the target OS: `\` on Windows, `/` elsewhere.
+ value PATH_DIV ("/")
// `PATH_DIV` followed by `.`.
+ value PATH_DIV_DOT ("/.")
// The other platform's separator: `\` outside Windows, where it is an ordinary name byte.
+ value PATH_DIV_REPLACE ("\\")
// Two path separators, as at the start of a UNC path.
+ value PATH_DIV_TWICE ("//")
// `.` followed by `PATH_DIV`: the relative prefix for the current directory.
+ value PATH_DOT_DIV ("./")
// Buffer length used when asking the OS for a path; longer paths fail with `.os`.
+ value PATH_MAX (4096)
```

## Enums for 'fs'

```js
// The kind of entry reported by `DirIterator.next_with_kind`.
+ enum DirEntryKind { unknown, file, dir, link }
// The kind of file system entry reported by `stat`.
+ enum FileKind { file, directory, other }
// Kernel paging hint passed to `MappedFile.advise`.
+ enum MemoryAdvice { normal, sequential, random, willneed, dontneed }
// The kind of filesystem change reported by `fs.Watcher`.
+ enum WatchEventKind { create, modify, remove, rename }
// How `open` treats the contents of a file it opens for writing.
+ enum WriteMode { preserve, truncate, append }
```

## Functions for 'fs'

```js
// Joins `dir` and `part` with exactly one separator between them.
+ fn add(dir: String, part: String) String
// Returns the last component of `path`, ignoring trailing separators.
+ fn basename(path: String) String
// Changes the current working directory of the process to `path`.
+ fn chdir(path: String) void !io:IoError
// Sets the permission bits of the file at `path`, such as `0c644`.
+ fn chmod(path: String, permissions: u32) void !io:IoError
// Copies the file or directory at `from_path` to `to_path`.
+ fn copy(from_path: String, to_path: String, recursive: bool (false)) void !io:IoError
// Creates the directory `path`; its parent must already exist.
+ fn create_dir(path: String, permissions: u32 (0c755)) void !io:IoError
// Creates the directory `path` and every missing parent, like `mkdir -p`.
+ fn create_dir_all(path: String, permissions: u32 (0c755)) void !io:IoError
// Creates a new, empty directory with a unique name and returns its path.
+ fn create_temp_dir(prefix: local &[u8] ("tmp-"), dir: ?local &[u8] (null)) String !io:IoError
// Creates a new, empty file with a unique name and returns its path.
+ fn create_temp_file(prefix: local &[u8] ("tmp-"), suffix: ?local &[u8] (null), dir: ?local &[u8] (null)) String !io:IoError
// Returns the current working directory.
+ fn cwd() String !io:IoError
// Deletes `path` and, when it is a directory, everything inside it.
+ fn delete_all(path: String) void !io:IoError
// Deletes the empty directory `path`; `delete_all` also removes a non-empty one.
+ fn delete_dir(path: String) void !io:IoError
// Deletes the file at `path`; directories need `delete_dir` or `delete_all`.
+ fn delete_file(path: String) void !io:IoError
// Returns `path` without its last component.
+ fn dir_of(path: String) String
// Returns the directory that contains the running executable; cached after the first call.
+ fn exe_dir() String !io:IoError
// Returns the absolute path of the running executable.
+ fn exe_path() String !io:IoError
// Returns whether anything exists at `path`.
+ fn exists(path: String) bool
// Returns the extension of the last path component, without the dot unless `with_dot` is set.
+ fn extension(path: String, with_dot: bool (false)) String
// Lists the entries of `dir` as full paths, or as names relative to `dir` when `relative` is set.
+ fn files_in(dir: String, recursive: bool (false), files: bool (true), dirs: bool (true), relative: bool (false)) Array[String] !io:IoError
// Returns the paths that match `pattern`, sorted.
+ fn glob(pattern: String) Array[String]
// Returns the home directory of the current user: `$HOME`, or `%USERPROFILE%` on Windows.
+ fn home_dir() String !LookupError
// Returns whether `path` is a directory; a symlink to one counts.
+ fn is_dir(path: String) bool
// Returns whether `path` is a regular file; a symlink to one counts.
+ fn is_file(path: String) bool
// Returns whether `path` is a symbolic link, without following it.
+ fn is_symlink(path: String) bool
// Takes a lock on the file at `path`, creating the file when it is missing, and returns it; also `FileLock.new`.
+ fn lock(path: String, exclusive: bool (true), timeout_ms: uint (0)) FileLock !io:IoError
// Returns the metadata of the entry at `path` without following a final symlink.
+ fn lstat(path: String) FileInfo !io:IoError
// Returns the MIME type for a file extension given without the dot, such as `png`.
+ fn mime_type(ext_without_dot: local &[u8]) String
// Maps the regular file at `path` into memory for read-only access.
+ fn mmap(path: String) MappedFile !io:IoError
// Returns the last modification time of `path` in nanoseconds since the Unix epoch.
+ fn modified_time(path: String) uint !io:IoError
// Moves or renames `from_path` to `to_path`.
+ fn move(from_path: String, to_path: String) void !io:IoError
// Opens the file at `path` and returns its raw descriptor.
+ fn open(path: String, options: ?OpenOptions (null)) i32 !io:IoError
// Opens the directory at `path` as a `Dir` handle for fast relative operations (`open_dir`, `open`, `stream`, `stat`, `each_entry`).
+ fn open_dir(path: local &[u8]) Dir !io:IoError
// Returns `path` as a `Path`, for chaining path methods.
+ fn path(path: String) Path
// Reads the whole file at `path` into a string.
+ fn read(path: String) String !io:IoError
// Opens the directory `path` for iterating over its entries.
+ fn read_dir(path: String) DirIterator !io:IoError
// Writes the whole file at `path` to `out` in chunks of `chunk_size` bytes and returns the bytes written; the file is never held in memory as a whole.
+ fn read_into(path: String, out: Writer, chunk_size: uint (65536)) uint !io:IoError
// Returns the target the symlink `path` points to, as it is stored (often relative to the link's directory). On Windows a junction gives its target too.
+ fn read_link(path: String) String !io:IoError
// Returns the absolute path of `path` with symlinks resolved.
+ fn realpath(path: String) String !io:IoError
// Returns `path` as seen from the directory `base`, such as `../b/c` for `/a/b/c` from `/a/d`.
+ fn relative(path: String, base: String) String
// Makes `path` absolute and folds `.`, `..` and repeated separators.
+ fn resolve(path: String) String
// Sets the modification time of the entry at `path`, in nanoseconds since the Unix epoch like `modified_time`, following symlinks; the access time is left alone.
+ fn set_modified_time(path: String, unix_ns: uint) void !io:IoError
// Returns the size in bytes of the entry at `path`, following symlinks.
+ fn size(path: String) uint !io:IoError
// Returns the metadata of the entry at `path`, following symlinks.
+ fn stat(path: String) FileInfo !io:IoError
// Returns metadata for an already-open descriptor (`fstat` on POSIX; `GetFileType` and `GetFileInformationByHandle` on Windows, supporting standard streams `0`/`1`/`2`).
+ fn stat_fd(fd: i32) FileInfo !io:IoError
// Opens the file at `path` as a `FileStream`, read-only by default.
+ fn stream(path: String, options: ?OpenOptions (null)) FileStream !io:IoError
// Creates a symbolic link at `link` that points to `target`.
+ fn symlink(link: String, target: String, is_directory: bool (false)) void !io:IoError
// Asks the OS to flush all file system buffers to disk (`sync(2)`).
+ fn sync_all() void
// Returns the directory for temporary files.
+ fn temp_dir() String
// Resizes the file at `path` to `length` bytes, cutting it off or padding it with zeros.
+ fn truncate(path: String, length: uint) void !io:IoError
// Takes the lock only when it is free right now, else returns `null`; see `lock`.
+ fn try_lock(path: String, exclusive: bool (true)) ?FileLock !io:IoError
// Writes `content` to the file at `path`, creating the file when it is missing.
+ fn write(path: String, content: local &[u8], append: bool (false)) void !io:IoError
// Writes `content` to `path` atomically via a sibling temporary file and atomic rename.
+ fn write_atomic(path: String, content: local &[u8], sync: bool (true), permissions: u32 (0c644)) void !io:IoError
// Writes everything `reader` yields to the file at `path`, in chunks of `chunk_size` bytes, and returns the bytes written; the file is created when it is missing and replaced unless `append` is set.
+ fn write_from(path: String, reader: Reader, append: bool (false), chunk_size: uint (65536)) uint !io:IoError
```

## Classes for 'fs'

```js
// An open directory handle for fast relative operations; see `open_dir`.
+ class Dir is Closer {
    // Whether `close` has been called.
    ~ closed: bool

    // Closes the directory handle; calling it again does nothing.
    + fn close() void !io:IoError
    // Visits every entry in this directory (skipping `.` and `..`) without allocating a `String` per entry.
    + fn each_entry(visit: local fn(local &[u8], DirEntryKind)(bool)) void !io:IoError
    // Visits every entry in this directory (skipping `.` and `..`) without allocating a `String` per entry, using `buf` as the scratch buffer on Linux (`getdents64`) to avoid per-directory heap allocation.
    + fn each_entry_in(buf: local mut &[u8], visit: local fn(local &[u8], DirEntryKind)(bool)) void !io:IoError
    // Opens a child file relative to this directory and returns its raw `Fd`.
    + fn open(name: local &[u8], options: ?OpenOptions (null)) i32 !io:IoError
    // Opens a child directory relative to this directory.
    + fn open_dir(name: local &[u8]) Dir !io:IoError
    // Reads up to `buf.length` bytes of a child file directly into `buf` without allocating.
    + fn read_file_into(name: local &[u8], buf: local mut &[u8]) uint !io:IoError
    // Streams the contents of a child file directly into `out`, returning the bytes read.
    + fn read_into(name: local &[u8], out: Writer, chunk_size: uint (65536)) uint !io:IoError
    // Returns metadata for a child entry relative to this directory (`fstatat` on POSIX).
    + fn stat(name: local &[u8], follow_links: bool (true)) FileInfo !io:IoError
    // Returns metadata for this directory itself (`fstat` on POSIX).
    + fn stat_self() FileInfo !io:IoError
    // Opens a child file relative to this directory as a `FileStream`.
    + fn stream(name: local &[u8], options: ?OpenOptions (null)) FileStream !io:IoError
}
```

```js
// A directory entry's bare name together with its OS-reported kind; see `DirIterator.next_with_kind`.
+ struct DirEntryInfo {
    // OS-reported entry kind; may be `.unknown` when the file system does not record it.
    + kind: DirEntryKind
    // Bare entry name (not a full path).
    + name: String
}
```

```js
// An open directory that yields its entry names one by one; see `read_dir`.
+ class DirIterator is Closer {
    // Whether the handle is closed, by `close` or by reaching the end.
    ~ closed: bool

    // Closes the directory handle; calling it again does nothing.
    + fn close() void !io:IoError
    // Returns the next entry name, or `null` once all entries are read.
    + fn next() ?String !io:IoError
    // Writes the next entry name to `out` and returns the bytes written, or `null` once all entries are read; the names are the ones `next` returns.
    + fn next_into(out: Writer) ?uint !io:IoError
    // Returns the next entry's bare name and OS-reported kind, or `null` once all entries are read.
    + fn next_with_kind() ?DirEntryInfo !io:IoError
}
```

```js
// Metadata of a file system entry, as returned by `stat`.
+ struct FileInfo {
    // Allocated disk space in bytes (`st_blocks * 512` on POSIX; equals `size` on Windows).
    + allocated_size: uint
    // Last status change (contents, metadata or a rename onto the path) in nanoseconds since the Unix epoch. It cannot be set back, unlike `modified_time`. On Windows it is the modification time.
    + changed_time: uint
    // Volume or filesystem device identifier (`st_dev` on POSIX; volume serial on Windows).
    + device: uint
    // The file's number on its volume: the inode, or the file index on Windows.
    + inode: uint
    // Whether the entry is a file, a directory or something else.
    + kind: FileKind
    // Number of hard links pointing to this entry (`st_nlink` on POSIX; `nNumberOfLinks` on Windows).
    + links: uint
    // Last modification time in nanoseconds since the Unix epoch.
    + modified_time: uint
    // Permission bits such as `0c644`.
    + permissions: u32
    // Size in bytes.
    + size: uint

    // Returns whether this entry is a block device.
    + get is_block_device: bool
    // Returns whether this entry is a character device (such as `/dev/null` or a terminal).
    + get is_char_device: bool
    // Returns whether this entry is a named pipe / FIFO (or pipe handle on Windows).
    + get is_fifo: bool
    // Returns whether this entry is a Unix domain socket.
    + get is_socket: bool
    // Returns whether this entry is a symbolic link (reported by `lstat` or `Dir.stat(..., false)`).
    + get is_symlink: bool
}
```

```js
// A lock on a file, held from `lock` / `try_lock` until `unlock` or collection.
+ class FileLock is Closer {
    // Whether the lock excludes shared locks as well.
    ~ exclusive: bool
    // The descriptor the lock is held through.
    ~ fd: i32
    // The locked file.
    ~ path: String

    // The same as `unlock`.
    + fn close() void !io:IoError
    // Takes a lock on the file at `path`; see `fs.lock`.
    + static fn new(path: String, exclusive: bool (true), timeout_ms: uint (0)) FileLock !io:IoError
    // Takes the lock only when it is free right now, else returns `null`; see `fs.try_lock`.
    + static fn try_new(path: String, exclusive: bool (true)) ?FileLock !io:IoError
    // Releases the lock and closes its descriptor; does nothing when already released.
    + fn unlock() void !io:IoError
}
```

```js
// An open file that reads and writes at a tracked position.
+ class FileStream is Reader, Writer, Seeker, Closer {
    // Whether the stream is closed, by `close` or by reading a read-only stream to the end.
    ~ closed: bool
    // The path the stream was opened with.
    ~ path: String
    // Byte offset of the next read or write.
    ~ position: uint

    // Closes the stream; calling it again does nothing.
    + fn close() void !io:IoError
    // Reads up to `buf.length` bytes at `position` and advances past them.
    + fn read(buf: local mut &[u8]) uint !io:IoError
    // Reads up to `buf.length` bytes starting at `offset` without changing `position`.
    + fn read_at(offset: uint, buf: local mut &[u8]) uint !io:IoError
    // Moves `position` to `offset` bytes from `from` and returns the new position.
    + fn seek(offset: int, from: SeekFrom (io.SeekFrom.start)) uint !io:IoError
    // Flushes the written data to disk.
    + fn sync(data_only: bool (false)) void !io:IoError
    // Writes all of `data` at `position`, advances past it and returns `data.length`.
    + fn write(data: local &[u8]) uint !io:IoError
    // Writes all of `data` starting at `offset` without changing `position`, returning `data.length`.
    + fn write_at(offset: uint, data: local &[u8]) uint !io:IoError
}
```

```js
// A file held in memory, such as an HTTP upload, with a name and MIME type.
+ class InMemoryFile {
    // The file's bytes.
    ~ data: &[u8]
    // The client's file name for an HTTP upload; `null` otherwise.
    ~ filename: ?String
    // The client's MIME type for an HTTP upload; `application/octet-stream` otherwise.
    ~ mime_type: String

    // Returns an independent copy with its own bytes.
    + fn clone() InMemoryFile
    // Reads the whole file at `path` into memory.
    + static fn from_file(path: String) InMemoryFile !io:IoError
    // Creates a file that holds a private copy of `data`.
    + static fn new(data: local &[u8]) InMemoryFile
    // Returns a `ByteReader` over the bytes, without copying them.
    + fn reader() ByteReader
    // Writes the bytes to `path`, creating the file or replacing its contents.
    + fn save(path: String) void !io:IoError
    // Returns a copy of the bytes as a `String`.
    + fn to_string() String
    // Writes the bytes to `out` and returns the count, without copying them first.
    + fn write_into(out: Writer) uint !io:IoError
}
```

```js
// A read-only memory-mapped file; see `mmap`.
+ class MappedFile is Closer {
    // Whether `close` has been called.
    ~ closed: bool
    // Length of the mapped file in bytes (0 when empty or closed).
    ~ length: uint

    // Passes a memory access pattern hint (`madvise`) to the OS kernel for this mapping.
    + fn advise(advice: MemoryAdvice) void !io:IoError
    // Unmaps the file immediately; calling it again does nothing.
    + fn close() void !io:IoError
    // Returns whether the mapping has zero bytes (empty file or closed).
    + fn is_empty() bool
    // Returns a read-only view of up to `length` bytes starting at `offset`.
    + fn view(offset: uint (0), length: uint (uint.$max)) &[u8]
}
```

```js
// Options for `open` and `stream`; the defaults open an existing file read-only.
+ struct OpenOptions {
    // Creates the file when it does not exist; requires `write`.
    + create: bool
    // Fails when the file already exists; requires `create`.
    + exclusive: bool
    // Permission bits of a newly created file, before the umask; ignored on Windows.
    + permissions: u32
    // Opens the file for reading.
    + read: bool
    // Opens the file for writing in the given mode; `null` opens it without write access.
    + write: ?WriteMode
}
```

```js
// A `String` that holds a file system path and offers the path functions as methods.
+ mode Path for String {
    // Returns this path joined with `part`; see `fs.add`.
    + fn add(part: String) Path
    // Returns the parent directory; see `fs.dir_of`.
    + fn dir_of() Path
    // Returns `path` as a `Path`.
    + static fn new(path: String) Path
    // Returns the parent directory; same as `dir_of`.
    + fn pop() Path
    // Returns the absolute, normalized form of this path; see `fs.resolve`.
    + fn resolve() Path
}
```

```js
// A filesystem change notification produced by `fs.Watcher.next`.
+ struct WatchEvent {
    // Kind of change observed.
    + kind: WatchEventKind
    // Full path of the file or directory that changed.
    + path: String
}
```

```js
// Watches files and directories for changes using OS notifications (`inotify` on Linux, `kqueue` on macOS, metadata polling on Windows).
+ class Watcher is Closer {
    // Starts watching the file or directory at `path`.
    + fn add(path: String) void !io:IoError
    // Closes the watcher and releases all OS watch handles.
    + fn close() void !io:IoError
    // Creates a new filesystem watcher.
    + static fn new() Watcher !io:IoError
    // Waits for and returns the next filesystem event, or `null` if `timeout_ms` (> 0) runs out.
    + fn next(timeout_ms: uint (0)) ?WatchEvent !io:IoError
    // Stops watching `path`. Does nothing if `path` is not currently watched.
    + fn remove(path: String) void !io:IoError
}
```

# gc

## Aliases for 'gc'

```js
type EnvCloneFn (fnptr(ptr)(ptr))
// Runs a garbage collection of the calling thread's memory now.
+ value collect (ext.valk_gc_collect)
// Runs a collection of shared memory, stopping every thread's GC while it marks.
+ value collect_shared (ext.valk_gc_collect_shared)
```

## Functions for 'gc'

```js
// Allocates `size` bytes of GC memory whose contents are not scanned for references.
+ fn alloc(size: uint) GcPtr
// Returns cumulative `(bytes, count)` of GC heap allocations on the calling thread.
+ fn alloc_stats() (uint, uint)
// Allocates `size` bytes of GC memory whose references are traced through `layout`.
+ fn alloc_typed(size: uint, layout: ?ptr) GcPtr
// Allocates `size` zeroed bytes of GC memory whose references are traced through `layout`.
+ fn alloc_typed_zeroed(size: uint, layout: ?ptr) GcPtr
// Clones a closure environment; used by the compiler when a closure value is copied.
+ fn clone_closure_env(env: ?ptr) ?ptr
// Collects like `collect_if_threshold_reached`, but at three quarters of the way to the trigger.
+ fn collect_if_threshold_almost_reached() void
// Collects the thread's memory when allocation since the last collection reached the trigger.
+ fn collect_if_threshold_reached() void
// Collects shared memory when its usage reached the shared trigger and the GC is idle.
+ fn collect_shared_if_threshold_reached() void
// Returns the largest count of `item_size`-byte elements, at least `count`, whose storage of `prefix_bytes` bytes plus the elements still fits the GC size class that `count` of them need.
+ fn fit_count(prefix_bytes: uint, item_size: uint, count: uint) uint
// Flushes buffered allocation counts on the calling thread.
+ fn flush_allocations() void
// Takes the calling thread's GC lock again after `unlock`.
+ fn lock() void
// Returns the bytes held by the GC pool blocks of all threads, including free slots.
+ fn mem_usage() uint
// Collects the calling thread's garbage and returns the memory it frees to the system.
+ fn release_memory() void
// Resets `pause_last_us` and `pause_max_us` of the calling thread to zero.
+ fn reset_pause_durations() void
// Resets `shared_pause_last_us` and `shared_pause_max_us` to zero under the shared lock.
+ fn reset_shared_pause_durations() void
// Raises the minimum heap threshold (in bytes) before automatic local collections run on this thread.
+ fn set_min_trigger(bytes: uint) void
// Moves the references held by `from` into the identically laid out GC allocation `to`.
+ fn transfer_refs(from: ptr, to: ptr) void
// Releases the calling thread's GC lock so other threads can collect for it while it blocks.
+ fn unlock() void
```

## Classes for 'gc'

```js
// A non-owning weak reference to a garbage-collected object `T`.
+ class Weak[T] {
    // Clears this weak reference so subsequent `get()` calls return `null`.
    + fn clear() void
    // Returns a new independent weak reference to the same target, or an empty one if cleared.
    + fn clone() Weak[T]
    // Creates an empty weak reference whose `get()` returns `null`.
    + static fn empty() Weak[T]
    // Returns the target object if it is still alive, or `null` if it was collected or cleared.
    + fn get() ?T
    // Whether the target object has not yet been collected or cleared.
    + get is_alive: bool
    // Creates a weak reference to `target`.
    + static fn new(target: T) Weak[T]
}
```

## Globals for 'gc'

```js
// The collector of the running thread.
~+ global gc : *Gc
// Highest value `mem_usage_shared` has reached since the program started, in bytes.
~+ shared mem_usage_peak : uint
// Bytes currently held by the GC pool blocks of all threads, including free slots.
~+ shared mem_usage_shared : uint
// Duration of this thread's last local collection, in microseconds.
+ global pause_last_us : uint
// Longest local collection on this thread since the last reset, in microseconds.
+ global pause_max_us : uint
// Duration of the last shared-memory collection, in microseconds.
+ shared shared_pause_last_us : uint
// Longest shared-memory collection since the last reset, in microseconds.
+ shared shared_pause_max_us : uint
// Whether each collection runs a leak check over the reachable objects.
+ shared verify : bool
```

# html

## Functions for 'html'

```js
// Returns `code` with the HTML special characters `<`, `>`, `"`, `'` and `&` as entities.
+ fn escape(code: local &[u8], options: ?EscapeOptions (null)) String
// Writes `code` escaped as `escape` does to `out` and returns the bytes written.
+ fn escape_into(code: local &[u8], out: Writer, options: ?EscapeOptions (null)) uint !io:IoError
// Returns `code` with the value of every URL attribute whose scheme is not allowed emptied.
+ fn sanitize_url_attributes(code: String, allowed_schemes: Array[String] (.{ "http", "https", "mailto" })) String
// Writes `sanitize_url_attributes(code, allowed_schemes)` to `out` and returns the bytes written.
+ fn sanitize_url_attributes_into(code: local &[u8], out: Writer, allowed_schemes: Array[String] (.{ "http", "https", "mailto" })) uint !io:IoError
// Returns whether a URL taken from an HTML attribute uses a scheme in `allowed_schemes`.
+ fn url_is_allowed(url: local &[u8], allowed_schemes: Array[String] (.{ "http", "https", "mailto" })) bool
```

## Classes for 'html'

```js
// Chooses which characters `escape` replaces with HTML entities; all are escaped by default.
+ class EscapeOptions {
    // Replaces `&` with `&amp;`.
    + escape_ampersand: bool
    // Replaces `"` with `&quot;`.
    + escape_double_quote: bool
    // Replaces `>` with `&gt;`.
    + escape_gt: bool
    // Replaces `<` with `&lt;`.
    + escape_lt: bool
    // Replaces `'` with `&#39;`.
    + escape_single_quote: bool
}
```

# http

## Aliases for 'http'

```js
type DirectHandler (atomic fn(&RequestView, ResponseWriter)())
// Length in bytes of an HTTP date string (`Sun, 06 Nov 1994 08:49:37 GMT`, 29 bytes).
+ value HTTP_DATE_SIZE (29)
type RequestHandler (atomic fn(Request)(Response))
```

## Enums for 'http'

```js
// When a browser sends a cookie on a request that another site caused.
+ enum SameSite { lax, strict, none }
// The kind of a WebSocket message.
+ enum WebSocketMessageType { text, binary }
```

## Functions for 'http'

```js
// Returns middleware implementing Cross-Origin Resource Sharing (Fetch Standard) for `Server.add_middleware`.
+ fn cors(config: CorsConfig (.{})) atomic fn(Request, atomic fn(Request)(Response))(Response)
// Connects and prepares a request without sending it; drive it with `progress`.
+ fn create_request(method: String, url: String, options: ?Options (null)) ClientRequest !HttpError
// Sends a DELETE request; see `request`.
+ fn delete(url: String, options: ?Options (null)) ClientResponse !HttpError
// Sends a request and writes the response body to the file at `to_path`.
+ fn download(url: String, to_path: String, options: ?Options (null), method: String ("GET")) void !HttpError
// Returns `date` as an HTTP date: `Sun, 06 Nov 1994 08:49:37 GMT`.
+ fn format_date(date: DateTime) String
// Writes `date` as an HTTP date into `out` and returns the bytes written (29).
+ fn format_date_in(date: DateTime, out: local mut &[u8]) uint
// Writes `date` as an HTTP date to `out` and returns the bytes written (29).
+ fn format_date_into(date: DateTime, out: Writer) uint !io:IoError
// Sends a GET request; see `request`.
+ fn get(url: String, options: ?Options (null)) ClientResponse !HttpError
// Sends a HEAD request; see `request`.
+ fn head(url: String, options: ?Options (null)) ClientResponse !HttpError
// Reads an HTTP date such as `Sun, 06 Nov 1994 08:49:37 GMT`.
+ fn parse_date(text: local &[u8]) DateTime !SyntaxError
// Parses an RFC 7239 `Forwarded` header value into its ordered list of proxy hops.
+ fn parse_forwarded(value: local &[u8]) Array[ForwardedEntry]
// Sends a PATCH request with `body`; see `post`.
+ fn patch(url: String, body: String, options: ?Options (null)) ClientResponse !HttpError
// Sends a POST request with `body`; see `request`.
+ fn post(url: String, body: String, options: ?Options (null)) ClientResponse !HttpError
// Sends a PUT request with `body`; see `post`.
+ fn put(url: String, body: String, options: ?Options (null)) ClientResponse !HttpError
// Sends a request and returns the final response, following redirects.
+ fn request(method: String, url: String, options: ?Options (null)) ClientResponse !HttpError
// Returns middleware for `Server.add_middleware` that applies browser security headers (HSTS, CSP, Permissions-Policy, X-Frame-Options, X-Content-Type-Options, Referrer-Policy) without overwriting headers a handler already set.
+ fn security_headers(config: SecurityHeaders (.{})) atomic fn(Request, atomic fn(Request)(Response))(Response)
// Creates a `Server` with default settings for `handler` and runs it; see `Server.start` and `Server.handle`.
+ fn serve(host: String, port: u16, handler: atomic fn(&RequestView, ResponseWriter)() | atomic fn(Request)(Response), worker_count: uint (0)) void !HttpError
```

## Classes for 'http'

```js
// Sends HTTP requests like `http.request`, keeping connections open and cookies between them.
+ class Client {
    // The cookies servers set, sent back on later requests.
    ~ cookies: CookieJar
    // Whether requests sent through this client prefer HTTP/2 (`h2` ALPN on HTTPS with HTTP/1.1 fallback, or cleartext prior-knowledge `h2c` on plain HTTP). Defaults to `false`.
    + http2: bool
    // Whether requests sent through this client use HTTP/3 over QUIC (`h3`) on HTTPS URLs. Defaults to `false`.
    + http3: bool
    // How long an idle connection is kept, in milliseconds.
    + idle_timeout_ms: uint
    // How many idle connections are kept per host.
    + max_idle_per_host: uint

    // Closes the connections kept open; the client stays usable and keeps its cookies.
    + fn close() void
    // Sends a DELETE request; see `request`.
    + fn delete(url: String, options: ?Options (null)) ClientResponse !HttpError
    // Sends a GET request; see `request`.
    + fn get(url: String, options: ?Options (null)) ClientResponse !HttpError
    // Sends a HEAD request; see `request`.
    + fn head(url: String, options: ?Options (null)) ClientResponse !HttpError
    // Returns a client without cookies or open connections.
    + static fn new() Client
    // Sends a PATCH request with `body`; see `post`.
    + fn patch(url: String, body: String, options: ?Options (null)) ClientResponse !HttpError
    // Sends a POST request with `body`, which is stored in `options.body` like `http.post`.
    + fn post(url: String, body: String, options: ?Options (null)) ClientResponse !HttpError
    // Sends a PUT request with `body`; see `post`.
    + fn put(url: String, body: String, options: ?Options (null)) ClientResponse !HttpError
    // Sends a request like `http.request`, reusing a connection and sending the cookies that match the URL.
    + fn request(method: String, url: String, options: ?Options (null)) ClientResponse !HttpError
}
```

```js
// A single HTTP/1.1 request on its own connection, sent and received step by step.
+ class ClientRequest {
    // The number of raw response bytes read so far, head included.
    ~ bytes_received: uint
    // The number of request bytes written so far.
    ~ bytes_sent: uint
    // The size of the complete raw response (head and body) in bytes, like `bytes_received` counts it.
    ~ bytes_to_recv: uint
    // The size of the complete request (head and body) in bytes.
    ~ bytes_to_send: uint
    // The connection the request is sent on; closed once the request has finished, or kept by its `Client` for another request.
    ~ con: TcpConnection
    // The buffer that collects the raw response bytes.
    ~ recv_buffer: ByteBuffer
    // The share of the response received so far, from 0 to 100.
    ~ recv_percent: uint
    // Whether the request has been written completely, or the request ended in an error.
    ~ request_sent: bool
    // Whether the request has finished, with a response or with an error.
    ~ response_received: bool
    // The share of the request written so far, from 0 to 100.
    ~ sent_percent: uint

    // Validates the request, connects to the server and builds the request bytes.
    + static fn new(method: String, url: String, options: ?Options (null), deadline_ms: uint (0)) ClientRequest !HttpError
    // Writes or reads the next chunk; returns `true` while there is more to do.
    + fn progress() bool !HttpError
    // Returns the response once `progress` has returned `false`.
    + fn response() ClientResponse !HttpError
}
```

```js
// The final response to a client request.
+ class ClientResponse {
    // The response body; empty when it was written to `Options.output` instead.
    + body: String
    // The response headers; names are stored lowercased.
    + headers: Headers
    // The HTTP status code, such as `200` or `404`.
    + status: u16

    // Returns the cookies the server set, in the order it sent them.
    + fn cookies() Array[Cookie]
}
```

```js
// The parse state of one HTTP/1.x message.
+ class Context {
    // The request method as sent, such as `GET`.
    ~+ method: &[u8]
    // The path of the request target without the query string, not percent-decoded.
    ~+ path: &[u8]
    // The client's address; unset (port 0) for a context that was not accepted by a server.
    ~+ peer_address: SocketAddress
    // The query string without the leading `?`, not decoded; empty when absent.
    ~+ query_string: &[u8]
    // The status code of a parsed response; 0 for a request.
    ~+ status: u16

    // The message body, with chunked encoding removed; empty until the message is complete.
    + get body: String
    // Returns the value of one cookie; throws `LookupError` when the request has no cookie of that name.
    + fn cookie(name: local &[u8]) String !LookupError
    // Returns the cookies of the request, by name.
    + fn cookies() Map[String]
    // Returns the uploaded files of a `multipart/form-data` body, by field name.
    + fn files() Map[InMemoryFile]
    // Returns the form fields of the request body.
    + fn form(max_fields: uint (HTTP_MAX_FORM_FIELDS)) Map[String] !FormParseError
    // Returns the value of the first header called `name`, compared without case, like `headers().get(name)` but without parsing the other headers.
    + fn header(name: local &[u8]) String !LookupError
    // Returns the request headers, with names lowercased.
    + fn headers() Headers
    // Returns the request body as JSON.
    + fn json() Value !json:ParseError
    // Whether the client expects the connection to stay open after the response.
    + get keep_alive: bool
    // Returns the query string parameters.
    + fn query() Map[String]
    // Returns every value of each query string parameter, in order.
    + fn query_grouped() Map[Array[String]]
    // Returns the value of the query parameter `name`, like `query().get(name)` without parsing the other parameters.
    + fn query_param(name: local &[u8]) String !LookupError
}
```

```js
// A cookie to send with a response.
+ class Cookie {
    // The hosts the cookie is sent to. Without one it is the host that set it, without its subdomains; with one, that domain and every subdomain of it.
    + domain: ?String
    // The moment the cookie is dropped. A moment in the past deletes it.
    + expires: ?DateTime
    // Keep the cookie away from page scripts (`document.cookie`).
    + http_only: bool
    // How many seconds the cookie lives. `0` deletes it. Browsers prefer this over `expires` when both are given.
    + max_age: ?int
    // The name, which may not be empty or hold a separator.
    + name: String
    // The paths the cookie is sent on; `/` is the whole site.
    + path: String
    // When the cookie is sent on requests another site caused.
    + same_site: SameSite
    // Only send the cookie over HTTPS. Off during plain-HTTP development.
    + secure: bool
    // The value. It is sent as it is, in double quotes when it holds a space or a comma.
    + value: String

    // Whether the cookie can be sent: a name and a value a header can carry.
    + fn is_valid() bool
    // Creates a cookie with `name` and `value`, and the defaults of the class.
    + static fn new(name: String, value: String) Cookie
    // Reads a `Set-Cookie` field value, as a client does.
    + static fn parse(header: local &[u8]) Cookie !SyntaxError
    // Returns the `Set-Cookie` field value for this cookie.
    + fn to_header() String
    // Writes the `Set-Cookie` field value for this cookie to `out` and returns the bytes written.
    + fn to_header_into(out: Writer) uint !io:IoError
}
```

```js
// The cookies a `Client` received, sent back on later requests as a browser does (RFC 6265).
+ class CookieJar {
    // Removes every cookie.
    + fn clear() void
    // Returns an independent copy holding the same cookies.
    + fn clone() CookieJar
    // Returns the cookies a request to `url` sends, longest path first.
    + fn cookies_for(url: String) Array[Cookie]
    // Returns the `Cookie` header value for a request to `url`; empty when none matches.
    + fn header_for(url: String) String
    // Writes the `Cookie` header value for a request to `url` to `out` and returns the bytes written.
    + fn header_for_into(url: String, out: Writer) uint !io:IoError
    // The number of cookies that have not expired.
    + get length: uint
    // Stores `cookie` as if a response from `url` had set it.
    + fn set(url: String, cookie: Cookie) void
    // Stores the cookies of `response`, which answered a request to `url`.
    + fn store(url: String, response: ClientResponse) void
}
```

```js
// Configuration for Cross-Origin Resource Sharing (CORS, Fetch Standard).
+ struct CorsConfig {
    // Sets `Access-Control-Allow-Credentials: true` on allowed origins.
    + allow_credentials: bool
    // Allowed request headers for preflight responses (`Access-Control-Allow-Headers`). Leave empty to reflect the request's `Access-Control-Request-Headers`.
    + allow_headers: Array[String]
    // Allowed HTTP methods for preflight responses (`Access-Control-Allow-Methods`).
    + allow_methods: Array[String]
    // Allowed `Origin` values (e.g. `.{ "https://app.example.com" }`, or `.{ "*" }`). Note: `"*"` is never emitted when `allow_credentials` is true; list explicit origins instead.
    + allow_origins: Array[String]
    // Response headers exposed to browser scripts (`Access-Control-Expose-Headers`).
    + expose_headers: Array[String]
    // Preflight cache lifetime in seconds (`Access-Control-Max-Age`); `0` omits it.
    + max_age: uint
}
```

```js
// Thrown by `Request.form` and `RequestView.form` when a form body is invalid or exceeds the field limit.
+ union FormParseError {
    too_many_fields
    invalid

    + fn to_string() String
}
```

```js
// One proxy hop parsed from an RFC 7239 `Forwarded` header.
+ struct ForwardedEntry {
    // The `by` parameter (proxy interface identifier).
    + by: ?String
    // The `for` parameter (client or upstream node, e.g. `"192.0.2.60"` or `"[2001:db8::1]"`).
    + for_node: ?String
    // The `host` parameter (original `Host` header received by the proxy).
    + host: ?String
    // The `proto` parameter (e.g. `"https"` or `"http"`).
    + proto: ?String
}
```

```js
// An HTTP/2 framing, HPACK or flow-control violation, found by the HTTP/2 server or client.
+ union H2Error {
    incomplete
    protocol
    frame_size
    flow_control
    compression
    limit

    + fn to_string() String
}
```

```js
// Zero-copy stack iterator over all headers of a `RequestView`.
+ local struct HeaderIter {
    // Returns the next header view, or `null` when all headers have been visited.
    + fn next() ?HeaderView
}
```

```js
// A single header `(name, value)` byte view returned by `RequestView.header_iter`.
+ local struct HeaderView {
    + name: local &[u8]
    + value: local &[u8]
}
```

```js
// An ordered list of HTTP header fields with case-insensitive names.
+ class Headers {
    // Adds a field at the end, keeping existing fields with the same name.
    + fn append(name: String, value: String) void
    // Removes every field.
    + fn clear() void
    // Returns an independent copy with the same headers.
    + fn clone() Headers
    // Returns the value of the first field named `name`; also backs `headers[name]`.
    + fn get(name: local &[u8]) String !LookupError
    // Returns the values of every field named `name` in order; empty when there is none.
    + fn get_all(name: local &[u8]) Array[String]
    // Returns whether a field named `name` exists.
    + fn has(name: local &[u8]) bool
    // The number of fields, repeated names counted separately.
    + get length: uint
    // Creates an empty header list; also backs `Headers{}` and default construction.
    + static fn new() Headers
    // Removes every field named `name`.
    + fn remove(name: local &[u8]) void
    // Replaces every field named `name` with one field holding `value`.
    + fn set(name: String, value: String) void
}
```

```js
// Thrown by the HTTP client and by starting an HTTP server.
+ union HttpError {
    invalid_url
    invalid_response
    in_progress
    too_many_redirects
    invalid_request
    response_too_large
    status(uint)
    net(NetError) $auto
    parse(HttpParseError) $auto
    io(IoError) $auto

    // Returns the HTTP status code for `.status(code)`, or `0` for other variants.
    + get http_status: uint
    // Returns the underlying `io.IoError` if this error came from I/O, or `null`.
    + fn io_error() ?(IoError)
    + fn to_string() String
}
```

```js
// Thrown by `parse_http` when HTTP/1.x bytes are not a valid request or response.
+ union HttpParseError {
    invalid
    http413
    http431
    incomplete
    missing_host_header
    not_implemented
    io(IoError) $auto

    + fn to_string() String
}
```

```js
// An additional listening endpoint on a `Server`, sharing the server's worker threads, handler, middleware, static directories and limits.
+ class Listener {
    // The `Alt-Svc` header advertised on TCP responses from this listener; `null` emits `h3=":<port>"; ma=86400` when `http3` is enabled.
    + alt_svc: ?String
    // The address this listener binds to.
    ~ host: String
    // Enables HTTP/1.1 on this listener. Set to `false` with `http2 = true` for a cleartext h2c-only listener.
    + http1: bool
    // Enables HTTP/2 on this listener (ALPN with TLS, h2c prior knowledge without TLS).
    + http2: bool
    // Origins advertised in an HTTP/2 `ORIGIN` frame (RFC 8336) on TLS connections for connection coalescing; `null` omits the frame, and an empty array sends an empty `ORIGIN` frame.
    + http2_origins: ?Array[String]
    // Enables HTTP/3 over QUIC (UDP) on this listener's port; requires `tls`.
    + http3: bool
    // The port this listener binds to.
    ~ port: u16
    // How often to check the TLS certificate and private key files on disk and reload them without dropping connections, in milliseconds; 0 disables automatic reloading.
    + tls_reload_interval_ms: uint

    // Adds an additional TLS certificate selected by SNI for `hostname` on this listener.
    + fn add_tls_cert(hostname: String, certificate_file: String, private_key_file: String) void !HttpError
    // Reloads this listener's TLS certificate and private key from disk without dropping active connections.
    + fn reload_tls() void !HttpError
    // Serves this listener over TLS with the given PEM certificate and private key files.
    + fn tls(certificate_file: String, private_key_file: String, min_version: TlsVersion (net.TlsVersion.tls_1_2), cipher_list: ?String (null), cipher_suites: ?String (null)) void !HttpError
    // Asks clients on this listener for a certificate leading to a CA in `ca_file` (mTLS).
    + fn tls_client_ca(ca_file: String, required: bool (true)) void !HttpError
}
```

```js
// A `multipart/form-data` request body with fields and files, for uploads.
+ class Multipart {
    // The separator between the parts; random, so it does not occur in them.
    ~ boundary: String

    // Adds a text field.
    + fn add_field(name: local &[u8], value: local &[u8]) void
    // Adds a file with its file name, contents and media type.
    + fn add_file(name: local &[u8], filename: local &[u8], data: local &[u8], content_type: local &[u8] ("application/octet-stream")) void
    // Sets `options.body` to this form and its `Content-Type` header.
    + fn apply(options: Options) void
    // Returns the complete body.
    + fn body() String
    // Writes the complete multipart body to `out` and returns the bytes written.
    + fn body_into(out: Writer) uint !io:IoError
    // Returns an independent copy with the parts added so far.
    + fn clone() Multipart
    // The `Content-Type` header for this form: `multipart/form-data` with its boundary.
    + fn content_type() String
    // Returns an empty form with a random boundary.
    + static fn new() Multipart
}
```

```js
// Settings for a client request made with `http.request`, `http.download` or `ClientRequest.new`.
+ class Options {
    // The ALPN protocols offered in the TLS handshake; defaults to `http/1.1`.
    + alpn_protocols: ?Array[String]
    // The request body; sent with a matching `Content-Length`.
    + body: String
    // A CA certificate file to verify the server certificate against.
    + ca_cert_path: ?String
    // The expected SHA-256 fingerprint of the server certificate, in hex.
    + certificate_sha256: ?String
    // A PEM file with the client certificate, sent when the server asks for one (mutual TLS); intermediate certificates may follow it.
    + client_certificate_file: ?String
    // The PEM private key of `client_certificate_file`; `null` reads it from that file.
    + client_key_file: ?String
    // The password of an encrypted client key.
    + client_key_password: ?String
    // The limit for connecting plus the TLS handshake, in milliseconds.
    + connect_timeout_ms: uint
    // Whether the client asks for a gzip-compressed response and decompresses it.
    + decompress: bool
    // Whether 301, 302, 303, 307 and 308 responses with a `Location` are followed.
    + follow_redirects: bool
    // Extra request headers.
    + headers: ?Headers
    // The `Host` header to send instead of the URL's host and port.
    + host: ?String
    // Whether the HTTP client uses HTTP/2: ALPN `h2` with HTTP/1.1 fallback on `https://`, or prior-knowledge cleartext HTTP/2 (`h2c`) on `http://`. Defaults to `false`.
    + http2: bool
    // Whether the HTTP client uses HTTP/3 over QUIC (`ALPN h3`) on `https://` URLs. Defaults to `false`.
    + http3: bool
    // The number of redirects to follow before failing with `too_many_redirects`.
    + max_redirects: uint
    // The largest accepted response body in bytes, also when it goes to `output`; zero disables the limit.
    + max_response_body_size: uint
    // The largest accepted response head in bytes; zero disables the limit.
    + max_response_header_size: uint
    // The highest TLS version the client offers; `null` leaves it to the TLS library.
    + max_tls_version: ?TlsVersion
    // The lowest TLS version the client accepts.
    + min_tls_version: TlsVersion
    // Receives the response body instead of `ClientResponse.body`.
    + output: ?Writer
    // The proxy to send requests through: `http://host:port`, or with credentials `http://user:password@host:port`. `""` connects directly, and `null` leaves it to the environment (see `proxy_from_env`).
    + proxy: ?String
    // Whether a request without `proxy` uses `HTTPS_PROXY` (for https URLs) or `HTTP_PROXY` (for http URLs) and `NO_PROXY` from the environment, upper or lower case.
    + proxy_from_env: bool
    // Parameters appended to the URL's query string, keys and values percent-encoded.
    + query_data: ?Map[String]
    // The limit for each socket read, in milliseconds; `timeout_ms` still applies.
    + read_timeout_ms: uint
    // The limit for the whole request, including redirects, in milliseconds.
    + timeout_ms: uint
    // The OpenSSL cipher list for TLS 1.2 and older.
    + tls_cipher_list: ?String
    // The OpenSSL cipher suites for TLS 1.3.
    + tls_cipher_suites: ?String
    // Whether the server's TLS certificate is verified.
    + verify_tls_cert: bool
    // Whether `WebSocket.connect` offers the permessage-deflate extension (RFC 7692), which compresses messages when the server accepts it.
    + websocket_compression: bool
    // The DEFLATE level `WebSocket.connect` compresses messages with, from 1 (fastest) to 9 (smallest); 0 sends them uncompressed. Defaults to 6.
    + websocket_compression_level: uint
    // Messages shorter than this many bytes are sent uncompressed. Defaults to 256.
    + websocket_compression_min_size: uint
    // The limit for each socket write, in milliseconds; `timeout_ms` still applies.
    + write_timeout_ms: uint

    // Sets an `Authorization: Basic` header with `user` and `password`.
    + fn basic_auth(user: local &[u8], password: local &[u8]) void
    // Removes every header set so far.
    + fn clear_headers() void
    // Returns `headers`, creating an empty set first when it is `null`.
    + fn get_headers() Headers
    // Sets the header `name` to `value`, replacing every existing value for that name.
    + fn set_header(name: String, value: String) void
    // Copies every header in `headers` into this request's headers.
    + fn set_headers(headers: Headers) void
}
```

```js
// Handle returned by `ResponseWriter.defer()` for completing a response asynchronously on the worker's event loop without holding a coroutine stack while waiting.
+ struct PendingResponse {
    // Cancels the deferred response if it has not been sent yet.
    + fn cancel() void
    // Sends the deferred response. Subsequent calls after the first are ignored.
    + fn send(body: local &[u8], code: u16 (200), content_type: local &[u8] ("text/plain; charset=utf-8"), headers: ?Headers (null), trailers: ?Headers (null)) void
    // Encodes `data` as JSON and sends the deferred response with `Content-Type: application/json`.
    + fn send_json(data: $T, code: u16 (200), headers: ?Headers (null), trailers: ?Headers (null)) void
}
```

```js
// A request passed to a server handler.
+ class Request {
    // The SHA-256 fingerprint of that certificate as 64 lowercase hex characters; `null` when the client sent none.
    + client_certificate_sha256: ?String
    // The subject of the certificate the client sent, such as `CN=alice,O=Example`; `null` when it sent none. A server asks for one with `Server.tls_client_ca`.
    + client_subject: ?String
    // The request method as sent, such as `GET`.
    + method: String
    // The path of the request target without the query string, not percent-decoded (see `url.decode_path`).
    + path: String
    // The client's address.
    + peer_address: SocketAddress
    // The query string without the leading `?`, not decoded; empty when absent.
    + query_string: String

    // The request body; empty when there is none.
    + get body: String
    // Returns the value of one cookie; throws `LookupError` when the request has no cookie of that name.
    + fn cookie(name: local &[u8]) String !LookupError
    // Returns the cookies of the request, by name.
    + fn cookies() Map[String]
    // Returns the uploaded files of a `multipart/form-data` body, by field name.
    + fn files() Map[InMemoryFile]
    // Returns the form fields of the request body.
    + fn form(max_fields: uint (HTTP_MAX_FORM_FIELDS)) Map[String] !FormParseError
    // Parses all RFC 7239 `Forwarded` header fields of this request into ordered hops.
    + fn forwarded() Array[ForwardedEntry]
    // Returns the value of the first header called `name`, compared without case, like `headers().get(name)` but without parsing the other headers.
    + fn header(name: local &[u8]) String !LookupError
    // Returns the request headers, with names lowercased.
    + fn headers() Headers
    // Returns the request body as JSON.
    + fn json() Value !json:ParseError
    // Returns the query string parameters.
    + fn query() Map[String]
    // Returns every value of each query string parameter, in order.
    + fn query_grouped() Map[Array[String]]
    // Returns the value of the query parameter `name`, like `query().get(name)` without parsing the other parameters.
    + fn query_param(name: local &[u8]) String !LookupError
}
```

```js
// A non-escaping zero-copy view of an incoming server request, borrowing directly from the connection buffer for the duration of the handler call.
+ local struct RequestView {
    // The request body; empty when there is none.
    + body: local &[u8]
    // The SHA-256 fingerprint of the client certificate, or `null`.
    + client_certificate_sha256: ?String
    // The subject of the certificate the client sent, or `null`.
    + client_subject: ?String
    // The request method as sent, such as `GET`.
    + method: local &[u8]
    // The path of the request target without the query string, not percent-decoded.
    + path: local &[u8]
    // The client's address.
    + peer_address: SocketAddress
    // The query string without the leading `?`, not decoded; empty when absent.
    + query_string: local &[u8]

    // Returns the request body as an owned `String`, reusing existing storage when available.
    + fn body_string() String
    // Returns the value of one cookie; throws `LookupError` when absent.
    + fn cookie(name: local &[u8]) String !LookupError
    // Returns a zero-copy view of one cookie's value; throws `LookupError` when absent.
    + fn cookie_view(name: local &[u8]) local &[u8] !LookupError
    // Parses the request's `Cookie` header into a new `Map[String]`.
    + fn cookies() Map[String]
    // Returns the uploaded files of a `multipart/form-data` body, like `Request.files`.
    + fn files() Map[InMemoryFile]
    // Returns the form fields of the request body, like `Request.form`: throws `FormParseError` when the body exceeds `max_fields` fields/parts or is malformed.
    + fn form(max_fields: uint (HTTP_MAX_FORM_FIELDS)) Map[String] !FormParseError
    // Parses all RFC 7239 `Forwarded` header fields of this request into ordered hops.
    + fn forwarded() Array[ForwardedEntry]
    // Returns the value of the first header called `name` (case-insensitive).
    + fn header(name: local &[u8]) String !LookupError
    // Returns a zero-copy iterator over all headers of this request.
    + fn header_iter() HeaderIter
    // Returns a zero-copy view of the first header called `name` (case-insensitive).
    + fn header_view(name: local &[u8]) local &[u8] !LookupError
    // Parses all request headers into a new `Headers` map.
    + fn headers() Headers
    // Returns the request body as JSON, like `Request.json`: throws `json.ParseError` when it is not valid JSON.
    + fn json() Value !json:ParseError
    // Parses all query string parameters into a new `Map[String]`.
    + fn query() Map[String]
    // Returns every value of each query string parameter, in order, in a new map.
    + fn query_grouped() Map[Array[String]]
    // Returns the URL-decoded value of query parameter `name`.
    + fn query_param(name: local &[u8]) String !LookupError
    // Returns a zero-copy view of the value of query parameter `name` as sent: neither the name nor the value is percent-decoded.
    + fn query_param_view(name: local &[u8]) local &[u8] !LookupError
    // Copies the borrowed request data into an owned `Request` that may outlive the handler.
    + fn to_request() Request
}
```

```js
// A response returned by a server handler.
+ class Response {
    // The response body.
    + body: String
    // The `Content-Type` header value; a value with control characters is not sent.
    + content_type: String
    // The HTTP status code, also for `file` and `stream` responses.
    + status: u16

    // Adds a header field, keeping earlier fields with the same name.
    + fn add_header(name: String, value: String) void
    // Adds a trailing header field, keeping earlier fields with the same name.
    + fn add_trailer(name: String, value: String) void
    // Deletes the cookie `name` at the browser, by sending it expired.
    + fn clear_cookie(name: String, path: String ("/"), domain: ?String (null)) void
    // Creates a response with an empty body; also backs default construction.
    + static fn empty(code: u16 (200), headers: ?Headers (null)) Response
    // Creates a Server-Sent Events response (`text/event-stream`) from structured `ServerEvent` values carrying `data`, optional `event` type, `id`, and `retry_ms`.
    + static fn event_stream(channel: Channel[ServerEvent], headers: ?Headers (null)) Response
    // Creates a Server-Sent Events response (`text/event-stream`): each value received from `channel` is sent as one event, its lines as `data:` lines.
    + static fn events(channel: Channel[String], headers: ?Headers (null)) Response
    // Creates a response that sends the file at `path`.
    + static fn file(path: String, code: u16 (200), filename: ?String (null), headers: ?Headers (null)) Response
    // The extra response headers, created empty on first access.
    + get headers: Headers
    // Creates a `text/html; charset=utf-8` response.
    + static fn html(body: String, code: u16 (200), headers: ?Headers (null)) Response
    // Creates an `application/json` response; `body` must already be encoded JSON.
    + static fn json(body: String, code: u16 (200), headers: ?Headers (null)) Response
    // Creates an `application/json` response from any value, encoded with `json.encode`.
    + static fn json_of(data: $T, code: u16 (200), headers: ?Headers (null)) Response
    // Creates a response with `body`, `code` and `content_type`; the general form the other constructors are shortcuts for.
    + static fn new(body: String, code: u16 (200), content_type: String ("text/plain; charset=utf-8"), headers: ?Headers (null)) Response
    // Creates a redirect to `location` with an empty body.
    + static fn redirect(location: String, code: u16 (302), headers: ?Headers (null)) Response
    // Sends `cookie` with this response, next to any cookie already set.
    + fn set_cookie(cookie: Cookie) void
    // Sets the header `name` to `value`, replacing earlier values for that name.
    + fn set_header(name: String, value: String) void
    // Sets the trailing header `name` to `value`, replacing earlier values for that name.
    + fn set_trailer(name: String, value: String) void
    // Creates a response whose body is streamed from `reader`.
    + static fn stream(reader: Reader, code: u16 (200), content_type: String ("application/octet-stream"), size: ?uint (null), filename: ?String (null), headers: ?Headers (null)) Response
    // Creates a `text/plain; charset=utf-8` response.
    + static fn text(body: String, code: u16 (200), headers: ?Headers (null)) Response
    // Trailing headers sent after the response body over HTTP/2 and HTTP/3, created empty on first access.
    + get trailers: Headers
}
```

```js
// Writes the response for one request; passed to direct handlers.
+ class ResponseWriter {
    // Whether a response has been written for the current request.
    ~ responded: bool

    // Returns the reason phrase for `code`, such as `Bad Request`.
    + static fn code_name(code: u16) String
    // Defers sending this response until the returned `PendingResponse` is completed, releasing the serving coroutine immediately (e.g. for `sync.delay` or async callbacks).
    + fn defer() PendingResponse
    // Responds with status `code`, `content_type` and `body`.
    + fn send(body: local &[u8], code: u16 (200), content_type: local &[u8] ("text/plain; charset=utf-8"), headers: ?Headers (null), trailers: ?Headers (null)) void
    // Sends a `103 Early Hints` interim response (RFC 8297) before the final response.
    + fn send_early_hints(headers: Headers) void
    // Responds with status `code` and the file at `path`; responds 404 when it cannot be opened.
    + fn send_file(path: String, code: u16 (200), filename: ?String (null), headers: ?Headers (null)) void
    // Encodes `data` as JSON and sends it with `Content-Type: application/json`.
    + fn send_json(data: $T, code: u16 (200), headers: ?Headers (null), trailers: ?Headers (null)) void
    // Responds with a pre-built `Response`, including headers, trailers, files, streams or WebSocket upgrades. Useful inside a direct handler when delegating a route to code that returns `Response`.
    + fn send_response(response: Response) void
    // Responds with `code` and an empty `text/plain` body.
    + fn send_status(code: u16) void
    // Responds with status `code` and a body streamed from `reader`.
    + fn send_stream(reader: Reader, code: u16 (200), content_type: String ("application/octet-stream"), size: ?uint (null), filename: ?String (null), headers: ?Headers (null)) void
    // Answers with the WebSocket upgrade and runs `handler` on the connection once the response is sent; the direct-handler form of `WebSocket.upgrade`.
    + fn send_websocket(request: &RequestView, handler: fn(WebSocket)(), compression: ?bool (null), protocol: ?String (null), headers: ?Headers (null)) void
    // Answers with the WebSocket upgrade in event mode (parked between messages, callbacks dispatched on pooled coroutines); the direct-handler form of `WebSocket.upgrade_events`.
    + fn send_websocket_events(request: &RequestView, on_message: fn(WebSocket, &WebSocketMessageView)(), on_open: ?fn(WebSocket)() (null), on_close: ?fn(WebSocket)() (null), compression: ?bool (null), protocol: ?String (null), headers: ?Headers (null)) void
}
```

```js
// A route found by `Router.find`: the handler plus the positions of its `@name` parts.
+ class Route[T] {
    // The value registered with `Router.add`.
    + handler: T

    // Returns an independent copy of the route.
    + fn clone() Route[T]
    // Returns the value of one `@name` part (or `*` for a wildcard part) from `path`, like `params(path, decode).get(name)` without extracting the other parts.
    + fn param(path: local &[u8], name: local &[u8], decode: bool (true)) String !LookupError
    // Returns a zero-copy view of one `@name` part of `path`, not percent-decoded.
    + fn param_view(path: local &[u8], name: local &[u8]) local &[u8] !LookupError
    // Returns the values of the route's `@name` parts, taken from `path`, and the rest of the path matched by a `*` part under the name `*`.
    + fn params(path: local &[u8], decode: bool (true)) Map[String]
}
```

```js
// Maps a method and a URL path to a handler of type `T`.
+ class Router[T] {
    // Registers `handler` for `method` and the path pattern `path`.
    + fn add(method: String, path: String, handler: T) void
    // Returns the methods with a route for `path`, sorted.
    + fn allowed_methods(path: local &[u8]) Array[String]
    // Returns an independent copy of the router and its routes.
    + fn clone() Router[T]
    // Returns the route that matches `method` and `path`.
    + fn find(method: local &[u8], path: local &[u8]) Route[T] !LookupError
    // Creates an empty router; also backs `Router[T]{}` and default construction.
    + static fn new() Router[T]
}
```

```js
// Configuration for `http.security_headers` middleware.
+ struct SecurityHeaders {
    // `Content-Security-Policy` header value; `""` omits it.
    + content_security_policy: String
    // Appends `; includeSubDomains` to `Strict-Transport-Security`.
    + hsts_include_subdomains: bool
    // `Strict-Transport-Security` max-age in seconds (RFC 6797); `0` omits HSTS.
    + hsts_max_age: uint
    // Appends `; preload` to `Strict-Transport-Security`.
    + hsts_preload: bool
    // `Permissions-Policy` header value; `""` omits it.
    + permissions_policy: String
    // `Referrer-Policy` header value; `""` omits it.
    + referrer_policy: String
    // `X-Content-Type-Options` header value; `""` omits it.
    + x_content_type_options: String
    // `X-Frame-Options` header value (RFC 7034, e.g. `"DENY"` or `"SAMEORIGIN"`); `""` omits it.
    + x_frame_options: String
}
```

```js
// A multi-threaded HTTP/1.1 server, with optional TLS, HTTP/2 and HTTP/3.
+ class Server {
    // The `Alt-Svc` header advertised on TCP (HTTP/1.1 and HTTP/2) responses.
    + alt_svc: ?String
    // Optional delay in milliseconds before a worker checks for more idle keep-alive connections after waking a small batch, trading up to this much latency for fewer wake-ups under moderate load. 0 (default) wakes connections immediately.
    + batch_delay_ms: uint
    // How long each read of a request body may take, in milliseconds.
    + body_timeout_ms: uint
    // Compresses responses with zstd or gzip for clients that accept it: text, HTML, CSS, JavaScript, JSON, XML and SVG of at least 1 KiB, and such files up to 1 MiB.
    + compress: bool
    // The compression level `compress` uses, from 1 (fastest) to 9 (smallest). Defaults to 1: on JSON and HTML it is about 40% faster than level 6 and the output only a few percent larger, the trade nginx makes by default.
    + compress_level: uint
    // On Linux, plain connections live in io_uring's own table of sockets instead of the process's, so the open-file limit (`RLIMIT_NOFILE`) does not cap how many a server holds, and waiting connections receive into a buffer pool the kernel fills. Such a socket has no descriptor number: its local address and socket options are not available. Ignored with TLS, on other systems and on kernels before 5.19.
    + direct_descriptors: bool
    // How long a request head may take to arrive once it started, and how long the TLS handshake may take, in milliseconds.
    + header_timeout_ms: uint
    // The address the server listens on.
    ~ host: String
    // Enables HTTP/2: negotiated through ALPN with HTTP/1.1 as fallback when `tls` is configured, or cleartext HTTP/2 (`h2c` prior knowledge) with HTTP/1.1 as fallback without `tls`.
    + http2: bool
    // Origins advertised in an HTTP/2 `ORIGIN` frame (RFC 8336) on TLS connections for connection coalescing; `null` omits the frame, and an empty array sends an empty `ORIGIN` frame.
    + http2_origins: ?Array[String]
    // Enables HTTP/3 over QUIC (UDP) on the same port alongside the TCP listener.
    + http3: bool
    // How long a connection may wait for the next request, in milliseconds. Defaults to 75 seconds: an idle connection costs little, and a client that comes back within a minute keeps its connection.
    + idle_timeout_ms: uint
    // The number of open connections allowed; 0 means no limit, which is the default.
    + max_connections: uint
    // New requests are answered with 503 while the memory of the process, after a collection, is above this many bytes; 0 means no limit. Defaults to three quarters of `core.memory_limit`, so handlers that allocate a lot slow down the service instead of getting the process killed.
    + max_memory: uint
    // Maximum consecutive pipelined HTTP/1.1 requests served before closing the connection; 0 means no limit. Defaults to 64. Normal non-pipelined keep-alive requests reset the counter on every request.
    + max_pipeline_requests: uint
    // The largest accepted request body in bytes; 0 means no limit. Defaults to 2 MiB.
    + max_request_body_size: uint
    // The largest accepted request head (request line and headers) in bytes; 0 means no limit. Defaults to 16 KiB.
    + max_request_header_size: uint
    // The combined size of the request bodies being received at once, over all connections, in bytes; 0 means no limit. Defaults to a quarter of `core.memory_limit`, so uploads alone cannot run the process out of memory.
    + max_server_wide_body_size: uint
    // The lowest speed of a request body or a response in bytes per second, measured over `body_timeout_ms` and `write_timeout_ms`; 0 means no minimum. A connection below it is closed, so a client cannot hold a large buffer by sending or reading a little at a time.
    + min_transfer_rate: uint
    // The port the server listens on.
    ~ port: u16
    // Lets several processes listen on the same port at once (`SO_REUSEPORT`; not on Windows). Start the new process, then stop the old one, for a restart without refused connections.
    + reuse_port: bool
    // Whether the server prints startup, connection and error messages.
    + show_info: bool
    // Stops the server when `SIGINT` or `SIGTERM` arrives (and `SIGHUP` where it exists): the listener closes, in-flight requests get `stop_on_signal_timeout_ms` to finish, and `start` returns. Combine with `reuse_port` for restarts without refused connections.
    + stop_on_signal: bool
    // How long in-flight requests may take after a stop signal, in milliseconds.
    + stop_on_signal_timeout_ms: uint
    // How often to check the primary listener's TLS certificate and private key files on disk and reload them without dropping connections, in milliseconds; 0 disables automatic reloading.
    + tls_reload_interval_ms: uint
    // Whether WebSocket upgrades accept the permessage-deflate extension (RFC 7692) when the client offers it. Off by default: compression saves bandwidth but costs CPU per message. `WebSocket.upgrade` and `send_websocket` can choose per endpoint.
    + websocket_compression: bool
    // The DEFLATE level messages are compressed with, from 1 (fastest) to 9 (smallest); 0 sends them uncompressed. Defaults to 6.
    + websocket_compression_level: uint
    // Messages shorter than this many bytes are sent uncompressed. Defaults to 256.
    + websocket_compression_min_size: uint
    // How long each socket write may take, in milliseconds.
    + write_timeout_ms: uint

    // Adds another listening address and port that shares this server's worker threads, handler, middleware, static directories and limits.
    + fn add_listener(host: String, port: u16) Listener
    // Wraps the handler in `middleware`, which runs for every request that reaches the handler.
    + fn add_middleware(middleware: atomic fn(Request, atomic fn(Request)(Response))(Response)) void
    // Serves files from the directory `dir` under `route_prefix` before a request reaches the handler.
    + fn add_static_dir(route_prefix: String, dir: String, index: ?String (null), cache_control: ?String (null)) void !io:IoError
    // Adds an additional TLS certificate selected by SNI for `hostname` on the primary listener.
    + fn add_tls_cert(hostname: String, certificate_file: String, private_key_file: String) void !HttpError
    // Sets the handler that answers each request: a regular handler that gets a `Request` and returns a `Response`, or a direct handler that gets a `&RequestView` and answers through a `ResponseWriter`.
    + fn handle(handler: atomic fn(&RequestView, ResponseWriter)() | atomic fn(Request)(Response)) void
    // Creates a server for `host` and `port`; nothing is opened until `start`.
    + static fn new(host: String, port: u16, handler: atomic fn(&RequestView, ResponseWriter)() | atomic fn(Request)(Response) (handler_default)) Server
    // Reloads the primary listener's TLS certificate and private key from disk without dropping active connections.
    + fn reload_tls() void !HttpError
    // Stops accepting connections and gives in-flight requests `timeout_ms` to finish.
    + fn request_shutdown(timeout_ms: uint (5000)) void
    // Sets the largest accepted request body in bytes for requests whose path matches `route_prefix`; 0 means no limit.
    + fn set_max_request_body_size(route_prefix: String, max_bytes: uint) void
    // Calls `request_shutdown` and waits for the workers to finish.
    + fn shutdown(timeout_ms: uint (5000)) bool
    // Serves until `request_shutdown`/`shutdown` and every worker has drained.
    + fn start(worker_count: uint (0)) void !HttpError
    // Serves over TLS with the given PEM certificate and private key files.
    + fn tls(certificate_file: String, private_key_file: String, min_version: TlsVersion (net.TlsVersion.tls_1_2), cipher_list: ?String (null), cipher_suites: ?String (null)) void !HttpError
    // Asks every client for a certificate that leads to a CA in the PEM file `ca_file` (mutual TLS); call it after `tls` and before `start`.
    + fn tls_client_ca(ca_file: String, required: bool (true)) void !HttpError
}
```

```js
// One structured Server-Sent Event (`text/event-stream`) sent through `Response.event_stream`.
+ class ServerEvent {
    // Event payload; each line is emitted as a `data:` field.
    + data: String
    // Optional event type (`event:` field), matched by `EventSource.addEventListener`.
    + event: ?String
    // Optional event ID (`id:` field), sent back by clients in `Last-Event-ID`.
    + id: ?String
    // Optional client reconnection delay in milliseconds (`retry:` field); `0` omits it.
    + retry_ms: uint
}
```

```js
// A WebSocket connection (RFC 6455), on the server or the client side.
+ class WebSocket {
    // The close code received from the peer, or the one sent when this side closed first; 0 while open, 1006 when the connection dropped without a close frame.
    ~ close_code: u16
    // The close reason that came with `close_code`, or `null` when none was sent.
    ~ close_reason: ?String
    // The largest message accepted, in bytes (after decompression); a larger one closes the connection with code 1009. Defaults to 16 MB.
    + max_message_size: uint
    // The subprotocol agreed in the handshake (`Sec-WebSocket-Protocol`), or `null` for none.
    ~ protocol: ?String

    // Performs the closing handshake and closes the socket.
    + fn close(code: u16 (1000), reason: ?String (null), timeout_ms: uint (1000)) void !WebSocketError
    // Connects to a `ws://` or `wss://` server and completes the opening handshake.
    + static fn connect(url: String, options: ?Options (null)) WebSocket !WebSocketError
    // Whether the connection is closed, from either side.
    + get is_closed: bool
    // The address of the peer.
    + fn peer_address() SocketAddress !net:NetError
    // Sends a ping; the peer answers with a pong that `read` consumes.
    + fn ping(data: local &[u8] ("")) void !WebSocketError
    // Waits for the next text or binary message.
    + fn read() WebSocketMessage !WebSocketError
    // Like `read`, but writes the payload to `out` and returns the message type.
    + fn read_into(out: Writer) WebSocketMessageType !WebSocketError
    // Makes a blocked `read` or `write` fail with `cancelled` when `token` is cancelled.
    + fn set_cancel(token: CancelToken) void
    // Sets the socket timeouts in milliseconds; 0 waits forever.
    + fn set_timeouts(read_timeout_ms: uint, write_timeout_ms: uint) void
    // Answers a server request with the WebSocket upgrade, then runs `handler` on the connection.
    + static fn upgrade(request: Request, handler: fn(WebSocket)(), compression: ?bool (null), protocol: ?String (null), headers: ?Headers (null)) Response
    // Answers a server request with the WebSocket upgrade using event callbacks.
    + static fn upgrade_events(request: Request, on_message: fn(WebSocket, &WebSocketMessageView)(), on_open: ?fn(WebSocket)() (null), on_close: ?fn(WebSocket)() (null), compression: ?bool (null), protocol: ?String (null), headers: ?Headers (null)) Response
    // Sends `text` as one text message; the bytes must be UTF-8.
    + fn write(text: local &[u8]) void !WebSocketError
    // Sends `data` as one binary message.
    + fn write_binary(data: local &[u8]) void !WebSocketError
    // Sends a message prepared with `WebSocketFrame`, for sending one message to many connections.
    + fn write_frame(frame: WebSocketFrame) void !WebSocketError
    // Sends several prepared messages in order, as `write_frame` does one by one.
    + fn write_frames(frames: local &[WebSocketFrame]) void !WebSocketError
}
```

```js
// Thrown by `WebSocket` methods.
+ union WebSocketError {
    protocol
    too_large
    handshake
    invalid_url
    invalid_request
    net(NetError) $auto

    // Returns the underlying `io.IoError` if this error came from socket I/O, or `null`.
    + fn io_error() ?(IoError)
    + fn to_string() String
}
```

```js
// A text or binary message prepared once and sent to many WebSockets with `WebSocket.write_frame`.
+ class WebSocketFrame {
    // Prepares a binary message.
    + static fn binary(data: local &[u8]) WebSocketFrame
    // Prepares a text message; `data` must be UTF-8.
    + static fn text(data: local &[u8]) WebSocketFrame
}
```

```js
// One complete message received over a `WebSocket`.
+ class WebSocketMessage {
    // The message payload; valid UTF-8 for a text message.
    + data: String
    // Whether the message is text or binary.
    + type: WebSocketMessageType

    // Whether this is a text message.
    + get is_text: bool
}
```

```js
// A non-escaping zero-copy view of a WebSocket message, borrowing from the connection's read buffer for the duration of an `upgrade_events` callback.
+ local struct WebSocketMessageView {
    // The message payload; valid UTF-8 for a text message.
    + data: local &[u8]
    // Whether the message is text or binary.
    + type: WebSocketMessageType

    // Whether this is a text message.
    + get is_text: bool
    // Copies the borrowed payload into an owned `WebSocketMessage`.
    + fn to_message() WebSocketMessage
}
```

# io

## Aliases for 'io'

```js
alias Fd for i32
// The descriptor value of no descriptor: -1.
+ value INVALID_FD (-1)
```

## Enums for 'io'

```js
// Newline translation mode of a descriptor, for `set_mode`.
+ enum Mode { text, binary }
// The reference point of a seek offset.
+ enum SeekFrom { start, current, end }
```

## Functions for 'io'

```js
// Suspends the current coroutine until `fd` is readable (`read`) and/or writable (`write`).
+ fn await_fd(fd: i32, read: bool, write: bool, timeout_ms: uint (0)) PollEvent
// Suspends the current coroutine until the socket `fd` is readable and/or writable.
+ fn await_socket_fd(fd: i32, read: bool, write: bool, timeout_ms: uint (0)) PollEvent
// Closes `fd`; it must not be used afterwards.
+ fn close(fd: i32) void !IoError
// Copies `reader` into `writer` until the reader is exhausted and returns the bytes copied.
+ fn copy(reader: Reader, writer: Writer, chunk_size: uint (65536)) uint !IoError
// Copies up to `limit` bytes from `reader` into `writer` and returns the bytes copied.
+ fn copy_n(reader: Reader, writer: Writer, limit: uint, chunk_size: uint (65536)) uint !IoError
// Returns an `io.Writer` that discards everything written to it; cached per thread.
+ fn discard() Discard
// Wakes pending socket I/O on `fd` and makes later I/O on it fail, without releasing it.
+ fn interrupt_fd(fd: i32) void
// Writes `msg` to standard output, without a newline.
+ fn print(msg: String) void
// Writes `msg` and a newline to standard output.
+ fn println(msg: String) void
// Reads up to `buf.length` bytes from `fd` into `buf` and returns the number read.
+ fn read(fd: i32, buf: local mut &[u8], offset: ?uint (null)) uint !IoError
// Reads `reader` until it is exhausted and returns everything read.
+ fn read_all(reader: Reader, chunk_size: uint (65536)) ByteBuffer !IoError
// Fills all of `buf` from `reader`, retrying short reads until every byte is read.
+ fn read_exact(reader: Reader, buf: local mut &[u8]) void !IoError
// Reads like `read`, but always blocks the thread, even inside a coroutine.
+ fn read_sync(fd: i32, buf: local mut &[u8], offset: ?uint (null)) uint !IoError
// Moves the position of `fd` to `offset` bytes from `from` and returns the new position.
+ fn seek(fd: i32, offset: int, from: SeekFrom (SeekFrom.start)) uint !IoError
// Marks `fd` close-on-exec, so a program started with `core.Process.run` or `core.exec` does not inherit it. Every descriptor the standard library creates for itself is marked this way; the flag only matters for descriptors handed out by other code. Does nothing on Windows, where children only inherit the handles they are given.
+ fn set_close_on_exec(fd: i32) void !IoError
// Sets the newline translation mode of a C runtime descriptor such as 0, 1 or 2.
+ fn set_mode(fd: i32, mode: Mode) void !IoError
// Turns non-blocking mode of `fd` on or off.
+ fn set_nonblocking(fd: i32, value: bool) void !IoError
// Returns the standard error stream as an `io.Writer`; cached per thread.
+ fn stderr() StdStream
// Returns the standard input stream as an `io.Reader`; cached per thread.
+ fn stdin() StdStream
// Returns the standard output stream as an `io.Writer`; cached per thread.
+ fn stdout() StdStream
// Flushes the data written to `fd` to disk.
+ fn sync(fd: i32, data_only: bool (false)) void !IoError
// Writes up to `data.length` bytes of `data` to `fd` and returns the number written.
+ fn write(fd: i32, data: local &[u8], offset: ?uint (null)) uint !IoError
// Writes all of `data` to `writer`, retrying short writes until every byte is written.
+ fn write_all(writer: Writer, data: local &[u8]) void !IoError
```

## Classes for 'io'

```js
// Buffers reads from an `io.Reader` so small reads avoid repeated underlying calls.
+ class BufReader is Reader {
    // Number of unread bytes currently held in the buffer.
    + get buffered: uint
    // Size of the internal buffer in bytes.
    + get capacity: uint
    // Marks up to `count` buffered bytes as read.
    + fn consume(count: uint) void
    // Skips up to `count` bytes and returns the number of bytes actually skipped.
    + fn discard(count: uint) uint !IoError
    // Returns a view of the currently buffered bytes, filling from the underlying reader once if the buffer is empty.
    + fn fill() &[u8] !IoError
    // Returns the underlying reader.
    + fn inner() Reader
    // Creates a buffered reader over `reader` with an internal buffer of `capacity` bytes (at least 1).
    + static fn new(reader: Reader, capacity: uint (8192)) BufReader
    // Returns the next byte without consuming it, or `null` at the end of input.
    + fn peek() ?u8 !IoError
    // Reads up to `buf.length` bytes into `buf` and returns the count; 0 at the end of input.
    + fn read(buf: local mut &[u8]) uint !IoError
    // Reads and consumes one byte, or returns `null` at the end of input.
    + fn read_byte() ?u8 !IoError
    // Returns the next line without its `\n` or `\r\n`, or `null` at the end of input.
    + fn read_line() ?String !IoError
    // Writes the next line to `out` without its `\n` or `\r\n` and returns the bytes written, or `null` at the end of input.
    + fn read_line_into(out: Writer) ?uint !IoError
    // Returns the bytes up to, not including, the next `delimiter`, or `null` at the end.
    + fn read_until(delimiter: u8) ?String !IoError
    // Writes the bytes up to, not including, the next `delimiter` to `out` and returns the bytes written, or `null` at the end of input.
    + fn read_until_into(delimiter: u8, out: Writer) ?uint !IoError
    // Switches to `reader` and discards any unread buffered bytes, reusing the buffer.
    + fn reset(reader: Reader) void
}
```

```js
// Buffers writes to an `io.Writer` so small writes are combined into larger chunks.
+ class BufWriter is Writer {
    // Remaining free space in the buffer before the next flush.
    + get available: uint
    // Number of bytes currently waiting in the buffer.
    + get buffered: uint
    // Size of the internal buffer in bytes.
    + get capacity: uint
    // Writes all buffered bytes to the underlying writer.
    + fn flush() void !IoError
    // Returns the underlying writer.
    + fn inner() Writer
    // Creates a buffered writer over `writer` with an internal buffer of `capacity` bytes (at least 1).
    + static fn new(writer: Writer, capacity: uint (8192)) BufWriter
    // Switches to `writer` and discards any unflushed buffered bytes, reusing the buffer.
    + fn reset(writer: Writer) void
    // Writes `data` into the buffer, flushing to the underlying writer when full.
    + fn write(data: local &[u8]) uint !IoError
    // Buffers a single byte, flushing first if the buffer is full.
    + fn write_byte(byte: u8) void !IoError
}
```

```js
// A resource that is released with `close`.
+ interface Closer {
    // Releases the resource.
    + fn close() void !IoError
}
```

```js
// An `io.Writer` that accepts and discards all bytes without doing any work.
+ class Discard is Writer {
    // Creates a discard writer.
    + static fn new() Discard
    // Discards `data` and returns `data.length`.
    + fn write(data: local &[u8]) uint !IoError
}
```

```js
// Thrown by file, stream, process and socket I/O.
+ union IoError {
    open
    access
    read
    write
    exists
    os
    closed
    timeout
    range
    cancelled

    + fn to_string() String
}
```

```js
// Reads at most `remaining` bytes from an underlying `io.Reader`.
+ class LimitReader is Reader {
    // Number of bytes left to read before reporting end of input.
    ~ remaining: uint

    // Creates a reader that yields at most `limit` bytes from `reader`.
    + static fn new(reader: Reader, limit: uint) LimitReader
    // Reads up to `min(buf.length, remaining)` bytes from the underlying reader.
    + fn read(buf: local mut &[u8]) uint !IoError
}
```

```js
// Reads a `Reader` line by line, buffering its input.
+ class LineReader {
    // Returns every remaining line, split as `read_line` does.
    + fn lines() Array[String] !IoError
    // Creates a line reader over `reader` that reads `chunk_size` bytes at a time.
    + static fn new(reader: Reader, chunk_size: uint (65536)) LineReader
    // Returns the next line without its `\n` or `\r\n`, or `null` once the input is exhausted.
    + fn read_line() ?String !IoError
    // Writes the next line to `out` as `read_line` returns it and returns the bytes written, or `null` once the input is exhausted.
    + fn read_line_into(out: Writer) ?uint !IoError
    // Returns the bytes up to, not including, the next `delimiter`, or `null` at the end.
    + fn read_until(delimiter: u8) ?String !IoError
    // Writes the bytes up to, not including, the next `delimiter` to `out` and returns the bytes written, or `null` at the end of the input.
    + fn read_until_into(delimiter: u8, out: Writer) ?uint !IoError
    // Switches to `reader` and discards any unread buffered bytes, reusing the buffer.
    + fn reset(reader: Reader) void
}
```

```js
// Duplicates every write to all wrapped `io.Writer` targets in order.
+ class MultiWriter is Writer {
    // Appends another target writer.
    + fn add(writer: Writer) void
    // Creates a writer that forwards writes to each writer in `writers`.
    + static fn new(writers: ...Writer) MultiWriter
    // Writes all of `data` to every target writer and returns `data.length`.
    + fn write(data: local &[u8]) uint !IoError
}
```

```js
// A source of bytes that is read one buffer at a time.
+ interface Reader {
    // Reads up to `buf.length` bytes into `buf` and returns the count; 0 means the end of input.
    + fn read(buf: local mut &[u8]) uint !IoError
}
```

```js
// A stream with a movable position.
+ interface Seeker {
    // Moves the position to `offset` bytes from `from` and returns the new position.
    + fn seek(offset: int, from: SeekFrom) uint !IoError
}
```

```js
// One of the process's standard streams; get one from `stdin`, `stdout` or `stderr`.
+ class StdStream is Reader, Writer {
    // Whether `read` is allowed; only for stdin.
    ~ can_read: bool
    // Whether `write` is allowed; only for stdout and stderr.
    ~ can_write: bool
    // The descriptor: 0, 1 or 2.
    ~ fd: i32

    // Returns whether this stream is connected to an interactive terminal (TTY), as opposed to a pipe, file, or socket.
    + fn is_terminal() bool
    // Reads up to `buf.length` bytes into `buf` and returns the count; 0 at the end of input.
    + fn read(buf: local mut &[u8]) uint !IoError
    // Writes all of `data` and returns its length.
    + fn write(data: local &[u8]) uint !IoError
}
```

```js
// A destination for bytes.
+ interface Writer {
    // Writes bytes from `data` and returns the count, which may be less than `data.length`.
    + fn write(data: local &[u8]) uint !IoError
}
```

# json

## Enums for 'json'

```js
// The type of a JSON value, as reported by `Value.kind`.
+ enum Kind { null, string, bool, int, float, array, object }
```

## Functions for 'json'

```js
// Parses JSON text into a `Value`.
+ fn decode(json: $S, max_depth: uint (JSON_MAX_DEPTH), max_bytes: uint (JSON_MAX_BYTES), max_entries: uint (JSON_MAX_ENTRIES)) Value !ParseError
// Parses JSON text directly into `T`, without building an intermediate `Value`.
+ fn decode_to[T](json: String | local &[u8], max_depth: uint (JSON_MAX_DEPTH), max_bytes: uint (JSON_MAX_BYTES), max_entries: uint (JSON_MAX_ENTRIES)) T !DecodeError
// Returns the empty value of a kind: `null`, `""`, `false`, `0`, `0.0`, `[]` or `{}`.
+ fn default_value(kind: Kind) Value
// Returns `data` encoded as JSON text; `pretty` adds newlines and four-space indentation.
+ fn encode(data: $T, pretty: bool (false)) String
// Writes `data` encoded as JSON to `out` and returns the bytes written; see `encode`.
+ fn encode_into(data: $T, out: $W, pretty: bool (false)) uint !io:IoError
// Converts `data` to a JSON value.
+ fn from(data: $T) Value
// Returns a JSON array holding `values`, or an empty array when `values` is `null`.
+ fn new_array(values: ?Array[Value] (null)) Array[Value]
// Returns `value` as a JSON boolean.
+ fn new_bool(value: bool) Value
// Returns `value` as a JSON number with a float representation.
+ fn new_float(value: float) Value
// Returns `value` as a JSON number with an integer representation.
+ fn new_int(value: int) Value
// Returns the JSON `null` value.
+ fn new_null() Value
// Returns a JSON object holding `values`, or an empty object when `values` is `null`.
+ fn new_object(values: ?Map[Value] (null)) Map[Value]
// Returns `value` as a JSON string.
+ fn new_string(value: String) Value
// Parses JSON text into a `View` of its top-level value.
+ fn read(json: String, max_depth: uint (JSON_MAX_DEPTH), max_bytes: uint (JSON_MAX_BYTES), max_entries: uint (JSON_MAX_ENTRIES)) View !ParseError
```

## Classes for 'json'

```js
// Thrown by typed decoding when the input does not fit the target type.
+ union DecodeError {
    wrong_type(String, uint, u8)
    missing(String, uint)
    parse(ParseError) $auto

    + get at_index: uint
    + get character: u8
    + get message: String
    + fn to_string() String
}
```

```js
// A reusable mutable JSON document backed by flat arena storage.
+ class Document {
    // Resets the document to `null` while keeping internal buffer capacity for reuse.
    + fn clear() void
    // Returns the document encoded as JSON text.
    + fn encode(pretty: bool (false)) String
    // Writes the document encoded as JSON text to `out` and returns the bytes written.
    + fn encode_into(out: $W, pretty: bool (false)) uint !io:IoError
    // Creates an empty reusable JSON document whose root is `null`.
    + static fn new() Document
    // Creates a new empty array node owned by this document.
    + fn new_array() View
    // Creates a new bool node owned by this document.
    + fn new_bool(value: bool) View
    // Creates a new float node owned by this document.
    + fn new_float(value: float) View
    // Creates a new integer node owned by this document.
    + fn new_int(value: int) View
    // Returns a `null` node owned by this document.
    + fn new_null() View
    // Creates a new empty object node owned by this document.
    + fn new_object() View
    // Creates a new string node owned by this document.
    + fn new_string(value: String) View
    // Parses JSON text into this document and returns its root `View`.
    + fn parse(json: local &[u8], max_depth: uint (JSON_MAX_DEPTH), max_bytes: uint (JSON_MAX_BYTES), max_entries: uint (JSON_MAX_ENTRIES)) View !ParseError
    // Returns the root value of the document, or `null` when empty.
    + get root: View
    // Sets the document's root value and returns the new root `View`.
    + fn set_root(value: $V) View
}
```

```js
// Thrown when JSON input cannot be parsed.
+ union ParseError {
    invalid(String, uint, u8)
    too_deep(String, uint)
    too_large(String, uint)

    + get at_index: uint
    + get character: u8
    + get message: String
    + fn to_string() String
}
```

```js
// A JSON value: `null`, a string, an integer, a float, a bool, an array or an object.
+ union Value : String | Array[Value] | Map[Value] | bool | float | int | null {
    // Appends `value` to the array and returns it.
    + fn append(value: Value) Value
    // Appends a bool; see `append` for what is returned.
    + fn append_bool(value: bool) Value
    // Appends a float; see `append` for what is returned.
    + fn append_float(value: float) Value
    // Appends an integer; see `append` for what is returned.
    + fn append_int(value: int) Value
    // Appends `null`; see `append` for what is returned.
    + fn append_null() Value
    // Appends a string; see `append` for what is returned.
    + fn append_string(value: String) Value
    // Returns the array held, or a new empty array when the value is not an array.
    + get array: Array[Value]
    // Returns the array held.
    + fn array_value() Array[Value] !LookupError
    // Returns the bool held, or `false` when the value is not a bool.
    + get bool: bool
    // Returns the bool held.
    + fn bool_value() bool !LookupError
    // Returns the value encoded as JSON text; see `json.encode`.
    + fn encode(pretty: bool (false)) String
    // Writes the value encoded as JSON to `out` and returns the bytes written; see `json.encode_into`.
    + fn encode_into(out: $W, pretty: bool (false)) uint !io:IoError
    // Returns the number held as a float, or `0.0` when the value is not a number.
    + get float: float
    // Returns the number held as a float; an integer is converted.
    + fn float_value() float !LookupError
    // Returns the object member named `key` or the array item at index `key`.
    + fn get(key: String | uint) Value
    // Returns the array at `key`.
    + fn get_array(key: String | uint) Array[Value] !LookupError
    // Returns the bool at `key`.
    + fn get_bool(key: String | uint) bool !LookupError
    // Returns the number at `key` as a float; an integer is converted.
    + fn get_float(key: String | uint) float !LookupError
    // Returns the integer at `key`; a whole float counts as its integer.
    + fn get_int(key: String | uint) int !LookupError
    // Returns the object at `key`.
    + fn get_object(key: String | uint) Map[Value] !LookupError
    // Returns the object member named `key` or the array item at index `key`.
    + fn get_required(key: String | uint) Value !LookupError
    // Returns the string at `key`.
    + fn get_string(key: String | uint) String !LookupError
    // Returns whether an object member named `key` or an array item at index `key` exists.
    + fn has(key: String | uint) bool
    // Returns whether the value at `key` exists and is an array.
    + fn has_array(key: String | uint) bool
    // Returns whether the value at `key` exists and is a bool.
    + fn has_bool(key: String | uint) bool
    // Returns whether the value at `key` exists and is a number, i.e. whether `get_float` succeeds; an integer counts.
    + fn has_float(key: String | uint) bool
    // Returns whether the value at `key` exists and is an integer.
    + fn has_int(key: String | uint) bool
    // Returns whether the value at `key` exists and is an object.
    + fn has_object(key: String | uint) bool
    // Returns whether the value at `key` exists and is a string.
    + fn has_string(key: String | uint) bool
    // Returns the integer held, or `0` when the value is not an integer.
    + get int: int
    // Returns the integer held; a whole float counts as its integer (`3.0` gives `3`).
    + fn int_value() int !LookupError
    // Returns whether the value is an array.
    + get is_array: bool
    // Returns whether the value is a bool.
    + get is_bool: bool
    // Returns whether the value is a float.
    + get is_float: bool
    // Returns whether the value is an integer.
    + get is_int: bool
    // Returns whether the value is of kind `kind`.
    + fn is_kind(kind: Kind) bool
    // Returns whether the value is `null`.
    + get is_null: bool
    // Returns whether the value is an integer or a float.
    + get is_number: bool
    // Returns whether the value is an object.
    + get is_object: bool
    // Returns whether the value is a string.
    + get is_string: bool
    // Returns the kind of value held.
    + get kind: Kind
    // Returns the kind as a lowercase name: `"null"`, `"string"`, `"int"`, `"float"`, `"bool"`, `"array"` or `"object"`.
    + fn kind_name() String
    // Returns the number of items or members, the byte length of a string, or `0` otherwise.
    + get length: uint
    // Returns the object held, or a new empty object when the value is not an object.
    + get object: Map[Value]
    // Returns the object held.
    + fn object_value() Map[Value] !LookupError
    // Inserts `value` at the start of the array and returns it.
    + fn prepend(value: Value) Value
    // Removes the object member named `key` or the array item at index `key`, and returns the container.
    + fn remove(key: String | uint) Value
    // Sets the member named `key` or the array item at index `key`, and returns the container.
    + fn set(key: String | uint, value: Value) Value
    // Sets `key` to a bool; see `set` for how the container is chosen and returned.
    + fn set_bool(key: String | uint, value: bool) Value
    // Sets `key` to a float; see `set` for how the container is chosen and returned.
    + fn set_float(key: String | uint, value: float) Value
    // Sets `key` to an integer; see `set` for how the container is chosen and returned.
    + fn set_int(key: String | uint, value: int) Value
    // Sets `key` to `null`; see `set` for how the container is chosen and returned.
    + fn set_null(key: String | uint) Value
    // Sets `key` to a string; see `set` for how the container is chosen and returned.
    + fn set_string(key: String | uint, value: String) Value
    // Returns the value as text; any kind converts.
    + get string: String
    // Returns the string held.
    + fn string_value() String !LookupError
    // Converts the value to `T`.
    + fn to_type[T]() T !LookupError
}
```

```js
// A value inside a `json.Document`, made by `Document.parse`, `Document.new_*`, or `json.read`. Small and free to copy; it keeps its document alive.
+ struct View {
    // Appends `value` to the array and returns this view; does nothing when this view is not an array.
    + fn append(value: $V) View
    // Appends a bool to the array and returns this view.
    + fn append_bool(value: bool) View
    // Appends a float to the array and returns this view.
    + fn append_float(value: float) View
    // Appends an integer to the array and returns this view.
    + fn append_int(value: int) View
    // Appends `null` to the array and returns this view.
    + fn append_null() View
    // Appends a string to the array and returns this view.
    + fn append_string(value: String) View
    // Returns this view when it holds an array, or a `null` view, which reads as empty.
    + get array: View
    // Returns this view.
    + fn array_value() View !LookupError
    // Returns the bool held, or `false` when the value is not a bool.
    + get bool: bool
    // Returns the bool held.
    + fn bool_value() bool !LookupError
    // Returns the value encoded as JSON text; see `json.encode`.
    + fn encode(pretty: bool (false)) String
    // Writes the value encoded as JSON text to `out` and returns the bytes written.
    + fn encode_into(out: $W, pretty: bool (false)) uint !io:IoError
    // Returns the number held as a float, or `0.0` when the value is not a number.
    + get float: float
    // Returns the number held as a float; an integer is converted.
    + fn float_value() float !LookupError
    // Returns the object member named `key` or the array item at index `key`.
    + fn get(key: String | uint) View
    // Returns the array at `key` as a view.
    + fn get_array(key: String | uint) View !LookupError
    // Returns the bool at `key`.
    + fn get_bool(key: String | uint) bool !LookupError
    // Returns the number at `key` as a float; an integer is converted.
    + fn get_float(key: String | uint) float !LookupError
    // Returns the integer at `key`; a whole float counts as its integer.
    + fn get_int(key: String | uint) int !LookupError
    // Returns the object at `key` as a view.
    + fn get_object(key: String | uint) View !LookupError
    // Returns the object member named `key` or the array item at index `key`.
    + fn get_required(key: String | uint) View !LookupError
    // Returns the string at `key`.
    + fn get_string(key: String | uint) String !LookupError
    // Returns whether an object member named `key` or an array item at index `key` exists.
    + fn has(key: String | uint) bool
    // Returns whether the value at `key` exists and is an array.
    + fn has_array(key: String | uint) bool
    // Returns whether the value at `key` exists and is a bool.
    + fn has_bool(key: String | uint) bool
    // Returns whether the value at `key` exists and is a number, i.e. whether `get_float` succeeds; an integer counts.
    + fn has_float(key: String | uint) bool
    // Returns whether the value at `key` exists and is an integer.
    + fn has_int(key: String | uint) bool
    // Returns whether the value at `key` exists and is an object.
    + fn has_object(key: String | uint) bool
    // Returns whether the value at `key` exists and is a string.
    + fn has_string(key: String | uint) bool
    // Returns the integer held, or `0` when the value is not an integer.
    + get int: int
    // Returns the integer held; a whole float counts as its integer.
    + fn int_value() int !LookupError
    // Returns whether the value is an array.
    + get is_array: bool
    // Returns whether the value is a bool.
    + get is_bool: bool
    // Returns whether the value is a float.
    + get is_float: bool
    // Returns whether the value is an integer.
    + get is_int: bool
    // Returns whether the value is `null`, which a missing member or item also reads as.
    + get is_null: bool
    // Returns whether the value is an integer or a float.
    + get is_number: bool
    // Returns whether the value is an object.
    + get is_object: bool
    // Returns whether the value is a string.
    + get is_string: bool
    // Returns the kind of value held.
    + get kind: Kind
    // Returns the number of items or members, the byte length of a string, or `0` otherwise.
    + get length: uint
    // Returns this view when it holds an object, or a `null` view, which reads as empty.
    + get object: View
    // Returns this view.
    + fn object_value() View !LookupError
    // Inserts `value` at the start of the array and returns this view; does nothing when this view is not an array.
    + fn prepend(value: $V) View
    // Removes the object member named `key` or the array item at index `key`, and returns this view. Remaining members keep their order; does nothing when absent or not a matching container.
    + fn remove(key: String | uint) View
    // Reverses the array items in `[from, to)` in place (`to` is exclusive and clamped to `length`); does nothing when this view is not an array or fewer than two items are in range.
    + fn reverse_range(from: uint, to: uint) void
    // Sets the object member named `key` or the array item at index `key`, and returns this view.
    + fn set(key: String | uint, value: $V) View
    // Sets `key` to a bool and returns this view.
    + fn set_bool(key: String | uint, value: bool) View
    // Sets `key` to a float and returns this view.
    + fn set_float(key: String | uint, value: float) View
    // Sets `key` to an integer and returns this view.
    + fn set_int(key: String | uint, value: int) View
    // Sets `key` to `null` and returns this view.
    + fn set_null(key: String | uint) View
    // Sets `key` to a string and returns this view.
    + fn set_string(key: String | uint, value: String) View
    // Returns the value as text; any kind converts, as `Value.string` does.
    + get string: String
    // Returns the string held.
    + fn string_value() String !LookupError
    // Exchanges the array items at `index_a` and `index_b`; does nothing when this view is not an array or either index is out of range.
    + fn swap(index_a: uint, index_b: uint) void
    // Converts to a `Value`, so `json.from` takes a view.
    + fn to_json_value() Value
    // Returns a `Value` holding a copy of this part of the document, which can be changed.
    + fn to_value() Value
}
```

```js
// The key `each` gives for a `View`: a member's name, or an item's index.
+ struct ViewKey {
    // Returns the item's index, or `0` for a member's name.
    + get int: int
    // Returns the member's name, or the item's index as text.
    + get string: String
}
```

# log

## Enums for 'log'

```js
// How records are written: `text` as one readable line each, `json` as one JSON object per line for log collectors.
+ enum Format { text, json }
// How important a log record is. A logger drops records below its level.
+ enum Level { debug, info, warn, error }
```

## Functions for 'log'

```js
// Writes a debug record with this thread's logger; see `Logger.write`.
+ fn debug(message: local &[u8], fields: ?Map[Field] (null)) void
// Returns this thread's logger, which the functions of this namespace write with.
+ fn default() Logger
// Returns whether a record of `level` would be written.
+ fn enabled(level: Level) bool
// Writes an error record with this thread's logger; see `Logger.write`.
+ fn error(message: local &[u8], fields: ?Map[Field] (null)) void
// Writes an info record with this thread's logger; see `Logger.write`.
+ fn info(message: local &[u8], fields: ?Map[Field] (null)) void
// Returns the lowest level that is written.
+ fn level() Level
// Returns the level named `name`: `debug`, `info`, `warn` (or `warning`) or `error`, in any case, such as from an environment variable.
+ fn parse_level(name: local &[u8]) Level !LookupError
// Sets the record layout for every thread; `text` at the start.
+ fn set_format(format: Format) void
// Sets the lowest level that is written, for every thread; `info` at the start.
+ fn set_level(level: Level) void
// Makes timestamps use the local time zone instead of UTC, for every thread.
+ fn set_local_time(enabled: bool) void
// Appends records to the file at `path`, created when missing, for every thread.
+ fn to_file(path: String) void !io:IoError
// Writes records to standard error, for every thread; the destination at the start.
+ fn to_stderr() void
// Writes records to standard output, for every thread.
+ fn to_stdout() void
// Writes a warning record with this thread's logger; see `Logger.write`.
+ fn warn(message: local &[u8], fields: ?Map[Field] (null)) void
// Returns this thread's logger with `fields` added to every record; see `Logger.with`.
+ fn with(fields: Map[Field]) Logger
```

## Classes for 'log'

```js
// The value of a log field: text, a number, a bool or null.
+ union Field : String | bool | float | int | uint | null {
}
```

```js
// Writes log records to one `io.Writer`, one write per record.
+ class Logger {
    // The layout of the records.
    + format: Format
    // The lowest level that is written.
    + level: Level
    // Whether timestamps use the local time zone instead of UTC.
    + local_time: bool

    // Writes a debug record.
    + fn debug(message: local &[u8], fields: ?Map[Field] (null)) void
    // Returns whether a record of `level` would be written; use it to skip preparing expensive fields.
    + fn enabled(level: Level) bool
    // Writes an error record.
    + fn error(message: local &[u8], fields: ?Map[Field] (null)) void
    // Writes an info record.
    + fn info(message: local &[u8], fields: ?Map[Field] (null)) void
    // Returns a logger that writes to `out`, standard error when it is null.
    + static fn new(out: ?Writer (null), level: Level (Level.info), format: Format (Format.text)) Logger
    // Writes a warning record.
    + fn warn(message: local &[u8], fields: ?Map[Field] (null)) void
    // Returns a logger that writes where this one does and adds `fields` to every record, after the fields this logger already adds.
    + fn with(fields: Map[Field]) Logger
    // Writes a record of `level` with `message` and `fields`, when the level is enabled.
    + fn write(level: Level, message: local &[u8], fields: ?Map[Field] (null)) void
}
```

# markdown

## Functions for 'markdown'

```js
// Converts the markdown text `md` to an HTML fragment.
+ fn to_html(md: local &[u8], options: ?ToHtmlOptions (null)) String
// Writes `to_html(md)` to `out` and returns the bytes written.
+ fn to_html_into(md: local &[u8], out: Writer, options: ?ToHtmlOptions (null)) uint !io:IoError
```

## Classes for 'markdown'

```js
// Options for `to_html`.
+ class ToHtmlOptions {
    // The URL schemes a link or image may use; case does not matter.
    + allowed_schemes: Array[String]
    // The `class` attribute given to the `<code>` element of every fenced code block.
    + code_class: ?String
    // The `class` attribute given to every `<p>` element.
    + paragraph_class: ?String
}
```

# math

## Aliases for 'math'

```js
// Euler's number, the base of the natural logarithm.
+ value E (2.718281828459045)
// The ratio of a circle's circumference to its diameter.
+ value PI (3.141592653589793)
// Two times `PI`, one full turn in radians.
+ value TAU (6.283185307179586)
```

## Functions for 'math'

```js
// Returns the absolute value of `value`.
+ fn abs(value: float) float
// Returns the arc cosine of `value` in radians, in the range 0 to `PI`.
+ fn acos(value: float) float
// Returns the arc sine of `value` in radians, in the range -`PI`/2 to `PI`/2.
+ fn asin(value: float) float
// Returns the arc tangent of `value` in radians, in the range -`PI`/2 to `PI`/2.
+ fn atan(value: float) float
// Returns the angle in radians of the point (`x`, `y`), in the range -`PI` to `PI`.
+ fn atan2(y: float, x: float) float
// Returns the cube root of `value`; negative inputs give negative results.
+ fn cbrt(value: float) float
// Returns the smallest whole number not less than `value`.
+ fn ceil(value: float) float
// Returns the cosine of `value`, an angle in radians.
+ fn cos(value: float) float
// Returns `E` raised to the power `value`.
+ fn exp(value: float) float
// Returns 2 raised to the power `value`.
+ fn exp2(value: float) float
// Returns the largest whole number not greater than `value`.
+ fn floor(value: float) float
// Returns the length of the hypotenuse, `sqrt(x * x + y * y)`, without intermediate overflow.
+ fn hypot(x: float, y: float) float
// Returns the natural (base `E`) logarithm of `value`.
+ fn log(value: float) float
// Returns the base-10 logarithm of `value`.
+ fn log10(value: float) float
// Returns the base-2 logarithm of `value`.
+ fn log2(value: float) float
// Returns the floating-point remainder of `value / divisor`.
+ fn mod(value: float, divisor: float) float
// Returns `base` raised to the power `exponent`.
+ fn pow(base: float, exponent: float) float
// Returns `value` rounded to the nearest whole number, halfway cases away from zero.
+ fn round(value: float) float
// Returns the sine of `value`, an angle in radians.
+ fn sin(value: float) float
// Returns the square root of `value`; negative values give NaN.
+ fn sqrt(value: float) float
// Returns the tangent of `value`, an angle in radians.
+ fn tan(value: float) float
// Returns `value` with its fractional part removed, rounding toward zero.
+ fn trunc(value: float) float
```

# mem

## Functions for 'mem'

```js
// Allocates `size` bytes of unmanaged, uninitialized memory with `malloc`.
+ fn alloc(size: uint) ptr
// Returns whether the `length` bytes at `a` and `b` match, ignoring ASCII letter case.
+ fn ascii_bytes_equal_ignore_case(a: ptr, b: ptr, length: uint) bool
// Converts the ASCII letters `A`-`Z` in the `length` bytes at `adr` to lower case, in place.
+ fn ascii_bytes_to_lower(adr: ptr, length: uint) void
// Returns whether `a` and `b` have the same length and bytes, ignoring ASCII letter case.
+ fn ascii_equal_ignore_case(a: local &[u8], b: local &[u8]) bool
// Converts the ASCII letters `A`-`Z` in `view` to lower case, in place.
+ fn ascii_to_lower(view: local mut &[u8]) void
// Parses the `length` bytes at `adr` as a decimal unsigned integer.
+ fn bytes_to_uint(adr: ptr, length: uint, allow_plus: bool (false)) uint !SyntaxError
// Allocates `size` bytes of unmanaged memory set to zero; release it with `free`.
+ fn calloc(size: uint) ptr
// Sets every byte of `view` to zero.
+ fn clear(view: local mut &[u8]) void
// Sets `length` bytes at `adr` to zero.
+ fn clear_bytes(adr: ptr, length: uint) void
// Sets the `T` at `value` to all zero bytes.
+ fn clear_value[T](value: *T) void
// Copies the bytes of `from` to the start of `to` and returns the number copied.
+ fn copy(from: local &[u8], to: local mut &[u8]) uint
// Copies `length` bytes from `from` to `to`; the two ranges must not overlap.
+ fn copy_bytes(from: ptr, to: ptr, length: uint) void
// Copies the `T` at `from` to `to`; the two must not overlap.
+ fn copy_value[T](from: *T, to: *T) void
// Returns whether `a` and `b` have the same length and bytes.
+ fn equals(a: local &[u8], b: local &[u8]) bool
// Returns whether the `length` bytes at `a` and `b` are identical.
+ fn equals_bytes(a: ptr, b: ptr, length: uint) bool
// Sets every byte of `view` to `value`.
+ fn fill(view: local mut &[u8], value: u8) void
// Sets `length` bytes at `adr` to `value`.
+ fn fill_bytes(adr: ptr, length: uint, value: u8) void
// Returns the byte index of the first `ch` in `view`.
+ fn find_char(view: local &[u8], ch: u8) uint !LookupError
// Returns the byte index of the first `ch` in the `length` bytes at `adr`.
+ fn find_char_bytes(adr: ptr, length: uint, ch: u8) uint !LookupError
// Releases memory obtained from `alloc`, `calloc`, `new` or `resize`.
+ fn free(value: ptr) void
// Returns a number that names the object `object` points at: the same for one object, different for two that exist together. The number is not a reference: it keeps nothing alive, and it is only good for telling objects apart.
+ fn identity(object: ptr) uint
// Copies the bytes of `from` to the start of `to` and returns the number copied.
+ fn move(from: local &[u8], to: local mut &[u8]) uint
// Copies `length` bytes from `from` to `to`; the two ranges may overlap.
+ fn move_bytes(from: ptr, to: ptr, length: uint) void
// Copies the `T` at `from` to `to`; the two may overlap.
+ fn move_value[T](from: *T, to: *T) void
// Allocates unmanaged memory for one `T` and stores `initial` in it.
+ fn new[T](initial: T (T.$default_value)) *T
// Moves the memory at `adr` into a new allocation of `new_size` bytes and frees the old one.
+ fn resize(adr: ptr, size: uint, new_size: uint) ptr
// Parses `view` as a decimal unsigned integer.
+ fn to_uint(view: local &[u8], allow_plus: bool (false)) uint !SyntaxError
// Returns a read-only non-owning view of `length` `T` values starting at `adr`.
+ fn view[T](adr: ptr, length: uint) local &[T]
// Returns a mutable non-owning view of `length` `T` values starting at `adr`.
+ fn view_mut[T](adr: ptr, length: uint) local mut &[T]
```

# net

## Aliases for 'net'

```js
// The buffer size `SocketAddress.ip_in` and `to_string_in` require.
+ value ADDRESS_TEXT_SIZE (64)
// The buffer size `Ssl.peer_certificate_sha256_in` requires (64 lowercase hex bytes).
+ value CERT_SHA256_TEXT_SIZE (64)
type c_long (int)
```

## Enums for 'net'

```js
// DNS resource record types supported by `dns_lookup`.
+ enum DnsType : u16 { a (1), ns (2), cname (5), ptr (12), mx (15), txt (16), aaaa (28), srv (33) }
// A TLS protocol version, for the minimum and maximum version settings.
+ enum TlsVersion : i32 { tls_1_2 (TLS1_2_VERSION), tls_1_3 (TLS1_3_VERSION) }
```

## Functions for 'net'

```js
// Queries DNS records of `record_type` for `name`.
+ fn dns_lookup(name: local &[u8], record_type: DnsType, server: ?local &[u8] (null), timeout_ms: uint (5000)) Array[DnsRecord] !NetError
// Looks up `CNAME` targets for `name`.
+ fn lookup_cname(name: local &[u8], server: ?local &[u8] (null), timeout_ms: uint (5000)) Array[String] !NetError
// Looks up `MX` records for `name`, sorted by ascending `priority`.
+ fn lookup_mx(name: local &[u8], server: ?local &[u8] (null), timeout_ms: uint (5000)) Array[DnsRecord] !NetError
// Looks up `SRV` records for `name`, sorted by ascending `priority`.
+ fn lookup_srv(name: local &[u8], server: ?local &[u8] (null), timeout_ms: uint (5000)) Array[DnsRecord] !NetError
// Looks up `TXT` records for `name` and returns each record's text value.
+ fn lookup_txt(name: local &[u8], server: ?local &[u8] (null), timeout_ms: uint (5000)) Array[String] !NetError
// Receives once from the socket `fd` into `buf` and returns the number of bytes read.
+ fn recv(fd: i32, buf: local mut &[u8], timeout_ms: uint (5000)) uint !io:IoError
// Connects to a TCP server; the same as `TcpConnection.new`.
+ fn tcp_client(host: String, port: u16, timeout_ms: uint (5000), local_host: ?local &[u8] (null), local_port: u16 (0)) TcpConnection !NetError
// Opens a listening TCP socket; the same as `TcpServer.new`.
+ fn tcp_server(host: String, port: u16, reuse_port: bool (false), timeout_ms: uint (5000)) atomic TcpServer !NetError
// Opens a UDP socket that talks to one server; the same as `UdpClient.new`.
+ fn udp_client(host: local &[u8], port: u16, timeout_ms: uint (5000), local_host: ?local &[u8] (null), local_port: u16 (0)) UdpClient !NetError
// Binds a UDP socket to your own address; the same as `UdpServer.new`.
+ fn udp_server(host: local &[u8], port: u16, reuse_address: bool (false), timeout_ms: uint (5000)) UdpServer !NetError
// Connects to a Unix domain stream socket at `path`.
+ fn unix_client(path: String, timeout_ms: uint (5000)) TcpConnection !NetError
// Opens a listening Unix domain stream socket at `path`; the same as `UnixServer.new`.
+ fn unix_server(path: String, remove_existing: bool (false)) atomic UnixServer !NetError
// Sends once from `data` on the socket `fd` and returns the number of bytes sent.
+ fn write(fd: i32, data: local &[u8], timeout_ms: uint (5000)) uint !io:IoError
```

## Classes for 'net'

```js
// A resolved host: the list `getaddrinfo` returned, with one entry chosen.
+ class AddrInfo {
    // The whole list `getaddrinfo` returned; freed when this object is collected.
    ~ data: *libc_gen_addrinfo
    // The address family of the chosen entry (`AF_INET` or `AF_INET6`).
    ~+ family: i32

    // Returns the size in bytes of the C `sockaddr` behind `sock_addr`.
    + fn addr_len() u32
    // Returns the chosen entry as a `SocketAddress`.
    + fn address() SocketAddress !NetError
    // Returns true when the chosen entry is an IPv6 address.
    + fn is_ipv6() bool
    // Resolves `host` and `port` for a stream socket, or a datagram socket when `datagram` is set.
    + static fn new(host: local &[u8], port: u16, timeout_ms: uint (5000), datagram: bool (false), numeric_only: bool (false)) AddrInfo !NetError
    // Returns a pointer to the C `sockaddr` of the chosen entry; valid while this object lives.
    + fn sock_addr() *libc_gen_sockaddr
}
```

```js
// An IPv4 or IPv6 CIDR network prefix, such as `10.0.0.0/8` or `2001:db8::/32`.
+ struct Cidr {
    // The canonical network address with all host bits cleared.
    + network: IpAddr
    // Prefix length in bits (`0..32` for IPv4, `0..128` for IPv6).
    + prefix: u8

    // Returns whether `ip` belongs to this CIDR prefix.
    + fn contains(ip: IpAddr) bool
    // Creates a CIDR prefix from `addr` and `prefix_bits`, masking off host bits.
    + static fn new(addr: IpAddr, prefix_bits: u8) Cidr !NetError
    // Returns whether this prefix and `other` share at least one address.
    + fn overlaps(other: Cidr) bool
    // Parses a CIDR string such as `"192.168.1.0/24"` or `"2001:db8::/32"`.
    + static fn parse(text: local &[u8]) Cidr !NetError
    // Formats the CIDR as `"<network>/<prefix>"`.
    + fn to_string() String
    // Writes the formatted CIDR (`"<network>/<prefix>"`) into `buf` and returns the bytes written.
    + fn to_string_in(buf: local mut &[u8]) uint
    // Writes the formatted CIDR (`"<network>/<prefix>"`) to `out` and returns the bytes written.
    + fn to_string_into(out: Writer) uint !io:IoError
}
```

```js
// A parsed DNS resource record returned by `dns_lookup`.
+ struct DnsRecord {
    + name: String
    + port: u16
    + priority: u16
    + ttl: u32
    + type: DnsType
    + value: String
    + weight: u16
}
```

```js
// An IPv4 or IPv6 address without a port.
+ struct IpAddr {
    // True for an IPv6 address, false for IPv4.
    + ipv6: bool

    // Copies the raw address bytes (4 for IPv4, 16 for IPv6) into `buf` and returns the count.
    + fn bytes_in(buf: local mut &[u8]) uint
    // Creates an IPv4 (4 bytes) or IPv6 (16 bytes) address from raw network-order bytes.
    + static fn from_bytes(raw: local &[u8]) IpAddr !NetError
    // Extracts the IP address from a `SocketAddress` (dropping its port and scope id).
    + static fn from_socket_address(sa: SocketAddress) IpAddr
    // Creates an IPv4 address from four octets `a.b.c.d`.
    + static fn ipv4(a: u8, b: u8, c: u8, d: u8) IpAddr
    // True if the address is globally routable (not unspecified, loopback, private, link-local, multicast, CGNAT `100.64.0.0/10`, documentation, or reserved).
    + get is_global: bool
    // True if this is an IPv4 address.
    + get is_ipv4: bool
    // True if this is an IPv6 address.
    + get is_ipv6: bool
    // True for link-local addresses (`169.254.0.0/16`, `fe80::/10`, or IPv4-mapped).
    + get is_link_local: bool
    // True for loopback addresses (`127.0.0.0/8`, `::1`, or `::ffff:127.0.0.0/104`).
    + get is_loopback: bool
    // True for multicast addresses (`224.0.0.0/4` or `ff00::/8`).
    + get is_multicast: bool
    // True for private networks: RFC 1918 (`10.0.0.0/8`, `172.16.0.0/12`, `192.168.0.0/16`) and RFC 4193 IPv6 unique local addresses (`fc00::/7`). Also matches IPv4-mapped IPv6.
    + get is_private: bool
    // True for `0.0.0.0` or `::`.
    + get is_unspecified: bool
    // Parses a numeric IPv4 (`"127.0.0.1"`) or IPv6 (`"::1"`, `"[::1]"`, `"::ffff:10.0.0.1"`) address without performing any DNS lookup.
    + static fn parse(text: local &[u8]) IpAddr !NetError
    // Returns this address as an IPv4 address if it is IPv4 or IPv4-mapped IPv6 (`::ffff:a.b.c.d`), or `null` otherwise.
    + fn to_ipv4() ?IpAddr
    // Combines this IP address with `port` into a `SocketAddress`.
    + fn to_socket_address(port: u16 (0)) SocketAddress
    // Formats the address as `"127.0.0.1"` or RFC 5952 IPv6 (`"::1"`).
    + fn to_string() String
    // Writes the formatted address into `buf` and returns the bytes written.
    + fn to_string_in(buf: local mut &[u8]) uint
    // Writes the formatted address to `out` and returns the bytes written.
    + fn to_string_into(out: Writer) uint !io:IoError
}
```

```js
// Thrown by address resolution, sockets, connections and TLS.
+ union NetError {
    init
    connect
    invalid_host
    ssl
    port_in_use
    max_connections
    io(IoError) $auto

    + fn to_string() String
}
```

```js
// An IPv4 or IPv6 address with a port: the peer of a datagram, or a bound endpoint.
+ struct SocketAddress {
    // True for an IPv6 address, false for IPv4.
    + ipv6: bool
    // The port number, in host byte order.
    + port: u16
    // The IPv6 zone index (`fe80::1%2`); 0 for IPv4 and global addresses.
    + scope_id: u32

    // Returns true when both addresses have the same family, bytes, port and scope id.
    + fn equals(other: SocketAddress) bool
    // Returns the address without the port, as `"127.0.0.1"` or `"::1"`.
    + fn ip() String
    // Returns the IP address part without the port or scope id.
    + fn ip_addr() IpAddr
    // Writes `ip()` into `buf` and returns the byte count.
    + fn ip_in(buf: local mut &[u8]) uint
    // Writes the address (without port) to `out` and returns the bytes written.
    + fn ip_into(out: Writer) uint !io:IoError
    // Returns the IPv4 address `a.b.c.d` with `port`.
    + static fn ipv4(a: u8, b: u8, c: u8, d: u8, port: u16 (0)) SocketAddress
    // Parses a numeric host such as `"127.0.0.1"`, `"::1"` or `"[::1]"`; never does a DNS lookup.
    + static fn parse(host: local &[u8], port: u16 (0)) SocketAddress !NetError
    // Resolves a host name or numeric host to one address, preferring IPv4 when both exist.
    + static fn resolve(host: local &[u8], port: u16, timeout_ms: uint (5000)) SocketAddress !NetError
    // Returns the address with its port, as `"127.0.0.1:80"` or `"[::1]:80"`.
    + fn to_string() String
    // Writes `to_string()` into `buf` and returns the byte count.
    + fn to_string_in(buf: local mut &[u8]) uint
    // Writes the address with its port (`"127.0.0.1:80"` or `"[::1]:80"`) to `out` and returns the bytes written.
    + fn to_string_into(out: Writer) uint !io:IoError
}
```

```js
// One TLS session over one socket, either client or server side.
+ class Ssl {
    // The CA directory last given to `set_ca_cert_dir`; `null` when none is set.
    ~ cert_dir: ?String
    // The CA file last given to `set_ca_cert`; `null` when none is set.
    ~ cert_file: ?String
    // True from a successful handshake until `close`.
    ~ connected: bool
    // The OpenSSL `SSL_CTX` handle.
    ~ ctx: SSL_CTX
    // The OpenSSL error code recorded on the last failure; 0 when none was.
    ~ error_code: uint
    // The socket descriptor the handshake ran on.
    ~ fd: i32
    // True once `set_host` named the server; `TcpConnection.ssl_connect` then keeps that name.
    ~ host_set: bool
    // The OpenSSL `SSL` handle.
    ~ ssl: OSSL

    // Runs the server handshake on the socket `fd`.
    + fn accept(fd: i32, timeout_ms: uint (5000)) void !NetError
    // Sends the TLS close notify; does nothing on a second call or before a handshake.
    + fn close(timeout_ms: uint (5000)) void !NetError
    // Runs the client handshake on the socket `fd`.
    + fn connect(fd: i32, timeout_ms: uint (5000)) void !NetError
    // Returns the CA bundle files `new` tries, in order.
    + static fn default_ca_cert_paths() Array[String]
    // Returns the OpenSSL error code of the last failure; 0 when there was none.
    + fn get_error() uint
    // Returns the text of the last recorded error.
    + fn get_error_message() String
    // Returns a client session that verifies the server certificate.
    + static fn new() Ssl
    // Returns the SHA-256 fingerprint of the peer certificate as 64 lowercase hex characters.
    + fn peer_certificate_sha256() String !NetError
    // Writes `peer_certificate_sha256()` (64 lowercase hex bytes) into `out` and returns 64.
    + fn peer_certificate_sha256_in(out: local mut &[u8]) uint !NetError
    // Writes `peer_certificate_sha256()` to `out` and returns 64.
    + fn peer_certificate_sha256_into(out: Writer) uint !NetError
    // Returns the subject of the peer certificate in RFC 2253 form, such as `CN=alice,O=Example`.
    + fn peer_certificate_subject() String !NetError
    // Reads up to `buf.length` decrypted bytes into `buf` and returns the count.
    + fn recv(buf: local mut &[u8], timeout_ms: uint (5000)) uint !NetError
    // Returns the ALPN protocol agreed in the handshake, or `null` when none was.
    + fn selected_alpn() ?String
    // Sets the ALPN protocols to offer (such as `"h2"`, `"http/1.1"`), most preferred first.
    + fn set_alpn(protocols: Array[String]) void !NetError
    // Trusts the CA certificates in the PEM file `path` and stores it as `cert_file`.
    + fn set_ca_cert(path: ?String) void !NetError
    // Trusts the CA directory `dir` (OpenSSL `c_rehash` layout) and stores it as `cert_dir`.
    + fn set_ca_cert_dir(dir: ?String) void !NetError
    // Presents a certificate to the server during the handshake, for servers that ask clients to prove who they are (mutual TLS).
    + fn set_certificate(certificate_file: String, private_key_file: String, password: ?String (null)) void !NetError
    // Sets the TLS 1.2 and older ciphers as an OpenSSL cipher string.
    + fn set_cipher_list(ciphers: local &[u8]) void !NetError
    // Sets the TLS 1.3 cipher suites as colon-separated names.
    + fn set_cipher_suites(ciphers: local &[u8]) void !NetError
    // Sets `host` as the server name (SNI) and as the name the peer certificate must match.
    + fn set_host(host: local &[u8]) void !NetError
    // Sets the highest TLS version this session accepts; throws `ssl` when OpenSSL rejects it.
    + fn set_max_version(version: TlsVersion) void !NetError
    // Sets the lowest TLS version this session accepts; throws `ssl` when OpenSSL rejects it.
    + fn set_min_version(version: TlsVersion) void !NetError
    // Turns verification of the peer certificate on or off for this session.
    + fn set_verify(enabled: bool) void
    // Encrypts and sends all of `data`; returns the number of bytes written.
    + fn write(data: local &[u8], timeout_ms: uint (5000)) uint !NetError
}
```

```js
// Server-side TLS settings (certificate, key, versions, ciphers) shared by all connections.
+ class SslServerContext {
    // The OpenSSL `SSL_CTX` handle.
    ~ ctx: SSL_CTX

    // Registers `context` for TLS Server Name Indication (SNI) matching `hostname`.
    + fn add_sni(hostname: String, context: atomic SslServerContext) void !NetError
    // Returns a new server session using `context`, for one connection.
    + static fn connection(context: atomic SslServerContext) Ssl
    // Loads the PEM `certificate_file` and `private_key_file` and checks that they match.
    + static fn new(certificate_file: String, private_key_file: String, min_version: TlsVersion (TlsVersion.tls_1_2), cipher_list: ?String (null), cipher_suites: ?String (null)) atomic SslServerContext !NetError
    // Asks every client for a certificate that leads to a CA in the PEM file `ca_file` (mutual TLS), and tells clients which CAs those are.
    + fn set_client_ca(ca_file: String, required: bool (true)) void !NetError
}
```

```js
// A connected TCP stream, optionally with TLS, read and written from a coroutine.
+ class TcpConnection is Reader, Writer, Closer {
    // The OS socket descriptor; for a connection accepted with `TcpServer.accept_direct`, its slot in the accepting thread's io_uring table instead.
    ~ fd: i32
    // The host the connection was made to; empty for accepted connections and `wrap`.
    ~+ host: String
    // The lowest speed of one `write` in bytes per second, measured over `write_timeout_ms`; 0 means no minimum. A slower write throws `timeout`.
    + min_write_rate: uint
    // Milliseconds a single `read` may wait for data; 0 waits forever.
    + read_timeout_ms: uint
    // The TLS session, once `ssl_connect` or `ssl_accept` succeeded.
    ~ ssl: ?Ssl
    // True once a TLS handshake succeeded; reads and writes then go through TLS.
    ~ ssl_enabled: bool
    // Milliseconds each send inside `write` may wait; 0 waits forever.
    + write_timeout_ms: uint

    // Closes the connection; does nothing when already closed.
    + fn close() void !io:IoError
    // Returns the address of this end of the connection.
    + fn local_address() SocketAddress !NetError
    // Resolves `host` and connects to it and `port` over TCP; also `net.tcp_client`.
    + static fn new(host: String, port: u16, timeout_ms: uint (5000), local_host: ?local &[u8] (null), local_port: u16 (0)) TcpConnection !NetError
    // Returns the address of the peer.
    + fn peer_address() SocketAddress !NetError
    // Reads up to `buf.length` bytes into `buf` and returns the count.
    + fn read(buf: local mut &[u8]) uint !io:IoError
    // Makes pending and later reads and writes throw `cancelled` once `token` is cancelled.
    + fn set_cancel(token: CancelToken) void
    // Whether small writes are sent right away. On by default: with it off (Nagle's algorithm) a write that follows another write waits for the peer's acknowledgement, which can add about 40 ms per response.
    + fn set_no_delay(enabled: bool) void !NetError
    // Asks the system for a receive buffer of `bytes`; it may round or cap the size.
    + fn set_receive_buffer(bytes: uint) void !NetError
    // Asks the system for a send buffer of `bytes`; it may round or cap the size.
    + fn set_send_buffer(bytes: uint) void !NetError
    // Sets `read_timeout_ms` and `write_timeout_ms`; 0 waits forever.
    + fn set_timeouts(read_timeout_ms: uint, write_timeout_ms: uint) void
    // Runs the TLS server handshake over this connection with a session from `context`.
    + fn ssl_accept(context: atomic SslServerContext, timeout_ms: uint (5000)) void !NetError
    // Runs the TLS client handshake over this connection with `ssl`.
    + fn ssl_connect(ssl: Ssl, timeout_ms: uint (5000)) void !NetError
    // Wraps an already connected socket descriptor and takes ownership of it.
    + static fn wrap(fd: i32) TcpConnection !NetError
    // Sends all of `data` and returns its length.
    + fn write(data: local &[u8]) uint !io:IoError
    // Sends all of `parts` one after the other, as if they were one buffer, and returns their total length.
    + fn write_many(parts: local &[local &[u8]]) uint !io:IoError
}
```

```js
// A listening TCP socket, made by `new` or `net.tcp_server`; `accept` hands out connections.
+ class TcpServer is Closer {
    // The OS socket descriptor.
    ~ fd: i32
    // The host name or address the server was created for.
    ~ host: String
    // The port the server was created for.
    ~ port: u16

    // Waits for the next incoming connection and returns it.
    + fn accept(timeout_ms: uint (0)) TcpConnection !NetError
    // Closes the listening socket; connections already accepted stay open. Does nothing when already closed. Throws `os` when closing fails.
    + fn close() void !io:IoError
    // Returns the address the server listens on.
    + fn local_address() SocketAddress !NetError
    // Resolves `host`, binds to it and `port`, and starts listening; also `net.tcp_server`.
    + static fn new(host: String, port: u16, reuse_port: bool (false), timeout_ms: uint (5000)) atomic TcpServer !NetError
}
```

```js
// A UDP socket that talks to one server, made by `new` or `net.udp_client`.
+ class UdpClient is Reader, Writer, Closer {
    // The OS socket descriptor.
    ~ fd: i32
    // Milliseconds `read` may wait for a datagram; 0 waits forever.
    + read_timeout_ms: uint
    // Milliseconds `write` may wait; 0 waits forever.
    + write_timeout_ms: uint

    // Closes the socket; does nothing when already closed. Throws `os` when closing fails.
    + fn close() void !io:IoError
    // Returns the local address the system bound this socket to.
    + fn local_address() SocketAddress !NetError
    // Opens a socket to the server at `host` and `port`; also `net.udp_client`.
    + static fn new(host: local &[u8], port: u16, timeout_ms: uint (5000), local_host: ?local &[u8] (null), local_port: u16 (0)) UdpClient !NetError
    // Returns the server's address.
    + fn peer_address() SocketAddress !NetError
    // Receives one datagram from the server into `buf` and returns its byte count.
    + fn read(buf: local mut &[u8]) uint !io:IoError
    // Allows sending to a broadcast address such as `255.255.255.255`.
    + fn set_broadcast(enabled: bool) void !NetError
    // Makes pending and later reads and writes throw `cancelled` once `token` is cancelled.
    + fn set_cancel(token: CancelToken) void
    // Sends multicast datagrams through the interface with the IPv4 address `interface_ip` (IPv4 sockets) instead of the default route.
    + fn set_multicast_interface_v4(interface_ip: local &[u8]) void !NetError
    // Sends multicast datagrams through interface `interface_index` (IPv6 sockets); 0 is the default route.
    + fn set_multicast_interface_v6(interface_index: u32) void !NetError
    // Whether multicast datagrams this socket sends are also delivered to receivers on this machine; on by default.
    + fn set_multicast_loopback(enabled: bool) void !NetError
    // Sets the hop limit (TTL) used when the server is a multicast group; 1 (the system default) stays on the local network.
    + fn set_multicast_ttl(hops: u8) void !NetError
    // Asks the system for a receive buffer of `bytes`; it may round or cap the size.
    + fn set_receive_buffer(bytes: uint) void !NetError
    // Asks the system for a send buffer of `bytes`; it may round or cap the size.
    + fn set_send_buffer(bytes: uint) void !NetError
    // Sets the hop limit (TTL) of the datagrams sent.
    + fn set_ttl(hops: u8) void !NetError
    // Sends `data` to the server as one datagram and returns its length.
    + fn write(data: local &[u8]) uint !io:IoError
}
```

```js
// A reusable batch of buffers for receiving multiple UDP datagrams per call (`UdpServer.recv_batch`).
+ class UdpRecvBatch {
    // Maximum datagrams held per batch.
    ~ capacity: uint
    // Maximum byte size per datagram slot.
    ~ packet_size: uint

    // Number of datagrams received in the most recent `recv_batch` call.
    + get count: uint
    // Returns `(is_ipv4, ipv4_be, port_be)` for datagram `index` in raw network byte order.
    + fn ipv4_peer(index: uint) (bool, u32, u16)
    // Creates a reusable receive batch with room for `capacity` datagrams of up to `packet_size` bytes each.
    + static fn new(capacity: uint (64), packet_size: uint (2048)) UdpRecvBatch
    // Returns a zero-copy byte view of datagram `index` (empty when out of range).
    + fn packet(index: uint) &[u8]
    // Returns the sender address for datagram `index`, supporting both IPv4 and IPv6.
    + fn peer(index: uint) ?SocketAddress
}
```

```js
// A reusable batch of outgoing UDP payloads (with optional Linux UDP GSO segmentation).
+ class UdpSendBatch {
    // Maximum queued payloads before flushing.
    ~ capacity: uint

    // Resets the queued count to 0, keeping allocated buffers for reuse.
    + fn clear() void
    // Queues the buffer returned by `next_buffer` to IPv4 peer `(ipv4_be, port_be)`.
    + fn commit_ipv4(ipv4_be: u32, port_be: u16, gso_size: u16 (0)) void
    // Number of queued payloads currently in the batch.
    + get count: uint
    // Returns true when the batch has reached its capacity and should be sent before adding more.
    + fn is_full() bool
    // Creates a reusable send batch holding up to `capacity` messages, each with an initial `buffer_capacity`.
    + static fn new(capacity: uint (32), buffer_capacity: uint (5600)) UdpSendBatch
    // Clears and returns the next reusable `ByteBuffer` to fill before calling `commit_ipv4`.
    + fn next_buffer() ByteBuffer
}
```

```js
// Thread-safe handle to send UDP datagrams or batches on a bound `UdpServer` socket.
+ class UdpSender {
    // Sends all queued messages in `batch` and clears `batch`. Returns messages accepted by the OS.
    + fn send_batch(batch: UdpSendBatch) uint
    // Sends one datagram to raw IPv4 peer `(ipv4_be, port_be)` in network byte order.
    + fn send_to_ipv4(data: local &[u8], ipv4_be: u32, port_be: u16) uint !io:IoError
}
```

```js
// A UDP socket bound to your own address, made by `new` or `net.udp_server`.
+ class UdpServer is Closer {
    // The OS socket descriptor.
    ~ fd: i32
    // Milliseconds `recv_from` may wait for a datagram; 0 waits forever.
    + read_timeout_ms: uint
    // Milliseconds `send_to` may wait; 0 waits forever.
    + write_timeout_ms: uint

    // Closes the socket; does nothing when already closed. Throws `os` when closing fails.
    + fn close() void !io:IoError
    // Starts receiving datagrams sent to the IPv4 multicast `group` (`224.0.0.0/4`) on the interface with address `interface_ip`; `"0.0.0.0"` (the default) lets the system pick.
    + fn join_multicast_v4(group: local &[u8], interface_ip: local &[u8] ("0.0.0.0")) void !NetError
    // Starts receiving datagrams sent to the IPv6 multicast `group` (`ff00::/8`) on interface `interface_index`; 0 (the default) lets the system pick.
    + fn join_multicast_v6(group: local &[u8], interface_index: u32 (0)) void !NetError
    // Stops receiving the IPv4 multicast `group` joined on `interface_ip`.
    + fn leave_multicast_v4(group: local &[u8], interface_ip: local &[u8] ("0.0.0.0")) void !NetError
    // Stops receiving the IPv6 multicast `group` joined on `interface_index`.
    + fn leave_multicast_v6(group: local &[u8], interface_index: u32 (0)) void !NetError
    // Returns the address this socket is bound to.
    + fn local_address() SocketAddress !NetError
    // Binds a socket to your own `host` and `port`; also `net.udp_server`.
    + static fn new(host: local &[u8], port: u16, reuse_address: bool (false), timeout_ms: uint (5000)) UdpServer !NetError
    // Receives up to `batch.capacity` datagrams into `batch`, waiting up to `read_timeout_ms`.
    + fn recv_batch(batch: UdpRecvBatch) uint !io:IoError
    // Receives one datagram into `buf` and returns its byte count and its sender.
    + fn recv_from(buf: local mut &[u8]) (uint, SocketAddress) !io:IoError
    // Sends all queued payloads in `batch` (using `sendmmsg` and UDP GSO on Linux) and clears `batch`.
    + fn send_batch(batch: UdpSendBatch) uint !io:IoError
    // Sends `data` as one datagram to `to` and returns the number of bytes sent.
    + fn send_to(data: local &[u8], to: SocketAddress) uint !io:IoError
    // Sends one datagram to raw IPv4 peer `(ipv4_be, port_be)` in network byte order.
    + fn send_to_ipv4(data: local &[u8], ipv4_be: u32, port_be: u16) uint !io:IoError
    // Returns a thread-safe `UdpSender` handle that can send batches from other threads while this `UdpServer` stays open.
    + fn sender() UdpSender
    // Allows sending to a broadcast address such as `255.255.255.255`.
    + fn set_broadcast(enabled: bool) void !NetError
    // Makes pending and later `recv_from` and `send_to` calls throw `cancelled` once `token` is cancelled.
    + fn set_cancel(token: CancelToken) void
    // Sets the IPv4 Don't-Fragment option (`IP_PMTUDISC_DO` on Linux; no-op on IPv6 and other OSes).
    + fn set_dont_fragment(enabled: bool) void !NetError
    // Sends multicast datagrams through the interface with the IPv4 address `interface_ip` (IPv4 sockets) instead of the default route.
    + fn set_multicast_interface_v4(interface_ip: local &[u8]) void !NetError
    // Sends multicast datagrams through interface `interface_index` (IPv6 sockets); 0 is the default route.
    + fn set_multicast_interface_v6(interface_index: u32) void !NetError
    // Whether multicast datagrams this socket sends are also delivered to receivers on this machine; on by default.
    + fn set_multicast_loopback(enabled: bool) void !NetError
    // Sets the hop limit (TTL) of datagrams sent to a multicast group; 1 (the system default) stays on the local network.
    + fn set_multicast_ttl(hops: u8) void !NetError
    // Asks the system for a receive buffer of `bytes`; it may round or cap the size.
    + fn set_receive_buffer(bytes: uint) void !NetError
    // Asks the system for a send buffer of `bytes`; it may round or cap the size.
    + fn set_send_buffer(bytes: uint) void !NetError
    // Sets the hop limit (TTL) of datagrams sent to a single address.
    + fn set_ttl(hops: u8) void !NetError
}
```

```js
// A listening Unix domain stream socket (`AF_UNIX`), created by `UnixServer.new` or `net.unix_server`; `accept` returns connected `TcpConnection` streams.
+ class UnixServer is Closer {
    // The OS socket descriptor.
    ~ fd: i32
    // The filesystem (or abstract) socket path this server listens on.
    ~ path: String

    // Waits for the next incoming Unix socket connection and returns it.
    + fn accept(timeout_ms: uint (0)) TcpConnection !NetError
    // Stops accepting connections, closes the socket, and removes the socket file.
    + fn close() void !io:IoError
    // Binds a Unix domain stream socket to `path` and starts listening.
    + static fn new(path: String, remove_existing: bool (false)) atomic UnixServer !NetError
}
```

# random

## Functions for 'random'

```js
// Returns a number from 0 up to but not including `n`, each equally likely; 0 when `n` is 0.
+ fn below(n: uint) uint
// Returns a number from `min` to `max`, both included, each equally likely.
+ fn between(min: int, max: int) int
// Returns true with probability `p`: never for 0 or less, always for 1 or more.
+ fn chance(p: float) bool
// Returns a float from 0 up to but not including 1.
+ fn fraction() float
// Returns the next 64 random bits of this thread's generator.
+ fn next() u64
// Seeds this thread's generator, so the numbers that follow repeat from run to run.
+ fn seed(value: u64) void
```

## Classes for 'random'

```js
// A fast pseudo-random number generator (xoshiro256**) with its own state.
+ class Rng {
    // Returns a number from 0 up to but not including `n`, each equally likely; 0 when `n` is 0.
    + fn below(n: uint) uint
    // Returns a number from `min` to `max`, both included, each equally likely.
    + fn between(min: int, max: int) int
    // Returns true with probability `p`: never for 0 or less, always for 1 or more.
    + fn chance(p: float) bool
    // Returns a generator in the same state: both produce the same numbers from here on.
    + fn clone() Rng
    // Returns a float from 0 up to but not including 1, with 53 random bits.
    + fn fraction() float
    // Creates a generator seeded from the operating system's entropy source.
    + static fn from_entropy() Rng
    // Creates a generator whose numbers follow from `seed` alone.
    + static fn new(seed: u64) Rng
    // Returns the next 64 random bits.
    + fn next() u64
    // Restarts the sequence as if the generator was created with `seed`.
    + fn reseed(seed: u64) void
}
```

# regex

## Functions for 'regex'

```js
// Returns `text` with every regex metacharacter escaped, so the result matches `text` literally.
+ fn escape(text: local &[u8]) String
// Writes `text` with every regex metacharacter escaped to `out` and returns the bytes written.
+ fn escape_into(text: local &[u8], out: Writer) uint !io:IoError
// Returns whether `pattern` matches anywhere in `text`, compiling the pattern on every call.
+ fn is_match(text: local &[u8], pattern: String) bool !RegexError
```

## Classes for 'regex'

```js
// One match of a `Regex` in a text; group 0 is the whole match.
+ class Match {
    // The text that was searched, not only the matched part.
    + text: String

    // Returns an independent copy of the match and its pattern.
    + fn clone() Match
    // Returns the number of groups including the whole match.
    + fn count() uint
    // Byte offset in `text` just past the end of the whole match.
    + get end: uint
    // Returns `template` with group references replaced by the group texts of this match.
    + fn expand(template: local &[u8]) String
    // Writes `template` with group references expanded to `out` and returns the bytes written.
    + fn expand_into(template: local &[u8], out: Writer) uint !io:IoError
    // Returns the text of group `index`.
    + fn get(index: uint) ?String
    // Returns the text of the group called `name`.
    + fn named(name: local &[u8]) ?String
    // Returns the start and end byte offsets of group `index`.
    + fn range(index: uint) (uint, uint) !LookupError
    // Byte offset in `text` where the whole match starts.
    + get start: uint
    // Returns the text of the whole match.
    + fn to_string() String
}
```

```js
// A compiled regular expression, matched without backtracking.
+ class Regex {
    // The source pattern the regex was compiled from.
    + pattern: String

    // Returns an independent copy of the compiled pattern; its match caches start empty.
    + fn clone() Regex
    // Returns the leftmost match that starts at or after byte offset `start`, or `null`.
    + fn find(text: String, start: uint (0)) ?Match
    // Returns every non-overlapping match from left to right, at most `limit` (0 means all).
    + fn find_all(text: String, limit: uint (0)) Array[Match]
    // Returns the number of capture groups, not counting the whole match.
    + fn group_count() uint
    // Returns the group index of the group called `name`.
    + fn group_index(name: local &[u8]) uint !LookupError
    // Returns the name of each group by group index, `null` for unnamed groups.
    + fn group_names() Array[?String]
    // Returns whether the pattern matches anywhere in `text`.
    + fn is_match(text: local &[u8]) bool
    // Returns the match that begins exactly at byte offset `start`, or `null`.
    + fn match_at(text: String, start: uint (0)) ?Match
    // Compiles `pattern` with the given `flags`.
    + static fn new(pattern: String, flags: ?local &[u8] (null)) Regex !RegexError
    // Returns `text` with the matches replaced by `replacement`, at most `limit` (0 means all).
    + fn replace(text: local &[u8], replacement: local &[u8], limit: uint (0)) String
    // Writes `text` with matches replaced by `replacement` to `out` and returns the bytes written.
    + fn replace_into(text: local &[u8], replacement: local &[u8], out: Writer, limit: uint (0)) uint !io:IoError
    // Returns `text` with each match replaced by what `func` returns for it.
    + fn replace_with(text: String, func: local fn(Match)(String), limit: uint (0)) String
    // Writes `text` with each match replaced by `func(m)` to `out` and returns the bytes written.
    + fn replace_with_into(text: String, func: local fn(Match)(String), out: Writer, limit: uint (0)) uint !io:IoError
    // Splits `text` at the matches into at most `limit` pieces (0 means all).
    + fn split(text: local &[u8], limit: uint (0)) Array[String]
}
```

```js
// Thrown when a regular expression pattern cannot be compiled.
+ union RegexError {
    syntax(String, uint)
    unsupported(String, uint)
    too_large(String, uint)

    + get message: String
    + get position: uint
    + fn to_string() String
}
```

# signal

## Enums for 'signal'

```js
// A process signal that can be handled, waited for or raised.
+ enum Signal { interrupt, terminate, hangup, quit, user1, user2 }
```

## Functions for 'signal'

```js
// Cancels `token` when `sig` arrives; several tokens may watch one signal.
+ fn cancel_on(sig: Signal, token: CancelToken) void !SignalError
// Cancels `token` on `SIGINT` or `SIGTERM`, and `SIGHUP` where it exists.
+ fn cancel_on_shutdown(token: CancelToken) void !SignalError
// Makes the process ignore `sig` and drops the tokens, callbacks and waiters registered for it.
+ fn ignore(sig: Signal) void !SignalError
// Ignores `SIGPIPE` process-wide so writes to closed pipes or sockets return an error instead of terminating the process; does nothing on Windows.
+ fn ignore_pipe() void
// Returns the OS signal number of `sig`; throws `unsupported` when the platform lacks it.
+ fn number(sig: Signal) i32 !SignalError
// Runs `callback` on the dispatcher thread each time `sig` arrives.
+ fn on(sig: Signal, callback: atomic fn()()) void !SignalError
// Sends `sig` to this process through C `raise`; throws `unsupported` when the platform lacks it.
+ fn raise(sig: Signal) void !SignalError
// Restores the default action of `sig` and drops what was registered for it.
+ fn restore(sig: Signal) void !SignalError
// Restores the default `SIGPIPE` action so writes to closed pipes terminate the process immediately (standard Unix CLI pipeline behavior); does nothing on Windows.
+ fn restore_pipe() void
// Waits until `sig` arrives; returns false when `timeout_ms` (0 = forever) ran out first.
+ fn wait(sig: Signal, timeout_ms: uint (0)) bool !SignalError
```

## Classes for 'signal'

```js
// Thrown by the `signal` functions.
+ union SignalError {
    unsupported
    init

    + fn to_string() String
}
```

# sync

## Functions for 'sync'

```js
// Returns a channel that receives `true` once, `ms` milliseconds from now.
+ fn after(ms: uint) Channel[bool] !SyncError
// Schedules `cb` to run once on the calling thread's event loop after `ms` milliseconds, without holding a coroutine stack while waiting.
+ fn delay(ms: uint, cb: fn()()) Delay
// Waits until one of `channels` has a value to receive or is closed, and returns its index.
+ fn select(channels: Array[Selectable], timeout_ms: uint (0), cancel: ?CancelToken (null)) uint !SyncError
// Returns a `Ticker` whose channel receives every `interval_ms` milliseconds until `stop`.
+ fn ticker(interval_ms: uint) Ticker !SyncError
```

## Classes for 'sync'

```js
// Synchronizes a fixed number of coroutines or threads at a rendezvous point.
+ class Barrier {
    // Creates a reusable barrier for `count` participants.
    + static fn new(count: uint) Barrier !SyncError
    // The number of participants required to trip the barrier.
    + get parties: uint
    // Waits until all participants have called `wait` for the current round.
    + fn wait(timeout_ms: uint (0)) bool !SyncError
}
```

```js
// A cancellation signal shared between coroutines and threads.
+ class CancelToken {
    // Cancels this token and its children; a second call does nothing.
    + fn cancel() void
    // Cancels the token after `ms` milliseconds.
    + fn cancel_after(ms: uint) void
    // Returns a new token that is cancelled when this one is, or right away when it already is.
    + fn child() CancelToken !SyncError
    // Returns true once the token was cancelled.
    + fn is_cancelled() bool
    // Returns a token that is not cancelled; throws `init` when its lock cannot be created.
    + static fn new() CancelToken !SyncError
    // Runs `callback` on the cancelling thread when cancelled; right away when already cancelled.
    + fn on_cancel(callback: atomic fn()()) void
    // Waits until the token is cancelled; returns false when `timeout_ms` (0 = forever) ran out.
    + fn wait(timeout_ms: uint (0)) bool
}
```

```js
// A first-in first-out queue of values between coroutines, on one thread or across threads.
+ class Channel[T] {
    // Closes the channel and wakes every waiting sender and receiver; a second call does nothing.
    + fn close() void
    // Returns true once `close` was called.
    + fn is_closed() bool
    // The number of values currently queued; on a rendezvous channel, those of waiting senders.
    + get length: uint
    // Returns an empty channel holding at most `capacity` values; without one it is unbounded.
    + static fn new(capacity: ?uint (null)) Channel[T] !SyncError
    // Returns the next value, waiting for one.
    + fn recv(timeout_ms: uint (0), cancel: ?CancelToken (null)) T !SyncError
    // Backs `select`: a channel converts to a `Selectable` where one is expected.
    + fn selectable() Selectable
    // Queues `value`, waiting while the channel is full; on a rendezvous channel, waiting until a receiver took it.
    + fn send(value: T, timeout_ms: uint (0), cancel: ?CancelToken (null)) void !SyncError
    // Returns the next value without waiting; throws `empty` when none is queued.
    + fn try_recv() T !SyncError
    // Queues `value` without waiting.
    + fn try_send(value: T) void !SyncError
}
```

```js
// A map that threads read and change at the same time.
+ class ConcurrentMap[K, V] {
    // Removes every entry.
    + fn clear() void
    // Returns the value of `key`, or `null` when the map does not hold it.
    + fn get(key: K) ?V
    // Returns whether the map holds `key`.
    + fn has(key: K) bool
    // The number of entries, counted shard by shard.
    + get length: uint
    // Returns an empty map with `shards` shards, rounded up to a power of two (64 by default).
    + static fn new(shards: uint (64)) ConcurrentMap[K, V] !SyncError
    // Removes `key`; returns whether the map held it.
    + fn remove(key: K) bool
    // Stores `value` under `key`, replacing what was there.
    + fn set(key: K, value: V) void
    // Returns a copy of the entries, taken shard by shard: changes made while it runs may or may not be in it.
    + fn snapshot() HashMap[K, V]
    // Stores what `change` makes of the current value (`null` when there is none), and returns it. `change` runs while the key's shard is locked: it must not use this map.
    + fn update(key: K, change: local fn(?V)(V)) V
}
```

```js
// A condition variable that parks coroutines or threads until signaled.
+ class Cond {
    // Wakes all waiters currently blocked in `wait`.
    + fn broadcast() void
    // Creates a new condition variable.
    + static fn new() Cond !SyncError
    // Wakes one waiter blocked in `wait`, if any.
    + fn signal() void
    // Releases `mutex`, waits for `signal` or `broadcast`, and re-acquires `mutex` before returning.
    + fn wait(mutex: atomic Mutex, timeout_ms: uint (0)) void !SyncError
}
```

```js
// A handle to a one-shot callback timer created by `delay`.
+ struct Delay {
    // Cancels the pending callback if it has not fired yet. Must be called on the same thread.
    + fn cancel() void
}
```

```js
// Lazily initializes a shared value at most once across threads and coroutines.
+ class Lazy[T] {
    // Returns the initialized value, computing it once on the first call.
    + fn get() T
    // Whether the value has been initialized.
    + get is_initialized: bool
    // Creates a lazy cell that will compute its value on first `get()` by calling `init`.
    + static fn new(init: atomic fn()(T)) Lazy[T] !SyncError
}
```

```js
// Runs an initialization function at most once across threads and coroutines.
+ class Once {
    // Runs `func` if this `Once` has not completed yet; waits if another caller is running it.
    + fn call(func: local fn()()) void
    // Whether initialization has completed.
    + get is_done: bool
    // Creates a new `Once` that has not run yet.
    + static fn new() Once !SyncError
}
```

```js
// A value shared across threads and coroutines with concurrent readers and exclusive writers.
+ class RwLock[T] {
    // Reads the stored value under a shared read lock.
    + fn get() T
    // Creates a read-write lock holding `value`.
    + static fn new(value: T) RwLock[T] !SyncError
    // Calls `reader` with the stored value under a shared read lock and returns its result.
    + fn read[R](reader: local fn(T)(R)) R
    // Replaces the stored value under an exclusive write lock.
    + fn set(value: T) void
    // Replaces the stored value with what `change` returns under an exclusive write lock.
    + fn update(change: local fn(T)(T)) T
    // Calls `writer` with the stored value under an exclusive write lock and returns its result.
    + fn write[R](writer: local fn(T)(R)) R
}
```

```js
// A reader-writer mutual exclusion lock whose waiters yield to other coroutines instead of blocking the thread.
+ class RwMutex {
    // Returns an unlocked reader-writer mutex.
    + static fn new() RwMutex !SyncError
    // Locks the mutex for shared reading, waiting while a writer holds or waits for it.
    + fn read_lock() void
    // Releases a shared read lock.
    + fn read_unlock() void
    // Locks the mutex for exclusive writing.
    + fn write_lock() void
    // Releases the exclusive write lock, waking readers queued while it was held.
    + fn write_unlock() void
}
```

```js
// Something `select` waits on. A `Channel` converts to one where it is expected, so a list of channels of any element types can be passed: `sync.select(.{ jobs, quit })`.
+ class Selectable {
}
```

```js
// Limits how many tasks do something at once: `acquire` takes a permit, waiting while none is free, and `release` gives it back.
+ class Semaphore {
    // Takes a permit, waiting while none is free.
    + fn acquire(timeout_ms: uint (0), cancel: ?CancelToken (null)) void !SyncError
    // The number of free permits.
    + get available: uint
    // Returns a semaphore with `permits` free permits; throws `init` when its lock cannot be created.
    + static fn new(permits: uint) Semaphore !SyncError
    // Gives a permit back and wakes one waiting `acquire`.
    + fn release() void
    // Takes a permit when one is free, without waiting; returns whether it did.
    + fn try_acquire() bool
}
```

```js
// Errors of channels, wakers and cancellation tokens.
+ union SyncError {
    closed
    timeout
    cancelled
    empty
    full
    init

    + fn to_string() String
}
```

```js
// A clock that sends the tick number (1, 2, ...) to `channel` every interval, from `ticker`.
+ class Ticker {
    // Receives the tick numbers; closed by `stop`.
    ~ channel: Channel[uint]

    // Stops the ticker and closes its channel; a second call does nothing.
    + fn stop() void
}
```

```js
// Counts running tasks so another task can wait until all of them are done.
+ class WaitGroup {
    // Counts `n` more running tasks.
    + fn add(n: uint (1)) void
    // The number of tasks that were added and are not done yet.
    + get count: uint
    // Marks one task done, and wakes the waiters when it was the last. A `done` without a task left to count is ignored.
    + fn done() void
    // Returns a group with a count of 0; throws `init` when its lock cannot be created.
    + static fn new() WaitGroup !SyncError
    // Waits until the count is 0; returns at once when it already is.
    + fn wait(timeout_ms: uint (0)) void !SyncError
}
```

```js
// A wakeup for the coroutine or thread that waits on it; `wake` may be called from any thread.
+ class Waker {
    // Returns a new waker.
    + static fn new() Waker !SyncError
    // Waits for a wake; returns false when `timeout_ms` (0 = forever) ran out first.
    + fn wait(timeout_ms: uint (0)) bool
    // Wakes the waiter; safe from any thread, and kept for the next `wait` when nobody waits.
    + fn wake() void
}
```

```js
// A bounded lock-free Chase-Lev work-stealing deque for multi-threaded task scheduling.
+ class WorkDeque[T] {
    // Maximum number of items the deque can hold at once.
    + get capacity: uint
    // Returns whether the deque currently appears empty.
    + fn is_empty() bool
    // Approximate number of items currently queued.
    + get length: uint
    // Creates an empty work-stealing deque with room for at least `capacity` items (rounded up to a power of two, minimum 16).
    + static fn new(capacity: uint (1024)) WorkDeque[T]
    // Pops the most recently pushed item from the bottom (LIFO). Must only be called by the owning thread.
    + fn pop() T !SyncError
    // Pushes `item` onto the bottom of the deque. Must only be called by the owning thread.
    + fn push(item: T) void !SyncError
    // Steals the oldest item from the top (FIFO). Safe to call concurrently from any thread.
    + fn steal() T !SyncError
}
```

# template

## Aliases for 'template'

```js
type Escape (fn(local &[u8], Writer)(uint !IoError))
type Filter (fn(Value, Array[Value])(Value))
type Loader (fn(String)(?String))
```

## Functions for 'template'

```js
// HTML escaping as an `Escape`: the default of `Engine.escape` and `RenderOptions.escape`.
+ fn html_escape(input: local &[u8], out: Writer) uint !io:IoError
```

## Classes for 'template'

```js
// A set of templates and their filters.
+ class Engine {
    // Enables context-aware HTML auto-escaping (HTML text, quoted and unquoted attributes, URL attributes, `<script>` JS, and `<style>` / `style=` CSS) when `escape` is the default `html_escape`. Defaults to `true`.
    + auto_escape: bool
    // Writes every `{{ }}` output escaped; HTML escaping by default. Set it to `null` for plain text, or to your own `Escape` for another format: templates are not tied to HTML. A `RenderOptions.escape` overrides it for one render.
    + escape: ?fn(local &[u8], Writer)(uint !IoError)
    // Optional fallback loader called when a template name is not registered via `set` or `set_many`. Loaded templates are compiled and cached until `remove` or `clear_cache` is called.
    + loader: ?fn(String)(?String)

    // Clears all cached compiled templates so they recompile (or reload via `loader`) on next render.
    + fn clear_cache() void
    // Whether a template named `name` is registered.
    + fn has(name: local &[u8]) bool
    // Creates an empty engine.
    + static fn new() Engine
    // Removes the registered template `name` and any cached compiled form of it.
    + fn remove(name: local &[u8]) void
    // Renders the registered template `name` with `data` and returns the output.
    + fn render(name: local &[u8], data: $T, options: ?RenderOptions (null)) String !ParseError
    // Renders the template text `content` with `data` and returns the output.
    + fn render_content(content: String, data: $T, options: ?RenderOptions (null)) String !ParseError
    // Writes `render_content(content, data, options)` to `out` and returns the bytes written.
    + fn render_content_into(content: String, data: $T, out: Writer, options: ?RenderOptions (null)) uint !ParseError
    // Writes `render(name, data, options)` to `out` and returns the bytes written.
    + fn render_into(name: local &[u8], data: $T, out: Writer, options: ?RenderOptions (null)) uint !ParseError
    // Registers `content` as the template named `name`, replacing any earlier one.
    + fn set(name: String, content: String) void
    // Registers `filter` for `{{ value | name }}` and `{{ value | name(args) }}`.
    + fn set_filter(name: String, filter: fn(Value, Array[Value])(Value)) void
    // Registers every entry of `content` as a template, keyed by name.
    + fn set_many(content: Map[String]) void
}
```

```js
// Thrown by `render` and `render_content` when a template cannot be rendered.
+ union ParseError {
    template_not_found(String, String)
    parse(String, String, uint, uint)
    missing(String, String, uint)
    write(String, String)

    // 1-based column number where the error occurred, or `0` when not available.
    + get column: uint
    + get index: uint
    + get line: uint
    + get message: String
    + get template_name: String
    + fn to_string() String
}
```

```js
// Options for one `render` or `render_content` call.
+ class RenderOptions {
    // Overrides `Engine.auto_escape` for this render when set (`null` inherits the engine's setting). Only applies when `escape` is the default `html_escape`.
    + auto_escape: ?bool
    // The `Escape` applied to every `{{ }}` output of this render; HTML escaping by default, `null` for none. Options replace the engine's `escape` for the render, so an engine with an escape of its own passes it along: `RenderOptions { escape: engine.escape, max_depth: 2 }`.
    + escape: ?fn(local &[u8], Writer)(uint !IoError)
    // Maximum nesting of `@include`/`@extend` templates.
    + max_depth: uint
}
```

# thread

## Functions for 'thread'

```js
// Calls `handler` once for every index in `0 .. count`, spread over `threads` OS threads, and returns when all calls finished.
+ fn parallel_for(count: uint, handler: atomic fn(uint)(), threads: uint (0)) void
// Runs `handler` on the background task thread pool, parks the current coroutine until it finishes, and returns its result.
+ fn run[T](handler: atomic fn()(T)) T !InitError
// Sets the maximum number of background threads used by `task` and `run`.
+ fn set_task_limit(limit: uint) void
// Starts an OS thread that runs `handler`; the same as `Thread[void].start`.
+ fn start(handler: atomic fn()()) Thread[void] !InitError
// Blocks the whole OS thread, with every coroutine on it, for `ms` milliseconds.
+ fn suspend_ms(ms: uint) void
// Blocks the whole OS thread, with every coroutine on it, for `ns` nanoseconds.
+ fn suspend_ns(ns: uint) void
// Runs `handler` on a pool of reused background task threads; await the returned `Task` for it.
+ fn task(handler: atomic fn()()) Task !InitError
// Returns the maximum number of background threads the task runner pool may keep alive.
+ fn task_limit() uint
// Yields the current OS thread's time slice to the OS scheduler.
+ fn yield() void
```

## Classes for 'thread'

```js
// A handler queued with `task`.
+ class Task {
    // Waits until the task's handler has returned; returns at once when it already has.
    + fn await() void
}
```

```js
// An OS thread running one handler that returns a `T`.
+ class Thread[T] {
    // Waits until the handler has returned and returns its result.
    + fn await() T
    // Starts an OS thread that runs `handler` inside a coroutine, and returns its handle.
    + static fn start(handler: atomic fn()(T)) Thread[T] !InitError
}
```

```js
// Runs handlers on threads of their own and collects their results in completion order.
+ class ThreadGroup[T] {
    // Blocks until the next handler finishes and returns its start index and result.
    + fn await_next() (uint, T) !LookupError
    // Returns true while some started handler was not yet returned by `await_next`.
    + fn has_pending() bool
    // Returns an empty group. Tagged `$default`, so it also supplies the group's default value.
    + static fn new() ThreadGroup[T]
    // Starts a new thread that runs `handler` and returns the index of this start (0, 1, ...).
    + fn start(handler: atomic fn()(T)) uint !InitError
}
```

```js
// A condition variable that blocks OS threads until another thread calls `signal`.
+ class ThreadSuspendGate {
    // Returns this same gate, so clones of an object that holds it share it.
    + fn clone() ThreadSuspendGate
    // Returns a new gate; panics when the OS mutex or condition cannot be created.
    + static fn new() ThreadSuspendGate
    // Wakes one thread blocked in `wait` so it re-checks its condition.
    + fn signal() void
    // Blocks the calling thread while `should_wait` returns true, re-checking after each `signal`.
    + fn wait(should_wait: local fn()(bool), timeout_ms: uint (0)) bool
}
```

# time

## Aliases for 'time'

```js
// The buffer size `Duration.to_string_in` requires.
+ value DURATION_TEXT_SIZE (32)
// The buffer size `DateTime.to_iso8601_in` requires for a UTC value: `YYYY-MM-DDTHH:MM:SS.uuuuuuZ`.
+ value ISO8601_TEXT_SIZE (27)
// The buffer size `DateTime.to_iso8601_in` requires for a value in a time zone: `YYYY-MM-DDTHH:MM:SS.uuuuuu+hh:mm:ss`.
+ value ISO8601_ZONED_TEXT_SIZE (35)
```

## Functions for 'time'

```js
// Returns a zone that is always `offset_seconds` east of UTC, without daylight saving time.
+ fn fixed_zone(offset_seconds: int) Zone
// Returns the time zone this program runs in.
+ fn local_zone() Zone
// Returns a monotonic clock reading in milliseconds, for measuring durations.
+ fn mono_ms() uint
// Returns a monotonic clock reading in nanoseconds, for measuring durations.
+ fn mono_ns() uint
// Returns a monotonic clock reading in microseconds, for measuring durations.
+ fn mono_us() uint
// Pauses the caller for at least `duration`; nothing happens for a negative one. See `sleep_ns`.
+ fn sleep(duration: Duration) void
// Pauses the caller for at least `ms` milliseconds; see `sleep_ns`.
+ fn sleep_ms(ms: uint) void
// Pauses the caller for at least `ns` nanoseconds.
+ fn sleep_ns(ns: uint) void
// Returns the wall-clock time in milliseconds since the Unix epoch (UTC).
+ fn unix_ms() uint
// Returns the wall-clock time in nanoseconds since the Unix epoch (UTC).
+ fn unix_ns() uint
// Returns the wall-clock time in microseconds since the Unix epoch (UTC).
+ fn unix_us() uint
// Returns the UTC zone: offset 0, no daylight saving time.
+ fn utc() Zone
// Returns the time zone called `name` in the IANA time zone database, such as `Europe/Amsterdam` or `America/New_York`.
+ fn zone(name: local &[u8]) Zone !ZoneError
// Returns a zone following the POSIX TZ rule `rule`, such as `CET-1CEST,M3.5.0,M10.5.0/3`, and named after it.
+ fn zone_from_posix(rule: String) Zone !ZoneError
// Returns a zone read from `data`, the contents of a TZif zone file, and named `name`.
+ fn zone_from_tzif(data: local &[u8], name: String) Zone !ZoneError
```

## Classes for 'time'

```js
+ class DateTime {
    // Returns a copy moved forward by `duration` (back for a negative one), in the same zone.
    + fn add(duration: Duration) DateTime !LookupError
    // Returns a copy moved by `amount` calendar days, which may be negative.
    + fn add_days(amount: int) DateTime !LookupError
    // Returns a copy moved by `amount` hours, which may be negative.
    + fn add_hours(amount: int) DateTime !LookupError
    // Returns a copy moved by `amount` microseconds, which may be negative.
    + fn add_microseconds(amount: int) DateTime !LookupError
    // Returns a copy moved by `amount` minutes, which may be negative.
    + fn add_minutes(amount: int) DateTime !LookupError
    // Returns a copy moved by `amount` calendar months, which may be negative.
    + fn add_months(amount: int) DateTime !LookupError
    // Returns a copy moved by `amount` seconds, which may be negative.
    + fn add_seconds(amount: int) DateTime !LookupError
    // Returns a copy moved by `amount` years, which may be negative.
    + fn add_years(amount: int) DateTime !LookupError
    // Returns an independent copy of this value.
    + fn copy() DateTime
    // Returns the day of the month, starting at 1.
    + fn day() uint
    // Returns the ISO weekday: Monday is 1 and Sunday is 7.
    + fn day_of_week() uint
    // Returns the day of the year, 1 to 366.
    + fn day_of_year() uint
    // Returns whether both values name the same instant; backs the `==` operator (`$eq`).
    + fn equals(other: DateTime) bool
    // Returns the value as text laid out by `pattern`.
    + fn format(pattern: local &[u8]) String
    // Writes `format(pattern)` into `buf` and returns the byte count.
    + fn format_in(pattern: local &[u8], buf: local mut &[u8]) uint
    // Writes `format(pattern)` to `out` and returns the bytes written.
    + fn format_into(pattern: local &[u8], out: Writer) uint !io:IoError
    // Returns the most bytes `format(pattern)` can write for any date.
    + static fn format_size(pattern: local &[u8]) uint
    // Parses `value` laid out by `pattern`, using the tokens of `format`.
    + static fn from_format(value: local &[u8], pattern: local &[u8]) DateTime !SyntaxError
    // Parses `value` laid out by `pattern` as wall-clock time in `zone`; see `from_format` and, for times around a daylight saving change, `new_in_zone`. An offset in the value wins over `zone`.
    + static fn from_format_in_zone(value: local &[u8], pattern: local &[u8], zone: Zone) DateTime !SyntaxError
    // Parses ISO 8601 text as written by `to_iso8601`, such as `2024-03-05T14:07:09Z`, `2024-03-05 15:07:09.25+01:00` or `2024-03-05`.
    + static fn from_iso8601(value: local &[u8]) DateTime !SyntaxError
    // Reads a DateTime from a JSON string in ISO 8601 form (see `from_iso8601`).
    + static fn from_json_value_auto[X](value: X) DateTime !LookupError
    // Creates a date and time from whole seconds since the Unix epoch.
    + static fn from_unix_seconds(timestamp: int) DateTime !LookupError
    // Creates a date and time from microseconds since the Unix epoch.
    + static fn from_unix_us(timestamp: int) DateTime !LookupError
    // Returns whether this value is later than `other`; backs the `>` operator (`$gt`).
    + fn greater_than(other: DateTime) bool
    // Returns a hash of the instant; it lets `DateTime` be a `HashMap` key.
    + fn hash() uint
    // Returns the hour, 0 to 23.
    + fn hour() uint
    // Returns the same instant shown in UTC.
    + fn in_utc() DateTime !LookupError
    // Returns the same instant shown in `zone`.
    + fn in_zone(zone: Zone) DateTime !LookupError
    // Returns whether daylight saving time is in effect in the zone at this instant.
    + fn is_dst() bool
    // Returns whether the year is a leap year in the Gregorian calendar.
    + fn is_leap_year() bool
    // Returns whether this value is earlier than `other`; backs the `<` operator (`$lt`).
    + fn less_than(other: DateTime) bool
    // Returns the microseconds within the second, 0 to 999999.
    + fn microsecond() uint
    // Returns the minute, 0 to 59.
    + fn minute() uint
    // Moves this value by `amount` calendar days in place; see `add_days`.
    + fn modify_add_days(amount: int) void !LookupError
    // Moves this value by `amount` hours in place.
    + fn modify_add_hours(amount: int) void !LookupError
    // Moves this value by `amount` microseconds in place.
    + fn modify_add_microseconds(amount: int) void !LookupError
    // Moves this value by `amount` minutes in place.
    + fn modify_add_minutes(amount: int) void !LookupError
    // Moves this value by `amount` calendar months in place; see `add_months`.
    + fn modify_add_months(amount: int) void !LookupError
    // Moves this value by `amount` seconds in place.
    + fn modify_add_seconds(amount: int) void !LookupError
    // Moves this value by `amount` years in place; see `add_years`.
    + fn modify_add_years(amount: int) void !LookupError
    // Sets the day of the month to `day` in place.
    + fn modify_day(day: uint) void !LookupError
    // Sets the hour to `hour` in place; throws `LookupError` above 23.
    + fn modify_hour(hour: uint) void !LookupError
    // Sets the microseconds to `microsecond` in place; throws `LookupError` above 999999.
    + fn modify_microsecond(microsecond: uint) void !LookupError
    // Sets the minute to `minute` in place; throws `LookupError` above 59.
    + fn modify_minute(minute: uint) void !LookupError
    // Sets the month to `month` in place, clamping the day to the last day of that month.
    + fn modify_month(month: uint) void !LookupError
    // Sets the second to `second` in place; throws `LookupError` above 59.
    + fn modify_second(second: uint) void !LookupError
    // Sets the year to `year` in place, clamping February 29 to February 28 when needed.
    + fn modify_year(year: int) void !LookupError
    // Returns the month, 1 to 12.
    + fn month() uint
    // Creates a date and time from its components.
    + static fn new(year: ?int (null), month: ?uint (null), day: ?uint (null), hour: ?uint (null), minute: ?uint (null), second: ?uint (null), microsecond: ?uint (null)) DateTime !LookupError
    // Creates a date and time from its components as wall-clock time in `zone`.
    + static fn new_in_zone(zone: Zone, year: ?int (null), month: ?uint (null), day: ?uint (null), hour: ?uint (null), minute: ?uint (null), second: ?uint (null), microsecond: ?uint (null)) DateTime !LookupError
    // Returns the current UTC date and time.
    + static fn now() DateTime
    // Returns the current date and time in `zone`, such as `time.local_zone()`.
    + static fn now_in_zone(zone: Zone) DateTime
    // Returns the second, 0 to 59.
    + fn second() uint
    // Returns the time from `earlier` to this value, negative when `earlier` is later.
    + fn since(earlier: DateTime) Duration
    // Returns a copy moved back by `duration`; see `add`.
    + fn subtract(duration: Duration) DateTime !LookupError
    // Returns the value as ISO 8601 text, such as `2024-03-05T14:07:09Z` in UTC or `2024-03-05T15:07:09+01:00` in a time zone.
    + fn to_iso8601() String
    // Writes `to_iso8601()` into `buf` and returns the byte count.
    + fn to_iso8601_in(buf: local mut &[u8]) uint
    // Writes `to_iso8601()` to `out` and returns the bytes written.
    + fn to_iso8601_into(out: Writer) uint !io:IoError
    // Returns `to_iso8601()`: valk.json writes a DateTime as this text and reads it back with `from_json_value_auto`.
    + fn to_json_string() String
    // Returns `to_iso8601()`; `$auto` lets a `DateTime` convert to `String` implicitly.
    + fn to_string() String
    // Writes `to_string()` into `out` and returns the byte count; see `to_iso8601_in`.
    + fn to_string_in(out: local mut &[u8]) uint
    // Writes `to_string()` to `out` and returns the bytes written; see `to_iso8601_into`.
    + fn to_string_into(out: Writer) uint !io:IoError
    // Returns the whole seconds since the Unix epoch, rounded down (towards the past).
    + fn unix_seconds() int
    // Returns the microseconds since the Unix epoch.
    + fn unix_us() int
    // Returns the offset from UTC of the zone at this instant, in seconds east of Greenwich.
    + fn utc_offset() int
    // Returns a copy with the day of the month set to `day`.
    + fn with_day(day: uint) DateTime !LookupError
    // Returns a copy with the hour set to `hour`; throws `LookupError` above 23.
    + fn with_hour(hour: uint) DateTime !LookupError
    // Returns a copy with the microseconds set to `microsecond`; throws `LookupError` above 999999.
    + fn with_microsecond(microsecond: uint) DateTime !LookupError
    // Returns a copy with the minute set to `minute`; throws `LookupError` above 59.
    + fn with_minute(minute: uint) DateTime !LookupError
    // Returns a copy with the month set to `month`.
    + fn with_month(month: uint) DateTime !LookupError
    // Returns a copy with the second set to `second`; throws `LookupError` above 59.
    + fn with_second(second: uint) DateTime !LookupError
    // Returns a copy with the year set to `year`.
    + fn with_year(year: int) DateTime !LookupError
    // Returns the year, 1 to 9999.
    + fn year() int
    // Returns the zone this value is shown in; `time.utc()` unless it was made for a zone.
    + fn zone() Zone
    // Returns the zone's abbreviation at this instant, such as `CET`, or `UTC`.
    + fn zone_abbreviation() String
}
```

```js
// A length of time with microsecond precision, positive or negative.
+ struct Duration {
    + microseconds: int

    // Returns the duration without its sign. Panics on `int.$min`, as `int.abs` does.
    + fn abs() Duration
    // The whole days.
    + fn days() int
    // Returns the duration divided by `divisor`, rounded toward zero; backs `d / 2`.
    + fn divided_by(divisor: int) Duration
    // Backs `==`.
    + fn equals(other: Duration) bool
    // Backs `>`.
    + fn greater_than(other: Duration) bool
    // Hashes the length, so durations can be map keys.
    + fn hash() uint
    // The whole hours.
    + fn hours() int
    // Returns true when the duration is below zero.
    + fn is_negative() bool
    // Backs `<`.
    + fn less_than(other: Duration) bool
    // Returns this duration minus `other`; backs `a - b`.
    + fn minus(other: Duration) Duration
    // The whole minutes.
    + fn minutes() int
    // The whole milliseconds.
    + fn ms() int
    // A duration of `days` days of 24 hours.
    + static fn of_days(days: int) Duration
    // A duration of `hours` hours.
    + static fn of_hours(hours: int) Duration
    // A duration of `minutes` minutes.
    + static fn of_minutes(minutes: int) Duration
    // A duration of `ms` milliseconds.
    + static fn of_ms(ms: int) Duration
    // A duration of `seconds` seconds.
    + static fn of_seconds(seconds: int) Duration
    // A duration of `us` microseconds.
    + static fn of_us(us: int) Duration
    // Returns the sum of both durations; backs `a + b`.
    + fn plus(other: Duration) Duration
    // The whole seconds.
    + fn seconds() int
    // The seconds with their fraction.
    + fn seconds_float() float
    // Returns the duration `factor` times as long; backs `d * 3`.
    + fn times(factor: int) Duration
    // Returns the duration as text such as `2d3h`, `1h30m`, `4.5s`, `250ms`, `15us` or `0s`.
    + fn to_string() String
    // Writes the duration text into `buf` and returns the bytes written.
    + fn to_string_in(buf: local mut &[u8]) uint
    // Writes the duration text to `out` and returns the bytes written.
    + fn to_string_into(out: Writer) uint !io:IoError
}
```

```js
// A time zone: the UTC offsets, daylight saving time and abbreviations of a region through its history.
+ class Zone {
    // The name, such as `Europe/Amsterdam`, `UTC` or `+02:00`.
    ~ name: String

    // Returns the abbreviation in use at the instant `unix_seconds`, such as `CET` or `CEST`.
    + fn abbreviation_at(unix_seconds: int) String
    // Returns an independent copy of the zone and its rules.
    + fn clone() Zone
    // Returns whether daylight saving time is in effect at the instant `unix_seconds`.
    + fn is_dst_at(unix_seconds: int) bool
    // Returns the offset from UTC in seconds at the instant `unix_seconds`, positive east of Greenwich: 3600 for CET, -18000 for EST.
    + fn offset_at(unix_seconds: int) int
}
```

```js
// A time zone could not be loaded: `missing` when no zone has that name, `invalid` when its data or rule text is malformed.
+ union ZoneError {
    missing
    invalid

    + fn to_string() String
}
```

# url

## Enums for 'url'

```js
// Selects which characters `url.encode` may leave unescaped, per URL component.
+ enum Component { unreserved, path, query, fragment }
```

## Functions for 'url'

```js
// Builds a query string such as `a=1&b=x%20y` (without a leading `?`) from `params`.
+ fn build_query(params: Map[String]) String
// Builds a query string like `build_query`, with one `key=value` part per value of a key.
+ fn build_query_grouped(params: Map[Array[String]]) String
// Writes the grouped query string for `params` to `out` and returns the bytes written.
+ fn build_query_grouped_into(params: Map[Array[String]], out: Writer) uint !io:IoError
// Writes the encoded query string for `params` to `out` and returns the bytes written.
+ fn build_query_into(params: Map[String], out: Writer) uint !io:IoError
// Decodes `%XX` escapes and turns every `+` into a space.
+ fn decode(str: local &[u8]) String
// Writes `str` decoded as `decode` does to `out` and returns the bytes written.
+ fn decode_into(str: local &[u8], out: Writer) uint !io:IoError
// Decodes `%XX` escapes in a URL path; unlike `decode`, a `+` stays a `+`.
+ fn decode_path(str: local &[u8]) String
// Writes `str` decoded as `decode_path` does to `out` and returns the bytes written.
+ fn decode_path_into(str: local &[u8], out: Writer) uint !io:IoError
// Percent-encodes `str` for use in the given URL `component`.
+ fn encode(str: local &[u8], component: Component (Component.unreserved)) String
// Writes `str` percent-encoded as `encode` does to `out` and returns the bytes written.
+ fn encode_into(str: local &[u8], out: Writer, component: Component (Component.unreserved)) uint !io:IoError
// Splits `str` into a `Url`; it never fails.
+ fn parse(str: String) Url
// Parses a query string such as `a=1&b=x%20y` (without the leading `?`) into its parameters.
+ fn parse_query(query: local &[u8]) Map[String]
// Parses a query string like `parse_query`, keeping every value of a repeated key in order.
+ fn parse_query_grouped(query: local &[u8]) Map[Array[String]]
// Removes the `.` and `..` segments from a URL path, as RFC 3986 section 5.2.4 describes.
+ fn remove_dot_segments(path: String) String
// Writes `remove_dot_segments(path)` to `out` and returns the bytes written.
+ fn remove_dot_segments_into(path: local &[u8], out: Writer) uint !io:IoError
```

## Classes for 'url'

```js
// The components of a URL, as split by `url.parse`.
+ class Url {
    // The fragment without the leading `#`; empty when absent.
    + fragment: String
    // The host without userinfo and port; an IPv6 literal keeps its brackets.
    + host: String
    // The userinfo after the first `:`, as written; empty when there is none.
    + password: String
    // The path, from the end of the authority up to `?`; empty when absent.
    + path: String
    // The port, or `null` when absent or empty; the value is not range-checked.
    + port: ?uint
    // The query string without the leading `?`; empty when absent.
    + query: String
    // The scheme (`http`, `https`, `file`, ...), stored lowercased; empty when absent.
    + scheme: String
    // The userinfo before the first `:`, as written (still percent-encoded).
    + user: String

    // Returns `host` or `host:port`, the form used in a `Host` header.
    + fn host_with_port() String
    // Writes `host_with_port()` to `out` and returns the bytes written.
    + fn host_with_port_into(out: Writer) uint !io:IoError
    // Resolves `reference`, a link found in the page at this URL, into an absolute `Url`.
    + fn resolve(reference: String) Url
    // Returns the URL as text: `scheme://user:password@host:port/path?query#fragment`.
    + fn to_string() String
    // Writes the URL as text to `out` and returns the bytes written.
    + fn to_string_into(out: Writer) uint !io:IoError
}
```

# validate

## Functions for 'validate'

```js
// Returns whether `email` looks like a valid email address, by a simple ASCII syntax check.
+ fn email(email: local &[u8]) bool
```

## Classes for 'validate'

```js
// A validation rule for a JSON value, built by chaining calls on a typed constructor.
+ class Field {
    // Returns a rule that requires an array, checking each item against `of` when it is set.
    + static fn array(of: ?Field (null)) Field
    // Returns a rule that requires a bool.
    + static fn bool() Field
    // Adds a check: `func` must return `true` for the value, otherwise the field gets the error code `error`.
    + fn custom(func: fn(Value)(bool), error: String) Field
    // Sets the value `try_cast` fills in when the field is absent from its parent object.
    + fn default(value: $T) Field
    // Adds a check that the value is a string accepted by `validate.email`.
    + fn email() Field
    // Sets a string the value must equal; `null` removes the check.
    + fn equals_string(value: ?String) Field
    // Returns a rule that requires a number; an integer such as `1` is accepted as a float.
    + static fn float() Field
    // Sets a float maximum for a float rule, checked in addition to `max`.
    + fn fmax(value: float) Field
    // Sets a float minimum for a float rule, checked in addition to `min`.
    + fn fmin(value: float) Field
    // Returns the limits of the rule as a JSON object, for use by client-side form checks.
    + fn get_form_rules() Value
    // Returns a rule that requires an integer.
    + static fn int() Field
    // Adds a check that the string value passes `String.is_syntax(mask, mask_is_exclude)`.
    + fn is_syntax(mask: String, mask_is_exclude: bool (false)) Field
    // Sets whether a string may not contain ASCII uppercase letters.
    + fn lower(value: bool (true)) Field
    // Sets the maximum: the byte length of a string, the item or member count of an array or object, or the value of an int or float.
    + fn max(value: int) Field
    // Sets the minimum: the byte length of a string, the item or member count of an array or object, or the value of an int or float.
    + fn min(value: int) Field
    // Sets whether `null` is accepted; a `null` value then passes every other check.
    + fn nullable(value: bool (true)) Field
    // Returns a rule that requires an object, checking each field in `fields` when it is set.
    + static fn object(fields: ?Map[Field] (null)) Field
    // Sets whether the field may be absent from its parent object.
    + fn optional(value: bool (true)) Field
    // Returns a rule that requires a string.
    + static fn string() Field
    // Replaces each error code in `errors` with its message from `translations`.
    + static fn translate_errors(errors: Map[String], translations: Map[String] (default_translations)) void
    // Returns `data` converted toward the kind of the rule, or unchanged when it cannot be.
    + fn try_cast(data: Value) Value
    // Sets whether a string may not contain ASCII lowercase letters.
    + fn upper(value: bool (true)) Field
    // Adds a check that the value is a string of ASCII letters, plus digits when `numbers` and `_` when `underscore` is set.
    + fn username(numbers: bool, underscore: bool) Field
    // Sets the maximum string length in characters (UTF-8 code points).
    + fn utf8_max(value: int) Field
    // Sets the minimum string length in characters (UTF-8 code points).
    + fn utf8_min(value: int) Field
    // Returns whether `data` passes the rule.
    + fn validate(data: Value, errors: ?Map[String] (null), field_name: ?String (null)) bool
    // Validates `data` like `validate`, then turns the codes in `errors` into messages.
    + fn validate_and_translate(data: Value, errors: Map[String], translations: Map[String] (default_translations)) bool
}
```

## Globals for 'validate'

```js
// The English messages `translate_errors` uses by default, keyed by error code.
+ global default_translations : Map[String]
```
