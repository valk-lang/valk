
# Documentation

## Table of contents

<table>
<tr><td width=200px><br>

* [Standard library API](#standard-library-api)
* [Getting started](#getting-started)
* [Basic example](#basic-example)
* [Command line](#command-line)
* [Types](#types)
* [Variables](#variables)
* [Strings](#strings)
    * [Regular expressions](#regular-expressions)
* [Arrays](#arrays)
* [Maps](#maps)
    * [Sets, deques and heaps](#sets-deques-and-heaps)
* [Arenas and links](#arenas-and-links)
* [Typehints](#typehints)
* [Tagged unions](#tagged-unions)


<br></td><td width=200px><br>

* [Functions](#functions)
   * [Type default values](#type-default-values)
   * [Errors](#errors)
   * [Error handling](#error-handling)
   * [Throw functions](#throw-functions)
   * [Deferred calls](#deferred-calls)
   * [Exit functions](#exit-functions)
   * [Closures](#closures)
* [Classes](#classes)
* [Copy and clone](#copy-and-clone)
* [Interfaces](#interfaces)
* [Generics](#generics)
* [Modes](#modes)
* [Traits](#traits)
* [Finalizers](#finalizers)
* [Weak references](#weak-references)
* [Globals](#globals)
* [Aliases](#aliases)
* [Documentation comments](#documentation-comments)
* [Tokens](#tokens)
    * [Let](#variables)
    * [If/Else](#if-else)
    * [Match](#match)
    * [While](#while)
    * [Each](#each)
    * [Throw](#errors)

<br></td><td width=200px><br>

* [Null checking](#null-checking)
* [Files](#files)
    * [File locks](#file-locks)
    * [Paths](#paths)
* [JSON](#json)
* [DateTime](#datetime)
* [Time zones](#time-zones)
* [Logging](#logging)
* [Random numbers](#random-numbers)
* [Coroutines](#coroutines)
* [Threads](#threads)
* [Channels and cancellation](#channels-and-cancellation)
* [Signals](#signals)
* [Access Types](#access-types)
* [Value Scopes](#value-scopes)
* [Compile macros](#compile-macros)
* [Atomics](#atomics)
* [Testing](#testing)
* [Benchmarking](#benchmarking)
* [Code coverage](#code-coverage)
* [Debugging](#debugging)
* [HTTP Client](#http-client)
* [HTTP Server](#http-server)
    * [WebSockets](#websockets)
* [Sockets](#sockets)
* [Templates](#templates)
* [Crypto](#crypto)
* [Compression](#compression)

<br></td><td width=200px><br>

* [Embed](#embed)
* [Namespaces](#namespaces)

* [Unsafe](#unsafe)
    * [Structs](#structs)
    * [External libraries](#external-libraries)
    * [Linking](#linking)
    * [Building native libraries](#building-native-libraries)

* [Valk manager](#valk-manager)
* [Data races](#data-races)

<br></td></tr>
</table>

## Standard library API

See: [API docs](api.md), or [api-full.md](api-full.md) with every description in full

## Getting started

Install on Linux, macOS, or WSL:

```sh
curl -sSL https://valk-lang.dev/install.sh | bash
```

Windows (via PowerShell):

```sh
irm https://valk-lang.dev/install.ps1 | iex
```

Manual download: [Download page](https://valk-lang.dev/download)


## Basic example

```rust
// main.valk
fn main() {
    println("Hello world!" + " 🎉")
}
```

```sh
valk build main.valk -o ./main
./main
```

`main` can take the command line arguments; the first one is the program path.

```rust
fn main(args: Array[String]) {
    each args as arg : println(arg)
}
```

## Command line

```sh
valk build ./src -o ./app                   # Compile a directory or .valk files
valk build ./src -o ./app --run             # Compile, then run
valk run ./src -- alice bob                 # Compile and run; program arguments go after --
valk test                                   # Auto-discover and run tests (-f to filter, --watch to re-run)
valk bench ./src                            # Build with --release and run bench blocks
valk build ./src --test --coverage --run    # Run tests and print line/function coverage
valk build ./src -o ./app --run --watch     # Rebuild and restart when a file changes
valk build ./src -o ./app --target win-x64  # Cross compile: linux-x64, linux-arm64, macos-x64, macos-arm64, win-x64, wasm-wasm64
valk build ./src -o ./app --release --cpu native  # Use this machine's CPU features (AVX2, ...); or a name like x86-64-v3
valk build ./src -o ./app --release-fast    # Faster parallel release build without LTO
valk build ./src -o ./app --release --prof-gen         # Instrument binary to record LLVM profile data (.profraw)
valk build ./src -o ./app --release --prof-opt p.profdata # Optimize with a merged LLVM profile (llvm-profdata merge)
valk build ./src -o ./app --release --stack-traces # Optimized build with line tables and panic stack traces
valk build ./src -o ./app --io epoll        # Linux: use epoll instead of io_uring, for systems that block io_uring
valk build ./src -o ./app --sandbox         # Disable #embed, #embed_dir, and link in user code
valk check ./src                            # Typecheck and lint without building (--watch to re-check on changes)
valk check ./src --deny-warnings            # Fail on any warning (alias: -Werror)
valk fix ./src                              # Apply safe compiler auto-fixes (--dry-run to preview)
valk fmt ./src                              # Format in place and list the changed files
valk fmt ./src --check                      # For CI: list unformatted files, exit 1, write nothing
valk build -h                               # Every option
```

Builds keep compiled objects in `~/.valk/cache`, so an unchanged file is not compiled again.
Cache entries that no build used for five days are removed; `--clean` ignores the cache.

Cross compiling needs nothing extra, except OpenSSL: a release ships it for its own platform only.
A program that uses `valk.net`, `valk.http` or `valk.crypto` and targets another platform adds that platform's OpenSSL
as a dependency, for example `vman install github.com/valk-lang/openssl-win-x64 --libs`; the
other packages are `openssl-linux-x64`, `openssl-linux-arm64`, `openssl-macos-x64` and `openssl-macos-arm64`.

Targeting WebAssembly (`--target wasm-wasm64`) produces a `.wasm` module using 64-bit linear memory
and requires Binaryen's `wasm-opt` on `PATH` (or via `VALK_WASM_OPT` / `~/.valk/tools/wasm-opt`).
OS-specific modules (`valk.fs`, `valk.net`, `valk.http`, `valk.signal`, `valk.thread`) and OpenSSL
ciphers/keys are not available on `wasm-wasm64`.

Editors talk to `valk lsp run`, a language server over stdin and stdout. The
[VS Code](https://github.com/valk-lang/valk-vscode) and
[Zed](https://github.com/valk-lang/zed-valk) extensions start it for you.
Besides diagnostics, it answers hover, go to definition, completion, signature
help, formatting, the outline, find references, rename and workspace symbols.

Tab completion for commands, options, targets and the make commands of a
project comes from `valk completion`:

```sh
valk completion bash > /etc/bash_completion.d/valk
valk completion zsh  > ~/.zfunc/_valk
valk completion fish > ~/.config/fish/completions/valk.fish
```

## Types

Integer types: `int`, `uint`, `i8`, `i16`, `i32`, `i64`, `u8`, `u16`, `u32`, `u64`

Float types: `float`, `f32`, `f64`. Float literals may use an exponent: `2.5e-3`, `1e10`

`x.to_string()` gives the shortest text that reads back as the same float (`3.14159`, `3`),
as `"%x"` does; `x.to_string(2)` gives exactly two decimals (`3.14`, `3.00`).

Integer literals: `255`, hex `0xff`, octal `0c377`, binary `0b1111_1111`. A leading
zero is still decimal (`017` is 17).

Built-in classes: `String`, `Array`, `Map`, `HashMap`

Nullable types: `?String` allows the value to be `null`

`nonnull(T)` removes one nullable layer from `T`. Same as `T.$nonnull`

Function pointer: `fn({arg-types})({return-types} !Error)` e.g. `fn(i32)(bool !ParseError)`

Raw function pointer: `fnptr({arg-types})({return-types} !Error)` e.g. `fnptr(i32)(bool !ParseError)`

Coroutine type: `co({return-types} !Error)` e.g. `co(i32 !ParseError)`

Other: `ptr` <- raw pointer (unsafe)

Integers do not convert implicitly to raw pointers; use `value.@cast(ptr)` when
intentionally forging an address. A raw `ptr` converts implicitly to `uint`.

---

`int` becomes `i32` or `i64` based on the compile target

`uint` becomes `u32` or `u64` based on the compile target

Every integer type exposes its range as `T.$max` and `T.$min`, e.g. `u8.$max` is `255`.
A negative constant never converts to an unsigned type: `let n: uint = -1` and `n == -1` are
compile errors, write `uint.$max`

Integers count bits with `x.leading_zeros()`, `x.trailing_zeros()` and `x.count_ones()`.
`a.mul_wide(b)` on `u64`/`uint` returns the full 128-bit product as `(high, low)`

`float` becomes `f32` or `f64` based on the compile target

## Variables

```rust
// let {name} [: {type}] = {value}
let count = 5                  // Inferred as int
let unsigned: uint = 5         // Explicit type
let converted = count.to(uint)
let text: String = count       // Converted to String automatically
let parsed = "100".to(u8) ! 0 // Parsing text throws SyntaxError: not a number, or outside the u8 range
```

Unary `-` accepts any integer or floating-point expression, including variables,
calls, and parenthesized expressions. Applying it to another type is a compile
error.

## Strings

```rust
let name = "Peter"
let msg1 = "Hello " + name + "!" // Concat strings
let msg2 = "Hello %name!" // Short way
let msg3 = "Name length x 2: %{ name.length * 2 }!" // Any expression that can be converted to String
let msg4 = "Hello \%name!" // Escape the %
let msg5 = r"Hello %name!" // Raw string

// Format specifiers: %{expr:[[fill]align][sign][#][0][width][.precision][type]}
let padded = "%{42:05}"             // "00042"
let hex = "%{255:#06x}"             // "0x00ff" (also: X, b, o, d)
let fixed = "%{3.14159:.2f}"        // "3.14" (also: e, E)
let aligned = "%{"hi":*>6}"         // "****hi" (align: < left, > right, ^ center)
let truncated = "%{"abcdef":.3}"    // "abc"
// Dynamic format specs at runtime: core.format_int, format_uint, format_float, format_string
// Basics
s.length // Length in bytes
s.starts_with(x) bool
s.ends_with(x) bool
s.is_empty() bool
s.contains(x) bool
s.trim() String // Without whitespace (Unicode spaces too) at both ends; s.trim("-") removes "-" instead
s.split(",") Array[String] // s.split("=", 2) gives at most 2 parts, the last one holds the rest
s.lines() Array[String] // Split at "\n" and "\r\n"
s.last_index_of(x) uint // Byte offset of the last x; throws when missing
s.count(x) uint // How often x occurs
s.repeat(3) String
s.lower() String // Convert Unicode text to lowercase
s.upper() String // Convert Unicode text to uppercase
s.range(start_index, length) String // Sub string using byte offsets
s[i] // Byte at index i; an index past the end reads 0
let middle = s[1 .. 3] // Same as s.range(1, 3): three bytes starting at byte offset 1
s.utf8.length // Length in Unicode characters
s.utf8.range(start_index, length) String // Sub string using character offsets
each s.utf8.chars() as ch { } // Iterate Unicode characters (each `ch` is a String)
each s.words() as word { } // Iterate the parts between whitespace, without allocating
each s as byte { } // Iterate bytes (u8)
```

Full `String` API: [core](api.md#core)

## Regular expressions

API for [valk.regex](api.md#regex)

`Regex.new(pattern, flags)` compiles a pattern once; the flags are `i` for
case-insensitive, `m` for `^` and `$` at line boundaries, and `s` for `.`
matching newlines. Matching never backtracks: every pattern runs in time
proportional to the text length times the pattern size, so untrusted
patterns cannot hang a program. Offsets are byte offsets into the text.

```rust
use valk.regex

let re = regex.Regex.new("(?P<user>\\w+)@(?P<host>[\\w.]+)") ! panic("bad pattern")
let m = re.find("mail me@example.com today") ?? return
println(m.to_string())                 // me@example.com
println(m.named("host") ?? "")         // example.com
println(m.get(1) ?? "")                // me
println(m.start)                       // 5

each re.find_all("a@b.c x@y.z") as found : println(found.to_string())
re.is_match("nothing here")           // false
re.replace("me@home you@work", "${host}:${user}")   // home:me work:you
re.replace_with(text, fn(m: regex.Match) String { return m.to_string().upper() })
let comma = regex.Regex.new("\\s*,\\s*") ! panic("bad pattern")
comma.split("a , b,c")                 // ["a", "b", "c"]
regex.escape("1+1=2")                  // 1\+1=2
```

Supported syntax: literals and escapes (`\n \t \xHH \x{HHHH}`), `.`,
classes `[a-z]`, `[^...]`, `\d \w \s` and their negations (ASCII), POSIX
classes `[[:alpha:]]`, anchors `^ $ \A \z`, word boundaries `\b \B`, groups
`(...)`, `(?:...)`, `(?P<name>...)`, `(?<name>...)`, inline flags `(?i)` and
`(?i:...)`, quantifiers `* + ? {n} {n,} {n,m}` with a `?` suffix for lazy
matching, and alternation `|`. Alternation is leftmost-first like Perl and
RE2: `a|ab` on `ab` matches `a`. Backreferences, lookaround and `\p{...}`
classes are not supported and fail with `unsupported`; malformed patterns
fail with `syntax` and carry a `message` and byte `position`. Case folding
covers the Unicode simple case-folding equivalents of a code point, so `(?i)ß`
also matches `ẞ` and `(?i)k` also matches KELVIN SIGN. Patterns match code
points, and a byte that is not valid UTF-8 matches as the code point of its
value.

## Arrays

Prefer `append` over `prepend` when possible; appending is significantly faster.

```rust
let arr = Array[int]{ 1, 2, 3 } // Create array
let arr : Array[int] = .{ 1, 2, 3 } // Using typehint
let zeros = Array[int]{ 0 x 10 }  // Ten copies of one value (Array.fill)
// Basics
arr.append(4)
arr.prepend(5)
let v = arr.get(0) ! panic("Empty array")
let first_three = arr[0 .. 3] // Same as arr.range(0, 3)
arr.clear()
//
each arr as value {}
each arr as value, index {}
```

Over an array of tuples, one name holds each element whole, and several names
split it into its members, with the index after them. `each ... into` keeps the
element whole next to its index, which generic code over `Array[T]` should use
when it needs the index:

```rust
let pairs = Array[(String, int)]{ ("a", 1), ("b", 2) }
each pairs as pair {}                  // pair[0], pair[1]
each pairs as name, count, index {}
each pairs into pair, index {}
```

For a grid, one array indexed by `x + y * width` is faster than an array of rows:

```rust
let cells = Array[u8]{ 0 x width * height }
cells[x + y * width] = 1
```

Full `Array` API: [core](api.md#core)

Callbacks cover the common searches and transforms: `any`, `all` and `find`
take a `fn(T)(bool)`, `map` builds a new array from a `fn(T)(R)`, and
`reduce(init, fn(R, T)(R))` folds the elements into one value. `filter`
copies matching items into a new array. `remove_where` removes matching items
from the original. `extract` takes matching items out of the original and
returns them. Arrays of numbers also offer `sum()`, `min()` and `max()`;
`min_by(key)` and `max_by(key)` give the element with the smallest or largest key,
such as `users.min_by(fn(u) { return u.age })`. `first()` and `last()` read an end
without removing it, and `insert(index, value)` shifts the rest up. On a sorted
array, `binary_search(value)` returns whether the value is there and its position,
or where to insert it to keep the order.
`sort`, `reverse`, `shuffle` and `remove_duplicates` update the array in place;
`sorted`, `reversed`, `shuffled` and `unique` return a new array.

```rust
let nums = Array[int]{ 3, 1, 2 }
let has_big = nums.any(fn(v) { return v > 2 })
let strs = nums.map(fn(v) { return v.to(String) })         // Array[String]
let total = nums.reduce(0, fn(t, v) { return t + v })      // 6, same as nums.sum()
```

A function literal passed where a function type is expected may leave out its
parameter types and return type; they come from that type. A generic argument
such as the `R` of `map` follows from the literal's return value, and one given
by an earlier argument, like `reduce`'s start value, types the literal's
parameters. `nums.map[String](...)` still names it explicitly.

Use `arr.sort()` for elements that support ordering, or `arr.sorted()` for a
copy. Other element types require a comparator whose parameters have the
element type; for an `Array[Array[int]]`:
`rows.sort(fn(a: Array[int], b: Array[int]) bool { return a[0] > b[0] })`.
The comparator returns true when `a` should come after `b`. Sorting is stable:
elements that compare equal keep their order. `sort_by` sorts by a key that has an
order, computed once per element: `users.sort_by(fn(u) { return u.age })`, and
`sorted_by` returns a sorted copy.

The value of an `each` or a `lock` ends at the keyword that follows it (`skip`, `as`), so a
literal there needs no parentheses: `each Array[String]{ "a", "b" } as word { ... }`. The value
of an `if` or a `while` is followed by the body instead, so `{` opens that body and a literal in
the condition is written `if (Thing{ ok: true }).ok { ... }`.

Fresh slice storage is a language form, not a class: `[int]{ 1, 2, 3 }`
allocates from a list and returns the `mut &[int]` that owns the elements,
`[u8]{ 0 x n }` repeats a value `n` times; the `x n` goes on the value's line. `[T]{ null x n }` skips the fill and is only safe when every
zero `T` is a valid value; for reference elements it requires `@unsafe`.
Container methods resize containers and create views. Writing the raw storage
fields of an `array` or `slice`, including their length, requires `@unsafe`,
even in the source that declares the type.

`arr[i]` on an `Array` of structs hands out a copy of the element, because the
array's storage can move when it grows. Assigning into that copy, or calling a
method that changes it, is a compile error; borrow the element with
`&arr[i]`, write through a writable view (`arr.view()` returns a
`mut &[T]`), or store the changed struct back with `arr.set(i, value)`.

A borrow only reads unless it says `mut`: `&[T]` and `&T` are read-only
views, `mut &[T]` and `mut &T` may be written through. The `&` operator is
the only borrow form: `&storage` borrows as writable as the storage allows,
so there is no `&mut`. A slice type declared
with `$immutable`, like `String`, is read-only everywhere outside its own class. Any slice, array or
string converts to `&[T]`, so `fn write(data: &[u8])` accepts strings, byte
buffers and slices without copying, while `fn read(buf: mut &[u8])` needs
writable storage. Assigning through a read-only borrow, or calling a method
that changes it is a compile error.
A named slice such as `String` or your own `slice Bytes of u8 {}` converts to
the bare forms, never the other way around, and two different names never
convert to each other: a name is a promise only its own class can keep.

A fixed array on the stack, such as `let key: [u8 x 4] = { 1, 2, 3, 4 }`, and
other storage of the current frame can be lent to a function whose parameter is
`local &T`, `local &[T]` or `local mut &[T]`. Such a parameter cannot be stored,
captured or returned, so the storage cannot outlive the frame. A parameter
without `local`, like `ByteReader.new(source: &[u8])`, may keep what it gets and
only takes storage that lives elsewhere: a class property, a global, or a heap
slice such as `[u8]{ 0 x 4 }`. A `.{ 1, 2, 3 }` literal passed to a `local`
parameter fills an inline array that the frame lends for the call:
`crypto.hex_encode(.{ 0xab, 0xcd })`. The standard library declares its byte
inputs that way (`io.Writer.write`, hashing, encoding, compression).
The compiler reports a borrow parameter that the body never keeps, with the
`local` spelling to write.

A function can hand back part of what it was lent by declaring a `local`
result: `fn tail(data: local &[u8]) local &[u8] { return data.view(1, 2) }`. The
result may only come from the parameters. At the call it is `local` again when
frame storage went in, and an ordinary `&[u8]` when the arguments were owned, so
`tail(heap_bytes)` can be stored. Methods of `&[T]` take their receiver this way;
`view()` returns a `local` result. A slice method that keeps its receiver is
marked `$owned`, like `bytes.reader()`, and cannot be called on frame storage.

A fixed array `[T x N]` stores `N` elements inline. Its length cannot change, and indexes are checked at compile time when they are known.

```rust
let sizes: [int x 3] = { 1, 2, 3 }
sizes[1] = 20
println(sizes.length) // 3
print_sizes([int x 3]{ 4, 5, 6 })
```

`[T x N]{ ... }` writes a fixed array where a value is needed; `{ ... }`
suffices when the type is already known, and `v...` repeats the last value
to the end. An entry is one element, as in `Array[T]`, so a tuple element is
written as it is and never spread: `[(u8, u64) x 1] = { pair() }`, and
`[u8 x 2] = { two_bytes() }` is rejected because a `(u8, u8)` is not a `u8`.

### Vectors

A vector type such as `u8x16`, `i32x4` or `f64x2` holds that many lanes of a number type in
one 64 to 512 bit value (`u8x32`, `f32x8` and `i64x8` are the wider forms). Operators work
per lane: `+ - *` on every vector, `/` on float vectors, `& | ^ ~` on integer vectors, and
`<< >>` by a constant count. `==` and `!=` compare whole vectors. The compiler turns them into
the SIMD instructions of the target, or plain instructions where the CPU lacks them; use
`--cpu` to allow wider ones.

```rust
fn count_spaces(text: local &[u8]) uint {
    let spaces = $splat[u8x16](' ')
    let total: uint = 0
    let i: uint = 0
    while i + 16 <= text.length {
        let chunk = $load[u8x16](text, i)
        total += $count_ones($mask_bits($eq(chunk, spaces)))
        i += 16
    }
    while i < text.length {
        if text[i] == ' ' : total++
        i++
    }
    return total
}
```

Builtins (the type goes in `[...]` where it cannot be inferred):

- `$splat[T](x)`: every lane `x`. `$load[T](view, offset)` and `$store(view, offset, v)` read
  and write a vector at byte offset `offset` of a `&[u8]`, `Array`, `String` or any other view
  of the element type; the access is bounds-checked and needs no alignment.
- `$extract(v, i)`, `$insert(v, i, x)`: one lane; `$shuffle(a, b, i0, i1, ...)` picks lanes
  from two vectors by constant index (`0..lanes-1` from `a`, `lanes..` from `b`).
- `$eq $ne $lt $gt $lte $gte(a, b)`: per-lane compares, giving a mask: a signed integer vector
  of the same lane width with all bits set where the compare holds. `$select(mask, a, b)`
  takes `a` where the mask is set, `$mask_bits(mask)` packs one bit per lane into a `uint`.
- `$reduce_add $reduce_min $reduce_max(v)` on any vector, `$reduce_and $reduce_or
  $reduce_xor(v)` on integer vectors, give one lane value. `$bitcast[T](v)` reinterprets the
  bytes as another vector type of the same size.
- `$lookup(table, indexes)`: for every byte lane of `indexes`, the byte of `table` at that
  index (16 or 32 lanes; an index with bit 7 set gives 0). It needs a byte shuffle
  instruction, so on x86-64 the function must be marked `$target_ssse3` (16 lanes) or
  `$target_avx2` (32 lanes).
- `$clmul(a, b)`: the carry-less product of two `u64` values as a `u64x2` (low half in lane 0),
  as CRC and GCM computations use. x86-64 only, in a function marked `$target_pclmul`.

A function flag `$target_ssse3`, `$target_sse41`, `$target_avx`, `$target_avx2` or `$target_pclmul`
compiles one function for that CPU feature regardless of `--cpu`; call it only after
`core.cpu_has(.avx2)` (or `.ssse3`, `.sse41`, `.pclmul`) said the machine has it, with a plain version for the others. Such a
function cannot be `$inline` and cannot take or return a vector wider than 128 bits.

Every range in Valk is a start offset and a length, never a start and an end,
so there is no inclusive or exclusive bound to remember. `value[start .. length]`
and `value.range(start, length)` return a copy. `&value[start .. length]` and
`value.view(start, length)` return a view that shares the elements with `value`:

```rust
let values = Array[int]{ 1, 2, 3, 4 }
let copy = values[1 .. 2]  // Array[int], independent of values
let view = &values[1 .. 2] // mut &[int] over the same elements
view[0] = 20               // values is now { 1, 20, 3, 4 }
```

Both forms call an instance method: `$range` for the copy and `$view` for the
view. The hook must accept `(start_index: uint, length: uint)` and return one
value. This lets custom collection types support the same syntax.

An `Array` also converts to a view where one is expected: passing it to a
`&[T]`, `local &[T]` or `mut &[T]` parameter passes `values.view()`. A function
written for views therefore takes arrays, other views, fixed arrays and
literals alike:

```rust
fn total(values: local &[int]) int {
    let sum = 0
    each values as value : sum += value
    return sum
}
total(Array[int]{ 1, 2, 3 }) // 6
total(.{ 4, 5 })             // 9
```

A view that is kept covers the storage the array had at that moment: after the
array grows, the two no longer see each other's changes.

## Maps

A `Map` is a key/value store with `String` keys and a configurable value type. Use `HashMap` when keys are not strings.

```rust
let m = Map[uint]{ "a" => 1, "b" => 2 } // Create map
let m : Map[uint] = .{ "a" => 1, "b" => 2 } // Using typehint
// Basics
m.set(key, value)
m.remove(key) // The last entry takes the removed slot, so iteration order changes
m.has(key)
m.clear()
let v = m.get("a") ! 0 // get throws when the key is missing
let w = m["a"]          // [] gives the zero value (0, false, or null) for a missing key
//
each m as value {}
each m as value, key {}
each m as value, key, index {}
```

Removing entries inside `each` over the same map is safe (also for `HashMap`, `HashSet` and
`FlatMap`): every entry you do not remove is still visited once, a removed entry that the
loop has not reached yet is skipped, and the index keeps counting 0, 1, 2, ...

```rust
each m as value, key {
    if value == 0 : m.remove(key)
}
```

`remove_where` does the same in one call and keeps the order of the rest; `retain`
keeps the matching entries instead. Both work on sets with a one-argument function.

```rust
m.remove_where(fn(value: uint, key: String) bool { return value == 0 })
```

Full `Map` API: [core](api.md#core)

If you need non-string keys, use `HashMap`. `HashMap` and `Map` are compatible types.

```rust
let h = HashMap[uint, String]{ 5 => "x", 10 => "y" }
// Map and HashMap are compatible types as long as the key/value types match
let a : Map[uint] = .{ "v1" => 10 }
let b : HashMap[String, uint] = a
let c : Map[uint] = b
```

Keys are integers, pointers, types with a `hash` method (such as `String`), or
structs, tuples and fixed arrays made of those: they hash their parts the way `==`
compares them, so `HashMap[(int, int), T]` and a `struct Point` key need no code.
A part that is a float, or a struct with its own `$eq`, needs a `hash` method of your own.

`add` counts with one lookup, and `update` changes a value through a closure:

```rust
let counts = HashMap[String, uint]{}
each "a b a".words() as word : counts.add(word, 1) // a => 2, b => 1
counts.update("c", fn(old: ?uint) uint { return (old ?? 0) + 10 })
```

Full `HashMap` API: [core](api.md#core)

## Sets, deques and heaps

`HashSet` holds unique values, hashed like `HashMap` keys. `Deque` is a
double-ended queue with amortized constant-time pushes and pops at both ends
and indexed access from the front. `Heap` is a binary heap that pops the
smallest item first, or the item a comparator puts first.

```rust
let seen = HashSet[String]{ "a", "b" }
seen.add("c")                 // chainable; insert() tells whether the value was new
seen.has("a")                 // true
seen.remove("b")              // true when it was present
let both = seen.intersection(HashSet[String]{ "a", "z" })
let all = seen + HashSet[String]{ "z" }   // union
each seen as value {}

let queue = Deque[uint]{ 2, 3 }
queue.push_front(1)
queue.push_back(4)
let first = queue.pop_front() ! panic("empty")   // 1
let last = queue.pop_back() ! panic("empty")     // 4
queue[0]                      // indexed from the front
queue[0] = 9 !!               // assignment throws `missing` out of range

let heap = Heap[int]{ 5, 1, 4 }
let smallest = heap.pop() ! panic("empty")       // 1
let by_length = Heap[String].new(fn(a: String, b: String) bool { return a.bytes < b.bytes })

// Ordered collections (sorted iteration, min/max, floor/ceil, range queries)
let sorted_map = BTreeMap[String, int]{ "c" => 3, "a" => 1, "b" => 2 }
let min_k, min_v = sorted_map.min() ! panic("empty")    // "a", 1
let floor_k, _ = sorted_map.floor("bb") ! panic("none") // "b"
each sorted_map.range("a", "b") as val, key {}          // visits "a", then "b"

let sorted_set = BTreeSet[int]{ 30, 10, 20 }
each sorted_set.range(10, 25) as value {}               // visits 10, 20
```

Full API: [core](api.md#core)

An indexed assignment goes through the type's `$offset_assign` hook, and
that hook may throw. The handler then follows the assignment: `deque[i] = v
!!`, `deque[i] = v ! { ... }` or `deque[i] = v _`, and without one the
error passes to the caller like any other. When the right-hand side itself
throws, the handler belongs to that value; parenthesize it to give the
assignment its own: `deque[i] = (compute() ! 0) !!`. `Type{ v x n }` builds
any class with a `static fn fill(value, amount)`, as `Array` has.

A compound assignment such as `values[i] += 1` reads the element through
`$offset` and stores it back through `$offset_assign`, evaluating `values` and
`i` once. A handler after the value covers both: `counts[word] += 1 ! 0`
starts a missing key at 0.

## Arenas and links

An `Arena[T]` keeps many items in one block, and a `Link[T]` refers to one of them. It suits trees,
graphs and grids: a million items cost the garbage collector a single object, and a link takes 4
bytes, also when it is nullable. Items cannot be removed one by one; `clear` drops them all and
dropping the arena frees everything at once.

```rust
struct Node {
    value: int
    left: ?Link[Node] (null)
    right: ?Link[Node] (null)
}

let nodes = Arena[Node]{}
let leaf = nodes.add(Node { value: 2 })
let root = nodes.add(Node { value: 1, left: leaf })

println(nodes[root].value)          // A copy of the item
nodes.ref(leaf).value = 3           // Changes the item in place
let left = nodes[root].left
if isset(left) : println(nodes[left].value)
```

A link is its own type: `nodes[0]`, a link to another type of item and an unchecked `?Link` are
compile errors. Reading through a link is always checked, so a link from another arena or one kept
past `clear` can reach the wrong item or panic, but never invalid memory. `nodes.link(index)` turns
a position into a link, as in a grid, and `link.index` gives the position back.

In a loop that adds nothing, read through `let view = nodes.view()`, which works the same way but
is faster. Items added after that are not in the view. A nullable link costs a check on each read,
so a loop that reads many links is faster when they are not nullable.

## Typehints

Variables, properties, globals, and function arguments can have explicit type hints. When the expected type is known, `.` names something of that type without repeating its name: a value built with `.{ ... }`, an enum member, a static function, or an error code.

```rust
enum Color { red, green }

let color: Color = .red          // enum member
let tool: Tool = .of_size(4)     // static function
let point: Point = .{ x: 1 }     // class init
paint(.green)                    // through the type of the argument
```

A `.name` with no expected type to resolve against is an error that says so.

```rust
// Variables
let x : Array[int] = .{ 1, 2, 3 }
// Function arguments
fn test(list: Array[int]) {}
test(.{ 1, 2, 3})
// Properties
class A {
    list: Array[int]
}
let ob = A { list: .{ 1, 2, 3 } }
// Operators also typehint for the value on the right side
let is_equal = (ob.list == .{ 3, 2, 1 })
```

A typehint on a number only types plain literals: `let x: u8 = 200 + 55` is a `u8`
constant, while `let y: i16 = a + b` computes `a + b` in the operands' type and
converts the result.

A literal next to a typed value takes that value's type: in `x * 2.0`,
`cond ? 0 : n` and `cond ? n : 0` the literal has the type of `x` or `n`. When
it does not fit that type, an operator computes in the literal's own type
(`small_u8 + 300` is an `int`), and a ternary takes the closest type that holds
both: `cond ? 300 : small_u8` is a `u16`, `cond ? -1 : small_u8` an `i16`. A
`value NAME (28.0)` constant behaves as the literal it stands for. A variable
does not: `let bar = 360` is an `int`, so declare `let bar: i32 = 360` when it is
meant for an `i32`.

## Tagged unions

A tagged union lets a value be one of several types. Give the union a name when
you want to reuse it:

```rust
union Value : String | int | bool | null {}

fn describe(value: Value) String {
    return match value : String {
        null => "missing"
        String as text => text
        int as number => "number: %number"
        bool as enabled => enabled ? "enabled" : "disabled"
    }
}

let value: Value = 42
println(describe(value))
```

A case names an alternative by type; a tuple alternative is named with its
parenthesized type, `(String, int) as pair`.

A nullable subject may have a `null` case; the arms after it see the subject as
non-null, so `default => x.v` needs no check of its own. An enum match on a
nullable enum is exhaustive when `null` and every item are handled. Use `as` to access the value in a `match` case. When every type is handled, a
`default` case is not needed. The type
after `match value :` is the type every case must produce. Leave it out when the
`match` is a statement rather than a value. A case of a value `match` may also
leave instead of producing a value, with `return`, `throw`, `break`, `continue`
or `panic`. A `match` on a `bool` is exhaustive when `true` and `false` are handled.

A `null` alternative is a value of its own, like JSON's `null`: a `Value` holding
it is set, and `?Value` still says whether there is a value at all. An alternative
itself cannot be nullable; write `?Value` for a union that may be missing. A `null`
case matches the alternative and, on a nullable subject, a missing value too.

For a union used only once, write it directly as a type, such as
`String | int`. Named unions can also contain functions and getters.

A named union can contain itself through a container, which makes tree data such
as JSON a union of its own. It cannot contain itself directly or by value, as in a
fixed array or a tuple.

```rust
union Json : int | String | bool | null | Array[Json] | Map[Json] {}

let doc: Json = Map[Json]{ "tags" => Array[Json]{ "a", "b" } }
```

Omit `: ...` to declare a union with **named variants** (unit, single-payload, or multi-payload, optionally generic). Construct variants with `Union.variant(...)` or `.variant(...)` when the type is known, and destructure variants, tuples, structs, and classes in `match` arms:

```rust
union Event {
    quit
    click(int, int)
    key(String)
}

let ev: Event = .click(10, 20)
match ev {
    .quit => println("quit")
    .click(0, y) => println("y=%y")
    .click(x, y) => println("%x,%y")
    .key(k) => println(k)
}

match point {
    Point { x: 0, y } => println("y=%y")
    .{ x, .. } => println("x=%x")
}
```

## Functions

```rust
// Arg2 has a default value of 5
// Default values are defined between brackets `()` after the argument type
fn add(arg1: int, arg2: int (5)) int {
    return arg1 + arg2
}

fn main() {
    add(1)    // result: 6
    add(2, 2) // result: 4
    add()     // Compile error
}
```

`_` keeps the default of an argument when a later one is given:
`greet(_, "?")` for `fn greet(name: String ("world"), end: String ("!"))`.
Arguments can also be given by name, after the positional ones and in any order,
leaving out those with a default: `greet(end: "?")`, `resize(height: 5, width: 7)`.

A last parameter written `name: ...Type` takes any number of values, which the
function receives as an `Array[Type]`. `...array` passes an existing array instead:

```rust
fn sum(values: ...int) int {
    let total = 0
    each values as v : total += v
    return total
}

sum()            // 0
sum(1, 2, 3)     // 6
sum(...numbers)  // the elements of an Array[int]
```

Calls evaluate the callable or method receiver first, then arguments from left to right, in the order they are written. `co` uses the same order before starting the coroutine.

A function returns several values as a tuple. Take them apart with names, or
read one with `[n]`, where `n` is a constant:

```rust
fn size() (int, int) {
    return (640, 480)
}

let w, h = size()
let s = size()
println(s[0] + "x" + s[1]) // 640x480
```

Tuples compare with `==`, and when every member can be ordered also with `<`, `>`, `<=`
and `>=`: member by member from the first, so `(1, 9) < (2, 0)`. A `Heap[(int, uint)]`
or `Array[(int, String)].sort()` therefore needs no comparison function.

Existing variables, properties and elements take a tuple with parentheses on
the left. The right side is evaluated completely first, so this swaps:

```rust
(a, b) = (b, a)
(w, h) = size()
(_, count) = parse(line) // `_` skips a value
```

Command line arguments are passed to `main` when it declares an `Array[String]` argument (the first item is the program path):

```rust
fn main(args: Array[String]) {
    each args as arg : println(arg)
}
```

Append `$inline` to request inlining, `$noinline` to prevent it, or `$hot` / `$cold` to hint
call frequency to the optimizer:

```rust
fn add_one(value: int) int $inline { return value + 1 }
fn add_two(value: int) int $noinline { return value + 2 }
fn slow_path(msg: String) $cold { println(msg) }
```

`$inline` cannot be combined with `$noinline` or `$cold`, and `$hot` cannot be combined with `$cold`.
For individual branch conditions, `$likely(cond)` and `$unlikely(cond)` return the same `bool`
while hinting which branch is expected to be taken.

Objects that provably stay in one scope are not given to the garbage collector: they are freed
together when the scope ends. That includes what a loop adds to a list, when every object a round
makes is added on every path and nothing is taken out or replaced in a loop:

```rust
fn numbers(count: int) Array[Item] {
    let list = Array[Item]{}
    each 0 .. count as i : list.append(Item { n: i })
    return list
}
```

Where the compiler cannot see that, such as a loop that fills a `Map` with `set`, the objects stay
with the garbage collector, because whatever the loop no longer uses would stay until the scope
ends. `$region` on a function says its loops may do that:

```rust
fn index(words: Array[String]) Map[Item] $region {
    let found = Map[Item]{}
    each words as word, i : found.set(word, Item { n: i.to(int) })
    return found
}
```

A small object that lives exactly as long as its scope is made in the frame of its function. A
function that only makes a few other objects per call leaves them to the garbage collector, which
frees such objects at no cost; `$region` asks for a region there too.

`valk build --region-report` shows where each object lives and why.

`$deprecated` keeps a function callable but warns at every call from another
package. The warning quotes the sentence of the `///` block that starts with
"Deprecated", so say what to use instead; `valk doc` shows the flag and editors
strike the name through in completions. `valk build --no-warn-deprecated`
silences these warnings alone, for a build that has to keep using an old
dependency while every other warning stays visible:

```rust
/// Deprecated: use `equals_bytes`.
+ fn equal_bytes(a: ptr, b: ptr, length: uint) bool $deprecated {
    return equals_bytes(a, b, length)
}
```

### Type default values

A class, struct, or other named type can provide the value returned by
`.$default_value` with a static function marked `$default`:

```rust
struct Point {
    x: int
    y: int

    static fn origin(x: int (0), y: int (0)) SELF $default {
        return SELF { x: x, y: y }
    }
}

let point: Point = Point.$default_value
```

The function must be static and return its own type. Its arguments, if any,
must have default values. Omitted non-null properties use the same default;
nullable types default to `null`.

### Deferred calls

Use `defer` to schedule a function call for the end of the current function.
Deferred calls run after the return value or thrown error has been evaluated,
and before the function gives control back to its caller.

```rust
fn use_resource(resource: Resource) {
    defer resource.close()

    resource.write("done")
}
```

Deferred calls run in reverse order when the function returns or passes an
error to its caller. Values are captured when `defer` is reached. If the call
can return an error, handle it on the `defer` line.

A block defers several statements at once. It captures values the same way, so
assign to objects rather than to variables inside it, and it cannot `return` or
`throw`: handle errors inside the block.

```rust
defer {
    file.close() ! log.warn("close failed")
    lock.unlock()
}
```

### Errors

Functions can return errors using `throw`. Error types are named `union` types — either one of the built-in ones or your own.

Each variant can carry payload values, and variants wrapping another error union can be marked `$auto` so `!>` and `throw` wrap them automatically:

```rust
+ union MyError {
    invalid_input(String)
    missing_key(String, Key)
    lookup(LookupError) $auto
}
```

Usage:

```rust
fn find_value(key: Key) Value !MyError {
    // ...
    throw .missing_key("Key not found", key)
    // ...
}

fn load_value(map: Map[Value], key: String) Value !MyError {
    // `!>` automatically wraps `LookupError` into `MyError.lookup(e)` via `$auto`
    return map.get(key) !>
}
```

Built-in error types:

```rust
union GenericError { error } // Generic error
union SystemError { failed, unsupported } // OS query failures
union IterError { end } // End an 'each' loop
union InitError { init } // Initialization failure
union LookupError { missing, exists, range, empty } // Lookups and collections
union SyntaxError { syntax } // Parsing failures
```

### Error handling

When calling this function the error must always be handled. There are many ways to do this:

```rust
// ! Provide an alternative value when an error occurs
let v = my_func() ! "hello"
// ! Run code if the function returns an error
my_func() ! { print("error") }
// If the call's value is needed, the handler must yield a value with `<-`
// or exit through return, break, continue, throw, panic, or an exit function.
let v = my_func() ! { print("error"); <- "fallback" }
let v = my_func() ! { print("error"); return }
// ! You can also use a single line
let v = my_func() ! return
// !> pass the error to the parent caller (auto-wrapping via `$auto` when needed)
let v = my_func() !>
// _ Ignore the error, but the return type/value is always `void`
my_func() _
// !! panic on error
let v = my_func() !!
```

The alternative after `!` ends at a comparison, `&&`, `||` or `? :`, the same as the right side
of `??`. Arithmetic still belongs to it:

```rust
if count() ! 0 == limit { }   // (count() ! 0) == limit
let n = count() ! 1 + 2       // count() ! (1 + 2)
```

An `if`, `while` or `each` may carry a handler on its condition; the `{` that follows opens the
body, not a class init:

```rust
while rows.next() ! panic("Cannot read: %{E.message}") {
    println(rows.name)
}
```

A handler written as a block takes the first block, and the body follows as a second one:
`while value() ! { ... } { ... }`. In a `while` condition the handler may `break` or `continue`
the loop.

Inside an error handler, `E` is the thrown union value. Check a variant with `is .variant` (works on both payloadless and payload variants, as well as nullable unions), compare payloadless variants with `==`, or destructure with `match`. Standard library error unions also define `to_string() String $auto`, so `"%{E}"` and `E.to_string()` work out of the box:

```rust
"x".to_int() ! {
    if E is .syntax : println("not a number: %{E}")
}
```

```rust
fn main() {
    my_func() ! {
        if E is .invalid_input : println("invalid input")
        match E {
            .fail => println("`fail` was thrown")
            .invalid_input(msg) => println("Invalid input: " + msg)
            default => println("Another error was thrown")
        }
    }
}
```

### Throw functions

Throw functions centralize repeated error construction. They are ordinary error-returning functions marked with `$throw`, which lets callers invoke them where a `throw` statement is required. Every path through a throw function must throw; it cannot `return`.

Example

```rust
union ParseError {
    invalid(String, uint, uint)
}

fn parse_error(parser: MyParser, message: String) !ParseError $throw {
    throw .invalid(message, parser.location.line, parser.location.col)
}

fn parse() !ParseError {
    // ...
    if something : parse_error(p, "This should not happen")
    // ...
}
```

### Exit functions

Calling a function that's flagged with `$exit` tells the compiler that the function will exit the program. E.g. the `panic` function. This mechanic is used for certain null-checking or error-handling features. Every path through an exit function must end the program, by calling another exit function such as `exit` or `panic`, or by never leaving a loop.

`panic(msg)` prints the message followed by the file and line it was called from, relative to the root of the package, then exits the process with status 1. Runtime checks report the same way: an index out of bounds, a division by zero, or an error left unhandled by `!!` names the line in your code where it happened.

```
Empty array at src/main.valk:12
Unhandled error 'LookupError.missing' at src/main.valk:20
Index out of bounds at src/core/ByteBuffer.valk:85 in package valk
```

```rust
fn myexit() $exit {
    println("I QUIT")
    exit(0)
}
fn main() {
    let str : ?String = null
    // ... some code ...
    if !isset(str) {
        println("This should not happen")
        myexit()
    }
    // Now the compiler knows that `str` cannot be `null` at this point
}
```

### Closures

Closures are anonymous functions that can have variables bound to them from outside their scope.

You can create anonymous functions using the `fn` keyword. A function literal that captures no outside variables can also be used as a raw function pointer (`fnptr`).

A raw function pointer can convert to a closure with a compatible signature. Use `fn` for callbacks that accept both raw function pointers and closures.

Use `local fn(...)` for callbacks that do not escape the call (such as `Array.filter` or `Array.sort`). Any `fn` widens to `local fn`, and a closure passed to a `local fn` parameter keeps its captured values on the stack without allocating on the heap and may capture `local` borrows such as `local &[u8]` or `local mut &T`.

`object.method` binds the object as its receiver and requires a `fn` callback. It cannot convert to `fnptr`. `Type.method` leaves the receiver as the first argument and can be used as either kind of callback. An atomic callback can bind an atomic receiver.

Where the function type is known, such as an argument or a typed variable, a
literal can leave out its parameter types, return type, and error type. Short
single-expression closures can use `=>`:

```rust
let add: fn(int, int)(int) = fn(a, b) => a + b
let double = fn(x: int) => x * 2
```

Callback signatures do not implicitly convert argument or return values. Use a wrapper when a callback needs a value conversion or an added error declaration:

```rust
fn count() int { return 7 }

fn main() {
    let optional: fn()(?int) = fn() ?int { return count() }
    assert(optional() == 7)
}
```

The same applies to coroutine results: convert the value inside the coroutine, or after awaiting it.

```rust
fn main() {
    let prefix = "Hello"
    let greet = fn(name: String) {
        println(prefix + ", " + name)
    }
    greet("Sam")
}
```

A closure captures the current value of each outer variable when it is created; changing the variable afterwards does not change what the closure sees. Assigning to a captured variable inside the closure is an error. To share state, mutate an object the closure captures instead:

```rust
class Counter { count: int (0) }

fn main() {
    let counter = Counter{}
    let bump = fn() { counter.count++ }
    bump()
    bump()
    println(counter.count) // output: 2
}
```

### Method chains

A method that returns its receiver can be called again on the result. Inside a statement the
chain may run over several lines: a line that starts with `.name` continues the value before
it, since no statement can begin with one.

```rust
let query = db.select("id, name")
    .from("users")
    .where("age > ?", .{ 18 })
    // comments and blank lines between the parts are fine
    .limit(10)
```

This applies to the value of a `let`, an assignment, a `return`, a `throw`, a `defer` and an
expression on its own. Elsewhere — a match arm, the items of a literal, a condition — a leading
`.name` still names a member of the type that is expected there, so those are unaffected.

## Classes

```rust
class User {
    first_name: String
    last_name: String ("Doe")

    fn print_name() {
        println(this.first_name + " " + this.last_name)
    }

    static fn my_static_function() {
        println("Hello from my static function")
    }
}

fn main() {
    let u = User {
        first_name: "John"
    }
    // Field shorthand: when a variable has the same name as a field
    let first_name = "Jane"
    let u2 = User { first_name }
    // @undefined leaves omitted fields uninitialized (to be filled in before reading)
    let u3 = User { first_name: "Sam", @undefined }
    u.last_name += " The Great"
    u.print_name() // output: John Doe The Great
    User.my_static_function() // output: Hello from my static function
}
```

A getter is read like a property. A setter with the same name runs when
it is assigned, also for `+=` and the other compound operators:

```rust
class Temperature {
    celsius: float
    get fahrenheit: float { return this.celsius * 9.0 / 5.0 + 32.0 }
    set fahrenheit(value: float) { this.celsius = (value - 32.0) * 5.0 / 9.0 }
}

let t = Temperature { celsius: 0.0 }
t.fahrenheit = 212.0 // t.celsius is 100
t.fahrenheit -= 18.0 // t.celsius is 90
```

## Copy and clone

`copy x` makes a shallow copy: a new object holding the same values, so objects it refers to are shared with the original. `clone x` makes a deep copy: everything it refers to is copied too.

```rust
class Team {
    name: String
    members: Array[String] (.{})
}

let a = Team { name: "red" }
let b = copy a   // b.members is the same array as a.members
let c = clone a  // c.members is a new array
```

A class decides how it is copied by having a method named `copy` or `clone`, which takes no arguments and returns `SELF`; the collections do this, so `copy list` gives a new list with the same items. Without such a method the fields are copied one by one, which only works when every field is public: a class with fields marked `-` or `~` needs its own `copy` or `clone` method. `clone` also gives an ordinary copy of `atomic` data; `copy` of atomic data only works when the copy holds no references, or for a collection, whose copy is a plain collection of the same atomic items. `copy` and `clone` stay usable as names: they only copy when a name follows them.

## Interfaces

Interfaces define methods that different classes and structs can provide. Interface methods
end in `;`, or give a default body that types without their own version use,
and a class or struct lists its interfaces with `is`.

```rust
interface Named {
    get name: String;
}

interface Printable {
    fn text(prefix: String) String;
}

class User is Named, Printable {
    first_name: String

    get name: String {
        return this.first_name
    }

    fn text(prefix: String) String {
        return prefix + this.first_name
    }
}

fn print(value: Printable) {
    println(value.text("User: "))
}

interface Shape {
    fn area() float;
    fn describe() String {
        return "a shape of " + this.area()   // default: runs as a method of the class
    }
}
```

Both classes and structs can implement interfaces. Passing a struct to a constrained
generic (`[T is Printable]`) avoids boxing; converting a struct to an interface value
boxes it automatically. The compiler verifies that every method
has the same arguments, return type, getter or function form, and error type as
the interface declaration. A method that cannot fail may implement an interface
method that can; callers of the type then never handle an error, while callers
of the interface do.

Use `is` to check the concrete class or struct held by an interface value:

```rust
if printable is User {
    print("user")
}
```

`match` does the same and also hands you the value as its concrete type. An
interface can be implemented by types the match does not know, so a
`default` case is required:

```rust
fn write_fast(out: io.Writer, text: String) uint !io.IoError {
    match out {
        ByteBuffer as buf => {
            buf.write(text)    // no interface call, no error to handle
            return text.length
        }
        default => return out.write(text) !>
    }
}
```

That is how the standard library's `_into` functions work: `html.escape_into`,
`url.encode_into`, `json.encode_into`, `DateTime.format_into`,
`markdown.to_html_into`, `template.render_into`, `fs.read_into`, the
compression `gzip_into` / `gunzip_into` family and the crypto `hash_into` /
`hex_encode_into` family take an `io.Writer`, write straight into a
`ByteBuffer`, and hand any other writer the finished bytes. Each returns the
bytes written and throws when the writer fails; the plain form returns a `String`.

Where the output size is known up front there is also an `_in(buf)` form that
writes into a caller's `local mut &[u8]`, usually a stack array, and returns the
byte count: the float and integer text writers (`to_string_in`,
`to_scientific_string_in`, `to_base_in`), `crypto.hex_encode_in`,
`base64_encode_in`, `hash_in` and `sha256_hex_in`, `random_bytes_in`,
`DateTime.to_iso8601_in` and `format_in`, and `SocketAddress.to_string_in`.
The required size is a constant such as `FLOAT_TEXT_SIZE`, or a function of
the input such as `base64_encoded_size(n)`; a smaller buffer panics like an
index out of bounds, so the size is checked instead of trusted.

## Generics

With generics you can generate customized versions of a class or function.

```rust
// Generic class
class Data[T] {
    my_data: T
    fn getData() T {
        return this.my_data
    }
}
fn main() {
    let v1 = Data[uint]{ my_data: 10 }
    let v2 = Data[String]{ my_data: "hello" }
}
```

```rust
// Generic function
fn add[X, Y](v1: X, v2: Y) String {
    return v1 + v2
}
fn main() {
    let v1 = add[String, uint]("5", 10)
    // v1 = "510"
    let v2 = add[uint, uint](5, 10)
    // v2 = "15"
}
```

- Generic type names are usually a single upper-case letter such as `T`, but any identifier works
- Generic types can be modified: e.g. If `T` is `String`, then `?T` will become `?String`

The compiler can also infer a generic type from an argument by prefixing the type parameter with `$`:

```rust
fn combined_length(v1: $V1, v2: $V2) uint {
    #if V2.$is_nullable
    return v1.length
    #else
    return v1.length + v2.length
    #end
}
```

In other words, `fn myfunc[T](arg: T)` can be written as `fn myfunc(arg: $T)` when `T` should be inferred from `arg`.
After `$T` introduces `T`, later parameters and the return type use `T` as usual,
and `$T` may also sit inside a type: `?$T`, `&$T`, `&[$T]`, `local &$T`, `*$T` and
class arguments such as `Array[$T]` or `HashMap[$K, $V]` infer `T` through that
wrapper. A `?$T` parameter also takes a plain value. A nullable variable that was
just checked with `isset` infers its plain type, as it would pass to a plain parameter.
`&[$T]` infers `T` from anything that passes as a slice: an `Array[f32]` gives `f32`,
a `[int x 3]` gives `int`, and a `String` or `ByteBuffer` gives `u8`.

```rust
fn pair(a: $T, b: T) T { return a + b }
fn first(items: Array[$T]) T { return items.get(0) !! }
fn unwrap(value: ?$T) T { return value ?? panic("missing") }
```

Generic type parameters can carry `is` constraints referencing interfaces or built-in bounds (`$eq`, `$hash`, `$order`, `$integer`, `$float`, `$number`), combined with `+`. Constraints are checked at call and instantiation sites, and on `extend` blocks they limit the extension to matching instantiations:

```rust
fn write_text[W is io.Writer](out: W, text: String) uint !io.IoError {
    return out.write(text) !>
}

fn clamp[T is $number + $order](value: T, lo: T, hi: T) T {
    if value < lo : return lo
    if value > hi : return hi
    return value
}
```

## Modes

Use `mode` to wrap an existing class and change its behavior. A mode cannot add
properties and remains implicitly compatible with its base type in both
directions. When overloads or operator hooks accept both types, the exact static
type passed at the call site wins.

```rust
mode LowerCaseString for String {
    fn equals(cmp: LowerCaseString) bool $eq {
        return this.lower() == cmp.lower()
    }
    fn hash() uint {
        return this.lower().hash()
    }
}

fn main() {
    let a : String = "HELLO"
    let b : LowerCaseString = "HELLO"
    println(a == "hello") // False
    println(b == "hello") // True
}
```

`$add`, `$sub`, `$mul` and `$div` customize `+`, `-`, `*` and `/` (and `+=`, `-=`, `*=`, `/=`) for a class; the method takes the right-hand value and returns the result, and a class can have one per right-hand type. `$eq` customizes `==`. `$lt`, `$gt`, `$lte` and `$gte` order a class for `<`, `>`, `<=` and `>=`; one of them is enough, the others follow from it, and `arr.sort()` then works without a comparator. Objects without one compare only with `==`. Types used as `HashMap` keys must also have a `hash` method, which takes no arguments and returns `uint`, and equal values must produce the same hash. `Array.unique()` / `Array.remove_duplicates()` already honour `$eq`; without a `hash` method, a map would bucket by the built-in hash and break that invariant.

Generic specializations remain distinct and invariant even when their type
arguments are a compatible mode/base pair. For example, `Array[LowerCaseString]`
cannot be assigned to `Array[String]`, and `HashMap[LowerCaseString, V]` cannot
be assigned to `HashMap[String, V]`.

An enum's generated default is its first declared member. Assign another declared
member to change an enum value. Arithmetic produces the underlying numeric type;
increment, decrement, and compound assignment are not supported on enum variables.
An enum only compares with values of the same enum: `color == 0` or
`Color.red == Other.x` is a compile error; convert first with `color.to(int)`.
For an enum backed by a fixed array, `&EnumType` borrows one complete enum value;
use `borrowed[0]` to read or replace that value. Fields and elements of an inline
enum can be read, but cannot be modified or borrowed separately. Methods must
leave that storage unchanged and must not expose a writable alias. Copy to the
underlying type before modifying its fields or calling a mutating method.

Every enum knows the names of its items, and `extend` adds methods to it:

```rust
enum Color { red, green, blue }

extend Color {
    fn warm() bool { return this == .red }
    static fn favorite() Color { return .blue }
}

let c = Color.green
println(c)                          // green: `to(String)` and `%{c}` give the name
println(c.to(int))                  // 1
each Color.items() as item { }      // every item, in declaration order
let parsed = Color.from_name("blue") ! panic("unknown color")
```

`name()`, `items()` and `from_name()` exist for every enum whose items compare
with `==` (numbers, bools, text); `items()` for every enum. An enum of text
(`enum Word: String { ... }`) keeps giving its text for `to(String)`, and its
`name()` gives the item's name. The methods of the item type stay available.

## Traits

A trait is a set of methods that classes and structs can copy into their own
body with `use`. Traits can be generic.

```rust
trait Greeter {
    fn greet() String {
        return "Hello " + this.name
    }
}
trait Wrapper[T] {
    fn wrap(value: T) Array[T] {
        return Array[T]{ value }
    }
}

class Person {
    name: String
    use Greeter
    use Wrapper[String]
}

fn main() {
    let p = Person { name: "Ada" }
    println(p.greet())          // Hello Ada
    println(p.wrap("x").length) // 1
}
```

A method the class defines itself replaces the trait's method of the same name,
wherever the `use` is; the trait's other methods then call the class's version.
Two traits that define the same method need the class to define it.

## Finalizers

A class may define `_on_free()` to release raw or native resources when the GC
reclaims it. Its `this` value is borrowed and cannot be stored or captured, so
the object cannot be resurrected. A finalizer takes no arguments, returns
`void`, cannot throw errors, allocate GC-managed objects, recursively collect,
or call code with unknown allocation effects. `panic` remains allowed.

Finalization order is unspecified. A finalizer must not access other
GC-managed objects or acquire locks, and shared finalizers may run on any
collecting thread. Use an explicit operation such as `close()` for deterministic
or ordered cleanup.


## Weak references

A `Weak[T]` holds a non-owning reference to a garbage-collected object (`class` or `Array[T]`), useful for caches, interning tables, and observer lists. Holding a weak reference does not keep its target alive:

```rust
class Item {
    name: String
}

let item: ?Item = Item { name: "a" }
let weak = Weak[Item].new(item)

let hit = weak.get() // ?Item (returns the item while alive, or null once collected)
let ok = weak.is_alive
weak.clear()         // manually detach without affecting the target
```

Use `Weak[Item].empty()` (or `Weak[Item]{}`) for an empty weak reference. For weak references shared across threads, wrap an `atomic` target: `Weak[atomic Item]`.


## Globals

```rust
global my_global : uint          // Global (recommended)
shared my_shared_global : uint   // Global shared over all threads
global my_counter : uint (my_start + 1)   // Optional default value
```

Defaults run before `main`, each after the globals it reads (directly or through the functions it calls), whatever the declaration order; two defaults that read each other are a compile error.

A global without a default starts as zero, so it needs a type where zero is a valid value: numbers, `bool`, nullable types, raw pointers, and structs or fixed arrays made of those. A global of any other type, such as a class, `String` or a closure, needs a default.

A `shared` global is read as `atomic T`, so it follows the [data race](#data-races) rules: integers are atomic, objects are read-only views, and mutable state goes in a `Lock`. `@shared` is the unsafe form that reads as plain `T` and is not checked.

## Aliases

Three declarations give an existing thing a new name in the current scope. Add `$global` to make the name available in every namespace without a prefix.

```rust
use valk.fs

alias Path for fs.Path            // Another name for a class, function or namespace member
type Handler (fn(String)(bool))   // A name for a type expression
value MAX_ITEMS (64 * 4)          // A compile-time constant

fn main() {
    let dir: Path = "."
    let ok: Handler = fn(s: String) bool { return s.length > 0 }
    println(MAX_ITEMS) // 256
}
```

## Documentation comments

A `///` block directly above a declaration documents it. The text is markdown, and the blank line below shows that the block ends where the declaration begins.

```rust
/// Splits `text` at each occurrence of `sep`.
///
/// Empty fields are kept:
///
/// ```valk
/// "a,,b".split(",") == .{ "a", "", "b" }
/// ```
+ fn split(text: String, sep: String) Array[String] { ... }

/// How many requests the server handled so far.
+ global requests: uint (0)
```

Documentation reaches both readers and tools:

```sh
valk doc lib/ -o docs/api.md --markdown --no-private
valk doc lib/ -o api.json          # JSON, with a "description" per declaration
valk doc lib/ -o docs/api.md --markdown --full   # Whole blocks, not just summaries
```

In markdown the first paragraph of each block is shown as a comment above the signature, so the signature list stays readable; `--full` also prints the whole block under it.

To read one declaration in the terminal, name it instead of a directory:

```sh
valk doc http.Server.compress    # a member of the standard library
valk doc Array.sort              # core. may be left out
valk doc ./my-package Client     # a declaration of a package
```

The JSON lists every namespace's aliases, classes, functions, globals, error
types and enums, so tools can compare two versions of an API. The repository
does exactly that: `make test-api-compat` checks that the standard library is
still a superset of the last stable release recorded in
`tests/api-compat/baseline.json`, and reports every removed or changed
declaration. Only additions are allowed between stable releases; an intentional
exception is listed in `tests/api-compat/allowed-changes.txt`. After a stable
release, `make api-baseline STABLE=x.y.z` records the installed version as the
new baseline.

Editors show the same text on hover, under the signature.

## Tokens

### If Else

```rust
if a == b : ...code...     // Single line
if a == b { ...code... }
else if a == c { ... }
else { ... }
let c = a == b ? "true" : "false"  // inline
```

### Match

```rust
let size = match n {
    0 => "none"
    1, 2, 3 => "few"          // several patterns
    4 .. 6 => "some"           // a range: start .. count, so 4 to 9
    _ if n < 0 => "negative"   // any value, when the guard holds
    default => "many"
}
match shape {
    int as i if i > 100 => println("big")   // a guard after a pattern
    int, float => println("number")
    String as s => println(s)
}
```

When `match` produces a value, the result type is inferred from the arms or the
expected type (you can still write `match n : Type` when you want to specify it
explicitly).

A case may list several patterns separated by commas; it cannot bind a name with
`as` then. `if` after the patterns adds a guard: the case only matches when the
guard holds too, and a guarded case does not count toward covering every value.
A range works on integers, including characters (`'a' .. 26`), with numbers
known while compiling. Enum items, error codes and union types can be listed
the same way: `.red, .yellow =>`. See [Tagged unions](#tagged-unions) for
matching by type.

### While

```rust
let x = 0
while x++ < 5 {
    // 1 - 5
    if x == 1 : continue
    if x == 4 : break
    print(x)
}
// output: 2 3
```

A number after `break` or `continue` leaves that many loops, counting from
the innermost: `break 2` ends the loop around this one too, and `continue 2`
goes on with its next round.

```rust
each rows as row {
    each row as cell {
        if cell == target : break 2
    }
}
```

### Each

```rust
let m = Map[String]{};
m.set("a", "10")
m.set("b", "20")
m.set("c", "30")
each m as value, key {
    println(key + ":" + value)
}
// a:10 b:20 c:30
each m as v {
    println(v)
}
// 10 20 30
```

`each start .. count` walks `count` numbers from `start` on, the same numbers `arr[start .. count]`
takes as indexes. The numbers have the integer type of the bounds, and a second name gets the
position from 0.

```rust
each 0 .. 3 as i {
    println(i)
}
// 0 1 2
each 5 .. 3 as number, position {
    println(number + " at " + position)
}
// 5 at 0, 6 at 1, 7 at 2
each 0 .. 3 : print("x") // Without names: xxx
```

`skip n` starts after the first `n` items; the index still counts from the start.

```rust
each Array[int]{ 1, 2, 3, 4 } skip 2 as v, i : print("%v@%i ") // 3@2 4@3
```

A class of your own works with `each` when it has `_each_next(index: uint) T !IterError`, which
returns the item at `index` or throws `.end`:

```rust
class Countdown {
    from: uint
    fn _each_next(index: uint) uint !IterError {
        if index >= this.from : throw .end
        return this.from - index
    }
}
each Countdown { from: 3 } as n : print(n) // 321
```

## Null-checking

Before using a nullable value such as `?String`, check that it is not `null`.

```rust
fn print(msg: ?String) {
    println(msg) // Compile error
    // Instead we do:
    // Option 1
    if isset(msg) : println(msg)
    // Option 2 (msg != null and msg == null narrow the same way)
    if msg != null : println(msg)
    // Option 3
    println(msg ?? "alternative-msg")
    // Option 4
    println(msg ?? return)
    // Option 5
    if !isset(msg) : return
    println(msg)
}
```

`??` binds tighter than comparisons, `&&`, `||` and `? :`: `a ?? 0 == b` is `(a ?? 0) == b`.

`?.` reads through a value that may be null: `user?.address?.city` is null when
`user` or its `address` is, and a null ends the rest of the chain, so steps that
cannot be null use a plain `.`. The result is nullable, which combines with
`??`. A call without a result, like `user?.save()`, is skipped when the
value is null. Values cannot be changed through `?.`.

```rust
let city = user?.address?.city ?? "unknown"
let length = user?.name.length // ?uint
user?.save()
```

A ternary whose branch starts with `.name` needs a space after the `?`:
`dark ? .black : .white`.

## Files

API for [valk.fs](api.md#fs)

Use `valk.fs` for file-system operations. `fs.read(path)` returns a whole
file as a `String`, `fs.write(path, content, append)` takes any bytes,
`fs.write_atomic(path, content)` writes via a sibling temporary file and atomic
rename, and `fs.read_into(path, writer)` / `fs.write_from(path, reader)` stream
a file without holding it in memory. `fs.Watcher` watches files or directories
for create, modify, rename, and remove events (`add`, `remove`, `next`, `close`):

```rust
use valk.fs
use valk.io

let text = fs.read("config.json") ! panic("Cannot read config")
fs.write("log.txt", "started\n", true) ! panic("Cannot append to log")
fs.read_into("big.bin", io.stdout()) ! panic("Cannot copy file")
```

`fs.stat(path)` returns a `FileInfo` with `size` in bytes, `kind` (`file`,
`directory`, or `other`), `permissions`, and `modified_time` in Unix nanoseconds.
It follows symlinks and reports an error if the target cannot be read.
Permissions use Unix mode bits; on Windows they reflect the read-only attribute
(`0c444` or `0c666`, plus `0c111` for directories), not ACL permissions.
`fs.set_modified_time(path, unix_ns)` changes the modification time, and
`fs.read_link(path)` returns the target a symlink points to.

`fs.read_dir(path)` reads one entry name at a time, without collecting the entire
directory. It skips `.` and `..`, does not recurse, and returns names in no
guaranteed order. `next()` returns null at the end and propagates read errors.
The iterator closes automatically at the end; close it when stopping early:

```rust
let entries = fs.read_dir("assets") ! panic("open directory")
defer entries.close() ! panic("close directory")
while true {
    let name = entries.next() ! panic("read directory")
    if !isset(name) : break
    println(name)
}
```

Use `fs.files_in()` when you want an array of paths or recursive listing, and
`fs.glob("src/**/*.valk")` for the paths that match a pattern (`*`, `?`, `[a-z]`
and `**` for any number of directories), sorted.

`fs.create_dir_all(path)` creates a directory with its missing parents, like
`mkdir -p`. `fs.create_temp_dir()` and `fs.create_temp_file(prefix, ".json")`
make a new directory or empty file with a unique name in `fs.temp_dir()` and
return its path; delete it when you are done.

`OpenOptions.write` defaults to null, which disables writing. Choose
`fs.WriteMode.preserve` to overwrite bytes without clearing the file,
`fs.WriteMode.truncate` to clear it on open, or `fs.WriteMode.append` to write at
the end even after seeking. `read` defaults to true; `create` allows creating a
missing file, and `exclusive` with `create` rejects an existing file.

Streams share the `io.Reader`, `io.Writer`, `io.Seeker` and `io.Closer` interfaces
from [valk.io](api.md#io). `fs.FileStream` implements all four, `net.TcpConnection` is a
reader, writer and closer, `ByteReader`
reads from a `String`, `ByteBuffer` or `&[u8]`, and a `ByteBuffer` is a
writer that collects everything written to it. `io.copy` moves everything from a reader
into a writer:

```rust
let file = fs.stream("out.txt", fs.OpenOptions { read: false, write: fs.WriteMode.truncate, create: true }) ! panic("open")
io.copy("hello".reader(), file) ! panic("copy")
file.close() ! panic("close")
```

For floating-point text, use `write_f64_ascii_shortest` for the shortest
round-trip representation, `write_f64_ascii` with an explicit number
of decimal places, or `write_f64_ascii_scientific` for the exponent form
with a fixed number of mantissa digits (`1.234567e6`). The `String`
counterparts are `to_shortest_string`, `to_string(decimals)` and
`to_scientific_string(decimals)`, each with an `_into(writer)` form that
builds the text on the stack and an `_in(buf)` form that writes into a
caller's `local mut &[u8]` of at least `FLOAT_TEXT_SIZE` bytes and returns
the count. Set `trim_zeros` to `true` to remove trailing fractional
zeros, and pass `force_exponent` as `true` to always use the exponent form
(`1e19` instead of `10000000000000000000`), which keeps whole values that are
too large for an integer readable as floats. `write_f64_le` and `write_f64_be`
write binary bytes.

```rust
let buffer = ByteBuffer.new()
buffer.write_f64_ascii_shortest(1.5) // 1.5
buffer.write(" ")
buffer.write_f64_ascii(1.5, 3) // 1.500
```

The process' standard streams are available as `io.stdin()` (a reader),
`io.stdout()` and `io.stderr()` (writers). Their reads and writes block:

```rust
// Save everything piped into the program
io.copy(io.stdin(), file) ! panic("copy")
io.stderr().write("done\n") ! panic("write")
```

`io.LineReader` reads any reader line by line. `read_line()` returns the next
line without its `\n` or `\r\n` and null once the input is exhausted,
`read_until(delimiter)` splits on any byte, and `lines()` collects what remains.
`read_line_into(writer)` and `read_until_into(delimiter, writer)` do the same
without allocating a `String`:

```rust
let input = io.LineReader.new(io.stdin())
while true {
    let line = input.read_line() ! panic("read")
    if !isset(line) : break
    println(line)
}
```

For general stream I/O, `io.write_all` writes an entire slice across short writes,
`io.read_exact` fills a buffer completely or throws `.closed`, and `io.copy_n`
copies at most `limit` bytes. `io.BufReader` and `io.BufWriter` buffer reads and
writes (call `flush()` on a `BufWriter` when done), `io.LimitReader` caps a
reader, `io.MultiWriter` fans writes out to several writers, and `io.discard()`
returns a writer that ignores everything written to it.

Environment variables are read with `core.getenv(name)`, and changed for the
process and its children with `core.setenv(name, value)` and `core.unsetenv(name)`.
`core.env_vars()` returns all of them as a map.

About the machine and the process: `core.cpu_thread_count()` (logical CPUs),
`core.cpu_core_count()` (physical cores), `core.memory_limit()` (RAM or the container's limit),
`core.process_id()` and `core.hostname()`.

### File locks

`fs.lock(path)` takes an advisory lock on a file, creating it when missing,
and returns a `FileLock` that `unlock` (or collection) releases. A lock is
exclusive unless `exclusive` is false, in which case it is shared: shared
locks coexist and keep exclusive ones out. `fs.lock(path, true, 500)` gives
up with `timeout` after half a second, and `fs.try_lock(path)` returns `null`
instead of waiting. Waiting polls rather than blocking, so the other
coroutines on the thread keep running. The locks only affect other lock
callers, and other programs using `flock` or `LockFileEx`, never plain reads
and writes.

```rust
let held = fs.lock("build.lock") ! panic("Could not lock")
// ... work no other process may do at the same time ...
held.unlock() ! panic("Could not unlock")
```

## Paths

Valk offers a `Path` mode for `String` which can be initialized by either `type hints` or using `fs.path("path")`

```rust
use valk.fs

fn main() {
    let path : fs.Path = "."
    path = path.add("folder1").add("folder2/").add("/file") // Adding parts to a path without worrying about double slashes
    println(path) // ./folder1/folder2/file
    path = path.resolve()
    println(path) // /var/www/folder1/folder2/file
    path = path + ".txt"
    println(path) // /var/www/folder1/folder2/file.txt
    path = path.pop()
    println(path) // /var/www/folder1/folder2
}
```

`fs.relative(path, base)` gives the way from one directory to a path:
`fs.relative("/a/b/c", "/a/d")` is `../b/c`.

## URLs

API for [valk.url](api.md#url)

`url.parse` splits a URL into its parts, which stay percent-encoded; `to_string`
puts them back together. `resolve` reads a link against the page it was found on,
the way a browser does, and the query helpers encode and decode `a=1&b=2`:

```rust
use valk.url

let page = url.parse("https://example.com/docs/guide/intro.html")
let logo = page.resolve("../img/logo.png") // https://example.com/docs/img/logo.png
page.query = url.build_query(Map[String]{ "q" => "a b" })
println(page) // https://example.com/docs/guide/intro.html?q=a%20b
let params = url.parse_query("q=a%20b&page=2") // q => "a b", page => "2"
```

`url.encode` and `url.decode` convert single values, and `parse_query_grouped`
keeps every value of a repeated key.

## JSON

API for [valk.json](api.md#json)

```rust
use valk.json

let document = json.decode("{\"name\":\"Alice\",\"age\":30}") ! panic("Invalid JSON")
let name = document.get_string("name") ! panic("Missing name")
let age = document["age"].int
document = document.set_bool("active", true)
println(json.encode(document))
```

A number without a fraction or exponent is an `int`; one beyond the `int` range becomes the
nearest `float`, as in JavaScript. `json.decode_to` into a `u64` field reads such a number exactly.
A whole float is written with its `.0` (`2.0`), so it reads back as a float. Reading an
integer (`.int`, `get_int`, `decode_to` into an `int` field) accepts a whole float: `3.0` gives
`3`, while `3.5` is not an integer.

`json.decode` and `json.decode_to` take a `String` or bytes (`&[u8]`), such as a
`ByteBuffer`, a stack array or the `body` of an `http.RequestView`.

Objects use string keys and arrays use integer indexes. The same operations work for either:

```rust
let first_name_str = document["names"][0].string // Fast lookup
let first_name_str = document.get("names").get(0).string // Same but longer
// Get offsets and it must exist
let first_name = document["names"].get_required(0) ! panic("Missing item")
// Get offsets while also making sure the type matches
let first_name_str = document["names"].get_string(0) ! panic("Missing item or is not a string")
// Explicit
let list = document.get_required("names") ! panic("Missing names list")
let name = list.get_required(0) ! panic("Missing item")
let name_str = name.string_value() ! panic("Json value must be a string")
```

`json.read` and `json.Document` parse into an arena-backed `json.View` with the same limits,
errors, lookups, and editing methods (`set`, `append`, `prepend`, `remove`, `swap`,
`reverse_range`) as `json.Value`. A `json.Document` can be reused across parses to avoid
per-document allocations:

```rust
let data = json.read(text) ! panic("Invalid JSON")
let first_name = data["names"][0].string
each data["names"] as name { println(name.string) }
each data["settings"] as setting, key { println(key.string + ": " + setting.string) }

let doc = json.Document.new()
let root = doc.parse(body) ! panic("Invalid JSON")
root.set_string("status", "ok")
let out = doc.encode()
```

Which one to use:

* `json.decode_to[T]` when you know the shape of the data.
* `json.Document` / `json.read` for fast parsing, editing, and re-encoding of dynamic or large documents.
* `json.decode` when you want standalone `json.Value` trees (`Map`, `Array`, `String`) that outlive a document or are built across functions.

All duplicate member names appear in `each` over a view, while lookups see the last one.

`json.from(value)` converts any value to a json.Value.
`value.to_type[T]()` converts json.Value back to a Valk type and returns an
error when the document does not match that type. Every field of `T` must be
present unless it is nullable or declares an explicit default `(value)`.

```rust
class User {
    name: String
    age: int
}

// Json string -> json.Value
let json_user = json.decode("{\"name\":\"Alice\",\"age\":30}") ! panic("Invalid json")
// json.Value -> User
let user = json_user.to_type[User]() ! panic("Incompatible")
// User -> json.Value
let json_usr = json.from(user)
// json.Value -> json string
let json_string = json_usr.encode()
```

A `DateTime` is written as its ISO 8601 text and read back from one; a `HashSet`
or `Deque` is an array, and a `HashMap` with integer keys is an object whose
member names are the numbers.

You can also decode directly to a type using `json.decode_to[T](text)`

```rust
class User {
    name: String
    age: int
}

let user = json.decode_to[User]("{\"name\":\"Alice\",\"age\":30}") ! panic("Invalid user")
```

You can attach compile-time metadata tags to class or struct properties with `$tag(...)` or the shorthand `` `...` ``, and read them in `#loop properties` / `#loop object` via `prop.$has_tag("key")` and `prop.$tag("key", "fallback")`. `valk.json` supports `json` (rename or `"-"` to skip) and `omitempty`:

```rust
class User {
    id: int `json: "user_id"`
    secret: String ("") `json: "-"`
    bio: ?String (null) $tag(omitempty)
}
```

## DateTime

API for [valk.time](api.md#time)

`time.DateTime` represents UTC dates from year 1 through 9999 with microsecond
precision. Constructor components are optional: those before the first given one
default to the current time, those after it to their minimum, so
`DateTime.new(2024, 1, 1)` is midnight and `DateTime.new()` is now. Constructors and changes throw a `LookupError` (`.range`) when the result is not
a valid date or falls outside the supported range.

```rust
use valk.time

// Init
let now = time.DateTime.now()
let datetime = time.DateTime.new(2026, 8, 8, 19, 7, 6, 123_456) ! panic("Invalid date")
let from_str = time.DateTime.from_format(text, "Y-m-d H:i:s.u") ! panic("Invalid date")

// Change
let changed = datetime.add_days(1) ! datetime // Returns a new DateTime
datetime.modify_add_hours(2) _                 // Modifies the existing object

// Format to string
let text = datetime.format("Y-m-d H:i:s.u")
println(datetime.to_iso8601())
println(datetime) // Defaults to to_iso8601 string
```

`with_*` and `add_*` methods return a new object. Methods starting with
`modify_` update the existing object.

Format tokens follow PHP's `date()`: `Y`/`y` (year), `m`/`n` (month with and
without a leading zero), `M`/`F` (`Jan`/`January`), `d`/`j` (day), `D`/`l`
(`Mon`/`Monday`), `N` (weekday 1-7), `H`/`G` (24-hour), `h`/`g` (12-hour),
`A`/`a` (`AM`/`am`), `i` (minute), `s` (second), `v` (milliseconds), `u`
(microseconds), `O`/`P` (offset `+0100`/`+01:00`), `T` (zone abbreviation) and
`U` (Unix seconds). Put a `\` before a letter to write it as is:
`format("Y-m-d\\TH:i")`. `from_format` reads the same tokens back, and
`from_iso8601` also takes a date alone (`2024-03-05`, midnight UTC).

A `time.Duration` is a length of time in microseconds. Subtracting two
`DateTime` values gives one, and `add` and `subtract` move a date by one:

```rust
let took = finished - started               // Duration
println(took)                               // 1h30m
let deadline = started.add(time.Duration.of_hours(2)) ! panic("Invalid date")
if took > time.Duration.of_minutes(45) { }
time.sleep(time.Duration.of_ms(250))
```

## Time zones

`time.zone` loads a zone from the IANA time zone database by name. A `DateTime`
made with `in_zone`, `now_in_zone` or `new_in_zone` shows its instant as wall-clock time
in that zone; the same instant still compares equal in any zone. Windows has no
zone database of its own, so the standard library carries a copy for it.

```rust
use valk.time

let amsterdam = time.zone("Europe/Amsterdam") ! panic("Unknown zone")
let meeting = time.DateTime.new_in_zone(amsterdam, 2026, 3, 30, 9) ! panic("Invalid date")
println(meeting)                             // 2026-03-30T09:00:00+02:00
println(meeting.in_utc() ! meeting)         // 2026-03-30T07:00:00Z
println(meeting.zone_abbreviation())         // CEST

let here = time.DateTime.now_in_zone(time.local_zone())
let parsed = time.DateTime.from_iso8601("2026-03-30T09:00:00+02:00") ! panic("Invalid date")
```

`add_days`, `add_months` and `with_*` keep the wall-clock time across daylight
saving changes; `add_hours` and smaller units count elapsed time. `time.local_zone()`
follows the `TZ` environment variable, then the system settings, and
`time.fixed_zone(3600)` gives a zone with a constant offset.

## Logging

API for [valk.log](api.md#log)

The `log` functions write one line per record to standard error, as readable
text or as JSON. Fields keep their type in JSON output. The settings apply to
every thread, and records of several threads never mix.

```rust
use valk.log

log.info("server started", .{ "port" => 8080, "host" => host })
// 2026-03-30T07:00:00.250Z INFO  server started port=8080 host=example.com

log.set_level(log.Level.debug)
log.set_format(log.Format.json)
log.to_file("app.log") ! panic("Cannot open the log file")

let request = log.with(.{ "request" => id })
request.warn("slow query", .{ "ms" => 1250 })
// {"time":"...","level":"warn","msg":"slow query","request":"r-17","ms":1250}
```

`log.Logger.new(writer)` makes a logger that writes to any `io.Writer`, and
`log.parse_level(text)` reads a level name, for example from an environment
variable.

## Random numbers

API for [valk.random](api.md#random)

`valk.random` makes fast pseudo-random numbers with one generator per thread,
seeded from the operating system:

```rust
use valk.random

let roll = random.between(1, 6)   // 1 to 6, both included
let index = random.below(10)      // 0 to 9
let f = random.fraction()         // 0 up to but not including 1
if random.chance(0.25) { }        // true one time in four
items.shuffle()
```

For numbers that repeat from run to run, seed the thread's generator with
`random.seed(42)` or make your own with `random.Rng.new(42)`, which has the same
methods; `items.shuffle(rng)` takes one too. These numbers are predictable to
someone who sees enough of them, so use `crypto.random_bytes`, `uint.random()`
or `String.random` for keys and tokens.

## Processes

API for [Process](api.md#core)

`core.exec` runs a command line through the shell and returns the exit code and
output. When arguments come from outside, start the program with `Process`
instead: each argument reaches it as it is, with no shell and no quoting.

```rust
use valk.core

let code, out = core.exec("ls -l | wc -l")

// Run to the end and collect the output
let result = core.Process.output("git", .{ "log", "-1" }, cwd: "repo") ! panic("git failed to start")
println(result.code)
println(result.stdout)
println(result.stderr)

// Start it and keep control
let vars = core.env_vars()
vars.set("PORT", "8081")
let worker = core.Process.start("./worker", env: vars) ! panic("worker failed to start")
println(worker.id())
worker.signal(.terminate) ! {}
let status = worker.wait(timeout_ms: 5000) ! -1

// Pipe data through a program
let sorter = core.Process.start("sort", stdin: .pipe, stdout: .pipe) ! panic("sort failed to start")
sorter.stdin.write("b\na\n") ! {}
sorter.stdin.close() ! {}
println(sorter.stdout.read_all() ! "") // a, b
```

Each standard stream is `.inherit` (the default), `.pipe` or `.discard`, and
`Process.output` takes an `input` for the child's stdin. `env` replaces the
child's environment. Waiting for a child and using its pipes only pauses the
current coroutine, so a server on the same thread keeps running. `wait` with a
timeout throws `timeout`, `signal` sends a `valk.signal` signal (on Windows
only `.terminate`) and `stop` kills the child.

## Coroutines

Coroutines let multiple functions make progress on one thread.

```rust
let request_1 = co http.request("GET", "http://some-website/api/endpoint1")
let request_2 = co http.request("GET", "http://some-website/api/endpoint2")
let response_1 = await request_1 ! http.Response.empty(400)
let response_2 = await request_2 ! http.Response.empty(400)
```

Use `co` to start a coroutine and `await` to wait for its result.
An error's payload fields reach the `await` with its code.
An error thrown by a coroutine reaches the `await`; a coroutine that is never
awaited drops its error silently. A handler written after `await task` handles
the await, including when the task is a direct call: write
`await (task ! alt)` to handle the task expression instead.

```rust
fn hi() { println("Hello") }
fn main() {
    let task = co hi()
    await task
}
```

Every coroutine runs on its own 1 MB stack; `main` gets 8 MB. Exhausting it, for example with very deep recursion, ends the program with a `Stack overflow` panic; keep large buffers on the heap.


## Threads

API for [valk.thread](api.md#thread)

`thread.start(fn)` runs a closure on a new OS thread and returns a `Thread` to
`await`; `Thread[T].start` does the same for a closure that returns a value. A
`ThreadGroup[T]` starts several workers and returns their results as each one
finishes:

```rust
use valk.thread

let numbers = Array[int]{ 1, 2, 3 }
let group = thread.ThreadGroup[int].new()
each numbers as number {
    group.start(fn() int { return number * number }) ! panic("Could not start a worker")
}
let total = 0
while group.has_pending() {
    let index, result = group.await_next() ! break
    total += result
}
println(total) // 14
```

`thread.parallel_for(count, fn(i: uint) { ... })` calls the closure for every
index below `count`, spread over one thread per CPU (or the number given as the
third argument), and returns when all calls are done:

```rust
let squares: atomic Array[uint] = Array[uint]{ 0 x 100 }
thread.parallel_for(squares.length, fn(i: uint) { squares[i] = i * i })
```

A closure that runs on another thread is an `atomic fn`: it may capture numbers
and `atomic` values, so an object or string it needs is published first, as in
`let name: atomic String = "Ada" + "!"`. See [Data races](#data-races) for the
rules and `Lock[T]` for mutable state.

Use `on_thread_exit(fn() { ... })` to register cleanup callbacks that run in LIFO order when the current thread exits, and `on_exit(fn() { ... })` for process-wide cleanup hooks that run in LIFO order when `main` returns or `exit(code)` is called.

## Channels and cancellation

API for [valk.sync](api.md#sync)

A `Channel` moves values between coroutines, on one thread or across threads.
`send` waits while a bounded channel is full, `recv` waits for a value, and
both take an optional timeout and cancellation token. Closing a channel lets
receivers drain what is queued and then fail with `closed`; `each` receives
until then. Class values must be `atomic` to travel: a value passed to `send`
becomes atomic as a copy, so the original stays usable and later changes to it
are not sent.

```rust
use valk.sync
use valk.thread

class Job {
    id: uint
}

fn main() {
    let jobs: sync.Channel[atomic Job] = sync.Channel[atomic Job].new(16) ! panic("init")
    let results: sync.Channel[uint] = sync.Channel[uint].new() ! panic("init")

    let worker = thread.start(fn() {
        each jobs as job {
            results.send(job.id * 2) ! break
        }
    }) ! panic("thread")

    jobs.send(Job { id: 1 }) ! panic("closed")
    jobs.send(Job { id: 2 }) ! panic("closed")
    jobs.close()
    let total = (results.recv(1000) ! 0) + (results.recv(1000) ! 0)
    worker.await()
    println(total) // 6
}
```

`try_send` and `try_recv` never wait and fail with `full` or `empty`.

`new()` makes an unbounded channel and `new(n)` one that holds `n` values.
`new(0)` makes a rendezvous channel: `send` waits until a receiver took the
value, and `try_send` only succeeds while a receiver is waiting.

A `CancelToken` is a shared flag with waiters. `cancel()` wakes every
`wait()`, cancels every token made with `child()`, and runs the callbacks
given to `on_cancel`. `cancel_after(ms)` cancels from a timer on the calling
thread. A blocked `send` or `recv` given the token ends with `cancelled`:

```rust
let stop: sync.CancelToken = sync.CancelToken.new() ! panic("init")
stop.cancel_after(500)
let value = queue.recv(0, stop) ! {
    if E == .cancelled : println("gave up")
    return
}
```

A token also reaches socket I/O. `TcpConnection.set_cancel(token)` interrupts a
read or write that is blocked when the token is cancelled, and every later
one; they throw the `cancelled` I/O error. The registration is dropped by
`close()`, so close the connection before the token outlives it:

```rust
let con = listener.accept(3000) ! return
con.set_cancel(stop)
let buffer = [u8]{ 0 x 1024 }
let bytes = con.read(buffer) ! {
    if E == .cancelled : println("cancelled")
    con.close() ! {}
    return
}
```

`sync.select` waits on several channels at once and returns the index of one
that has a value or was closed; take the value with `try_recv`. `sync.after(ms)`
gives a channel that receives once, for a deadline, and `sync.ticker(ms)` one that
receives every interval until `stop()`:

```rust
let tick = sync.ticker(1000) ! panic("init")
while true {
    let ready = sync.select(.{ jobs, quit, tick.channel }) ! break
    if ready == 0 : handle(jobs.try_recv() ! continue)
    if ready == 1 : break
    if ready == 2 : report(tick.channel.try_recv() ! continue)
}
tick.stop()
```

A `WaitGroup` waits until a number of tasks are done: `add(1)` before starting
one, `done()` when it finishes and `wait()` for all of them. A `Semaphore` limits
how many tasks run at once: `acquire()` takes one of its permits, waiting while
none is free, and `release()` gives it back. `sync.RwLock[T]` (`read`, `write`, `get`, `set`)
and `sync.RwMutex` provide reader-writer synchronization where multiple readers can
proceed concurrently while writers take exclusive access. `sync.Once` runs an
initializer at most once (`call`), `sync.Lazy[T]` lazily computes and caches a shared
value (`get`), `sync.Barrier` synchronizes a fixed number of participants across
rounds (`wait`), and `sync.Cond` parks waiters on a `core.Mutex` until `signal` or
`broadcast`.

### Shared maps

`sync.ConcurrentMap[K, V]` is a map that threads change at the same time. Its keys
are spread over shards with a lock each, so threads working on different keys rarely
wait for each other, unlike one `Lock[HashMap[K, V]]`. Keys and values are numbers,
bools, strings or `atomic` objects.

```rust
use valk.sync

let hits: sync.ConcurrentMap[String, uint] = sync.ConcurrentMap[String, uint].new() !!
hits.add("home", 1)                     // counters start at 0
hits.set("about", 10)
let home = hits.get("home") ?? 0        // null when the key is missing
hits.update("about", fn(old: ?uint) uint { return (old ?? 0) * 2 })
each hits.snapshot() as count, page { } // a copy of every entry
```

## Signals

API for [valk.signal](api.md#signal)

`valk.signal` delivers SIGINT, SIGTERM and the other process signals without
running anything in signal context: the handler writes the number to a pipe
and a dispatcher thread does the work. A signal can cancel tokens, run
callbacks, or wake a coroutine waiting for it. `cancel_on_shutdown` watches
the signals a service gets when it is asked to stop, which together with
`Server.shutdown` gives a graceful stop on Ctrl-C or `kill`:

```rust
use valk.signal
use valk.sync
use valk.http

fn main() {
    let stop: sync.CancelToken = sync.CancelToken.new() ! panic("init")
    signal.cancel_on_shutdown(stop) ! panic("signals")

    let server = http.Server.new("127.0.0.1", 8080, handler)
    let running = co server.start()
    stop.wait()
    server.shutdown()
    await running ! panic("server failed")
}
```

`wait(sig, timeout_ms)` blocks the current coroutine until the signal
arrives, `ignore` and `restore` set the OS disposition, and `raise` sends a
signal to the process itself. `hangup`, `quit`, `user1` and `user2` throw
`unsupported` on Windows, where only `interrupt` and `terminate` exist.

## Access types

Declarations without a marker are available throughout their package and
private outside it. Use `-` to keep a declaration in its source file, `~` to
make it read-only outside that source, and `+` to make it public everywhere.

Markers containing `~` are only allowed on properties and globals. Other
declarations use no marker, `-`, `-+`, or `+`.

Combined markers widen as code gets closer to the declaration. They use `-`,
`~`, `+` in that order:

- `~+` is public in its namespace and read-only elsewhere.
- `-~` is read-only in its namespace and private elsewhere.
- `-+` is public in its namespace and private elsewhere.
- `-~+` is public in its namespace, read-only in its package, and private
  outside the package.

```rust
fn helper() {}       // Available in this package
- fn internal() {}   // Available only in this source file
-+ fn ns_helper() {} // Available only in this namespace
+ fn public_api() {} // Available everywhere

class Config {
    value: int         // Available in this package
    - secret: String   // Available only in this source file
    ~ version: String  // Read-only outside this source file
    ~+ state: uint     // Read-only outside this namespace
    + name: String     // Available everywhere
}
```

`-` is source-private rather than class-private: other code in the same file
can still access the declaration.

Hooks (`$add`, `$eq`, `$to`, `$offset`, ..., and the `hash`, `copy` and `clone` methods) follow the same markers
as regular functions when they are called: `x + y` and
`HashMap[K, V]{}.set(k, v)` check the access of `$add` and `hash`/`$eq`.
Generic library code performs those calls from its own package, so a hook that
a generic container uses must be reachable from it — mark such hooks `+`.

`alias`, `type`, `value` and `group` declarations honor their marker, so a
`- value` or `- group` stays inside its source file and a `- type` alias cannot
be named from another file. Unlike the other declarations, their unmarked form
is reachable from every package; the generated `ext` enum bindings rely on
that.

An interface implementation must be at least as accessible as the requirement
it satisfies: a `- fn` cannot implement a `fn` requirement, because calls
through the interface would reach it anyway.

A declaration that reaches outside its source file cannot name a file-private
type in its signature, because callers would receive a value whose type they
cannot name. A `- class` may still sit behind a wider declaration: a private
class implementing a public interface is fine, its methods are called through
the interface.

Low-level code can place `@ignore_access` in a scope to bypass access checks.

## Value scopes

With value scopes `{ ... }`, we can execute statements and yield a value using `<-` (while `return` still returns from the enclosing function). Use `<--` to yield from an outer value scope across a nested block or error handler.

```rust
let a = 5
let b = {
    println("Add 10")
    <- a + 10
}
println(b) // 15
```

This is useful in error and null handlers when you want to run code and yield an alternative value:

```rust
let a = might_error() ! {
    Mylogger.log("might_error() returned an error, this should not happen!")
    <- 0
}
```

## Compile macros

Compile macros select code using compiler definitions or type metadata. Built-in definitions include `OS`, `ARCH`, and `TEST`; additional values can be supplied with `--def`.

Source expressions `__PATH__`, `__FILE__`, `__DIR__`, and `__LINE__` expand to the current source path, the path relative to its package source directory, the current source directory, and the one-based source line. They are also recognized by `is_defined`.

```rust
fn main() {
    #if OS == "linux"
    println("Linux")
    #elif OS == "macos"
    println("macOS")
    #else
    println("Not macOS or Linux")
    #end

    #if T.$is_pointer
    println("Type is a pointer")
    #end
    #if T.$is_gc
    println("Type is a garbage collected type")
    #end
}
```

## Atomics

We can do atomic operations on integers and floats by placing our operation inside an `atomic()` token. This also works on number properties of `atomic` data.

```rust
// {value-before-updating} = atomic( {variable} {op} {value} )
let v = 5
let a = atomic(v + 2)
println(a) // 5
println(v) // 7
```

Use `atomic_load`, `atomic_store`, and `atomic_cas(target, expected, desired)` for atomic reads, writes, and compare-and-swap on integers, booleans, and raw pointers:

```rust
let state: uint = 0
let swapped = atomic_cas(state, 0, 1) // true, state is now 1
```

## Testing

To test a project, pass `--test` with the build command. Test declarations are omitted from ordinary builds; in a test build, the generated entry point runs them instead of `main`. Use `assert` inside a test to record its results. Every executed `assert` counts towards the test summary, so keep them out of long loops: accumulate the result in a variable and assert once after the loop.

```rust
test "My test" {
    let a = 10
    assert(a > 5)
    assert("this" == "that")
}
```

Regular `test` declarations run concurrently. After every regular test has finished, `synctest` declarations run sequentially:

```rust
test "Can run concurrently" {
    // This may overlap with other regular tests.
}

synctest "Requires isolation" {
    // No other test is running while this test executes.
    // Use this for tests that modify globals, collect garbage, or depend on
    // other process-wide state.
}
```

All regular tests run before any `synctest`, regardless of their declaration order. Synctests then run one at a time in their declaration order. A test that needs to verify concurrency can still create and await its own coroutines.

```sh
valk build src/*.valk --test --run
```

Or we can put our tests in a different directory.

```sh
valk build src/*.valk ./my-tests/*.valk --test --run
```

Use `--filter` to compile only tests whose names contain a string:

```sh
valk build ./src ./tests --test --filter "database" --run
```

A built test binary takes the same option, so a different selection needs no rebuild:
`./tests-bin --filter "database"`.

A failed comparison shows both sides, and the summary lists the failed tests:

```
#1 [code] assert(user.name == "Ada")
#1 [left] "ada"
#1 [right] "Ada"
#1 [file] tests/users.valk:12
```

## Benchmarking

Write benchmarks with `bench "name" { ... }` blocks alongside `test` blocks. Every `bench` block has an implicit `b: core.Bencher` parameter:

```rust
bench "simple sum" {
    b.keep(sum_up(100))
}

bench "hash payload" {
    let data = "hello world"
    b.set_bytes(data.bytes)
    while b.loop() {
        b.keep(data.hash())
    }
}
```

Use `valk bench ./src` (which builds with `--bench --release --run`) or `valk build ./src --bench --release --run`. Pass `--filter "name"` to select benchmarks, and runtime flags after `--` such as `--bench-time 500` (ms per benchmark) or `--bench-iters 10000` (fixed iteration count).

## Code coverage

Pass `--coverage` when building tests or executables to instrument user-package source lines and functions and print a coverage summary on exit:

```sh
valk build ./src ./tests --test --coverage --run
```

Pass `--coverage-uncovered` (or `VALK_COVERAGE_SHOW=1`) to list uncovered line ranges per file, and `--coverage-out coverage.lcov` (or `VALK_COVERAGE_FILE=coverage.lcov`) to write an LCOV report for tools such as `genhtml` or editor plugins.

## Debugging

Build with `-d` or `--debug` to debug a program:

```sh
valk build ./src -d -o app
```

A panic then prints the stack trace: every call that led to it, with its file and line. A
crash, such as a segmentation fault or a stack overflow, prints the trace too.

```
Unhandled error 'LookupError.missing' at src/main.valk:5
Stack trace:
  at Box.pick (src/main.valk:5)
  at main.load (src/main.valk:14)
  at main.main (src/main.valk:20)
```

The executable also carries debug info (DWARF, and a `.pdb` file on Windows), so gdb, lldb and
Visual Studio show the functions, the source lines, the arguments and the local variables.

A debug build keeps its local variables in memory, where a debugger can read them. It is
slower, its stack frames are larger (a coroutine gets 4 MiB of stack instead of 1 MiB), and an
object can stay alive a little longer before it is collected.

For production builds that still need symbolicated panic stack traces and source line tables
without disabling optimizations or increasing coroutine stack sizes, pass `--stack-traces`:

```sh
valk build ./src --release --stack-traces -o app
```

`--stack-traces` keeps full optimizations and 1 MiB coroutine stacks, emits lightweight line
tables for profilers and debuggers, and prints stack traces on panics and crashes.

## HTTP

API for [valk.http](api.md#http)

### HTTP Client

With `valk.http` you can send HTTP requests or download files from a URL.

```rust
// The common methods have their own functions
let res = http.get("http://some-website/api/endpoint") ! panic("Request failed")
let created = http.post("http://some-website/api/items", json.encode(item)) ! panic("Request failed")

// Any method through `request`
let res = http.request("GET", "http://some-website/api/endpoint") ! panic("Request failed")

// Send GET request with data
let data = Map[String]{ "key1" => "val1" }
let res = http.request("GET", "http://some-website/api/endpoint", http.Options{ query_data: data }) ! panic("Request failed")

// Send POST request with data
let json_data = json.from(Map[String]{ "key1" => "val1" })
let res = http.request("POST", "http://some-website/api/endpoint", http.Options{ body: json.encode(json_data) }) ! panic("Request failed")

// Download file
http.download(url, to_path) ! panic("Failed to download file") // also for a 4xx/5xx status

// Stream the response body into any io.Writer instead of keeping it in memory
let out = fs.stream(to_path, fs.OpenOptions { read: false, write: fs.WriteMode.truncate, create: true }) ! panic("Failed to open file")
http.request("GET", url, http.Options{ output: out }) ! panic("Request failed")
out.close() ! panic("Failed to close file")
```

Header names are case-insensitive. `get` returns the first value or a lookup
error; `get_all` returns all values in order (an empty array when absent).
`set` replaces all values for a name, while `append` adds a separate field.
Iteration yields each value and name, including repeated fields.

```rust
let headers = http.Headers { "Accept" => "application/json" }
headers.append("X-Tag", "first")
headers.append("X-Tag", "second")
let res = http.request("GET", url, http.Options { headers: headers }) ! panic("Request failed")
let cookies = res.headers.get_all("Set-Cookie")
```

Each `http.get` or `http.request` opens a connection of its own. An
`http.Client` keeps connections open between requests to the same host, which
saves the connection and TLS setup, and keeps the cookies servers set (also on
redirects) in `client.cookies`, sending them back to matching URLs:

```rust
let client = http.Client.new()
client.post("https://example.com/login", body) ! panic("Login failed")
let page = client.get("https://example.com/account") ! panic("Request failed") // with the session cookie
client.close()
```

Set `client.http2 = true` on a client or `http.Options { http2: true }` on a request to use HTTP/2. Over HTTPS this negotiates HTTP/2 via ALPN with automatic fallback to HTTP/1.1, and over plain `http://` it uses cleartext HTTP/2 (`h2c`), multiplexing concurrent requests over a shared connection.

The client asks for gzip and decompresses the body unless
`Options.decompress` is off. Credentials in the URL (`https://user:pass@host/`)
or `options.basic_auth(user, pass)` send an `Authorization: Basic` header, and
`Options.host` sends another `Host` than the URL's. Requests go through the
proxy in `HTTPS_PROXY` / `HTTP_PROXY` (minus the hosts in `NO_PROXY`), or the one
in `Options.proxy`, such as `"http://user:pass@proxy:3128"`; `""` connects
directly. `http.Multipart` builds a file upload:

```rust
let form = http.Multipart.new()
form.add_field("title", "Holiday")
form.add_file("photo", "beach.jpg", fs.read("beach.jpg") ! panic("read"), "image/jpeg")
let options = http.Options {}
form.apply(options)
let res = http.request("POST", "https://example.com/upload", options) ! panic("Upload failed")
```

### HTTP Server

```rust
use valk.http

fn handler(req: http.Request) http.Response {
    return http.Response.html("Hello world!")
}

fn main() {
    let s = http.Server.new("127.0.0.1", 9000, handler)
    s.show_info = true
    s.start() ! { println("Failed to start http server"); return }
}
```

A handler gets the parsed request: `method`, `path`, `query_string` and
`peer_address` as fields, `header(name)` and `query_param(name)` for individual
fields, and `headers()`, `query()`, `form()`, `json()` and `files()` which parse
on first use (`form()` throws `FormParseError` and `json()` throws
`json.ParseError` on invalid bodies). Responses come from `Response.text`,
`html`, `json`, `json_of` (encodes any value), `redirect`, `file`, `stream`,
`empty` and the general `Response.new(body, code, content_type)`.

`s.add_static_dir("/static", "public")` serves the files in `public` under `/static`
before a request reaches the handler (use `"/"` or `""` for the root). Pass an optional
third argument such as `"index.html"` to serve an index file for directory paths (default
`null`, leaving directories to the handler). Files (also `Response.file`) carry an `ETag`
and `Last-Modified`, answer 304 when the browser's copy is current, and serve a `Range`
of bytes for resumed downloads and video.

Cookies are read from the request by name and set on the response:

```rust
fn handler(req: http.Request) http.Response {
    let session = req.cookie("session") ! ""
    let res = http.Response.html("Hello world!")
    let cookie = http.Cookie.new("session", new_id)
    cookie.max_age = 3600
    res.set_cookie(cookie)
    return res
}
```

`req.cookies()` gives them all as a map. A new `Cookie` is `Secure`, `HttpOnly`
and `SameSite=Lax` with path `/`, so the one you forget about is the safe one;
turn `secure` off while developing over plain HTTP. `expires` takes a
`time.DateTime`, `max_age` seconds, and `res.clear_cookie(name)` deletes one at
the browser. A client reads what a server set with `response.cookies()`, and an
`http.Client` keeps them between requests.

`add_middleware` wraps the handler for logging, authentication or headers: a
middleware gets the request and `next`, and answers by itself or through `next`.
Middleware added first runs first:

```rust
s.add_middleware(fn(req: http.Request, next: atomic fn(http.Request)(http.Response)) http.Response {
    let start = time.mono_ms()
    let res = next(req)
    log.info(req.method + " " + req.path + " " + res.status + " " + (time.mono_ms() - start) + "ms")
    return res
})
```

`http.Router[T]` maps a method and path pattern to a value such as a handler.
`@name` matches one part and `*` the rest; `route.param(path, name)` and
`route.params(path)` return them decoded. When a path has routes for other
methods only, `allowed_methods` gives them for a 405 answer:

```rust
let router = http.Router[fn(http.Request)(http.Response)].new()
router.add("GET", "/users/@id", show_user)
router.add("GET", "/files/*", serve_file)
let route = router.find(req.method, req.path) ! {
    let allowed = router.allowed_methods(req.path)
    if allowed.length == 0 : return http.Response.empty(404)
    return http.Response.empty(405, http.Headers { "Allow" => allowed.join(", ") })
}
let id = route.param(req.path, "id") ! ""
```

`Response.stream(reader)` without a size sends the body as it is read, for
live output of unknown length. `Response.events(channel)` sends Server-Sent
Events: each value sent into the channel reaches the browser's `EventSource`
right away, and closing the channel ends the stream:

```rust
fn handler(req: http.Request) http.Response {
    let channel: sync.Channel[String] = sync.Channel[String].new() !!
    co send_updates(channel) // calls channel.send(...) and finally channel.close()
    return http.Response.events(channel)
}
```

`s.compress = true` sends text, HTML, CSS, JavaScript, JSON, XML and SVG
responses of 1 KiB and more (files up to 1 MiB) gzip-compressed to clients that
accept it.

`start` runs until shutdown. Use `co` to keep doing other work:

```rust
let running = co s.start()
// Other work...
s.request_shutdown(5000)
await running ! { println("HTTP server failed") }
```

`start` takes a worker thread count and defaults to the number of CPU threads.
`request_shutdown(5000)` allows up to five seconds for current requests to finish.

A direct handler skips the `Request` and `Response` objects: it reads the
request through a `&http.RequestView` without copying it and answers through an
`http.ResponseWriter`. `Server.new`, `handle` and `http.serve` take either kind
of handler:

```rust
fn handler(req: &http.RequestView, res: http.ResponseWriter) {
    if !req.path.equals("/hello") {
        res.send_status(404)
        return
    }
    let name = req.query_param("name") ! "world"
    res.send("Hello " + name + "!", 200, "text/html")
}

fn main() {
    http.serve("127.0.0.1", 9000, handler) ! panic("Failed to start http server")
}
```

`method`, `path`, `query_string` and `body` are byte views (`local &[u8]`) of
the data the server received. `header(name)`, `query_param(name)` and
`cookie(name)` return a `String`; `header_view`, `query_param_view` and
`cookie_view` return a view of the value as it was sent. `headers()`,
`query()`, `cookies()`, `form()`, `json()` and `files()` work as on a
`Request`, and `json.decode(req.body)` decodes straight from the view.

A `RequestView` is a [local struct](#local-structs), so it cannot be kept after
the handler returns: copy a view with `to_string()`, or the whole request with
`req.to_request()`. The writer answers with `send`, `send_status`, `send_file`,
`send_stream` or `send_response(response)` for a ready `Response`; only the
first call counts, and a handler that sends nothing gives a 400. `send` also
takes `headers` and `trailers`; trailers go out over HTTP/2 and HTTP/3. A router
takes the views as they are: `router.find(req.method, req.path)`, then
`route.param(req.path, name)` or `route.param_view(req.path, name)` for the
part as it was sent. Middleware does not run for a direct handler.

`add_listener(host, port)` serves the same handler on one more address or port,
with its own `tls`, `http2` and `http3` settings:

```rust
let secure = s.add_listener("0.0.0.0", 443)
secure.tls("certificate.pem", "private-key.pem") !!
secure.http2 = true
```

HTTP/2 support is experimental and opt-in. Configure TLS before starting:

```rust
s.tls("certificate.pem", "private-key.pem") !!
s.http2 = true
s.start() !!
```

HTTP/2 uses the same request and direct handlers, with HTTP/1.1 fallback over
TLS (or cleartext `h2c` prior knowledge when `tls` is not set).

A server can also ask its clients for a certificate (mutual TLS). A client without a valid
one then cannot connect, and a handler reads who the client is from the request:

```rust
s.tls("certificate.pem", "private-key.pem") !!
s.tls_client_ca("clients-ca.pem") !!

fn handler(req: http.Request) http.Response {
    return http.Response.text("Hello " + (req.client_subject ?? "anonymous")) // CN=alice,O=Example
}
```

The client side sends its certificate with `client_certificate_file` and
`client_key_file` in `http.Options`.

HTTP/1.0 clients are served as well: a `Host` header is not required, the
connection closes after the response unless the request says
`Connection: keep-alive`, and responses always carry a `Content-Length`. A
1.0 request with a `Transfer-Encoding` header is rejected with 400, since
transfer codings do not exist in that version. Higher `HTTP/1.x` minor
versions are handled as 1.1. A `Connection: close` on an HTTP/1.1 request
ends the connection after that response; anything pipelined behind it is
not served.

### WebSockets

A handler turns a request into a WebSocket connection with
`WebSocket.upgrade(req, handler)`: the server sends the `101` response and then
runs the handler on the connection, which closes when the handler returns. A
request that is not a WebSocket upgrade gets a `400` instead. Direct handlers use
`res.send_websocket(req, handler)`. `read` returns whole text or binary messages
and answers pings by itself; `write` sends a text message, `write_binary` a
binary one, and `close` runs the closing handshake:

```rust
use valk.http

fn handler(req: http.Request) http.Response {
    if req.path == "/chat" {
        return http.WebSocket.upgrade(req, fn(ws: http.WebSocket) {
            while true {
                let msg = ws.read() ! break // `closed` once the client is gone
                ws.write("echo: " + msg.data) ! break
            }
        })
    }
    return http.Response.html("<script>new WebSocket('ws://' + location.host + '/chat')</script>")
}
```

`WebSocket.connect(url, options)` is the client side, for `ws://` and `wss://`
URLs; the `http.Options` supply extra headers, the TLS settings and the
timeouts:

```rust
let ws = http.WebSocket.connect("ws://127.0.0.1:9000/chat") ! panic("Could not connect")
ws.write("hello") ! panic("Send failed")
let reply = ws.read() ! panic("Read failed")
println(reply.data)
ws.close() ! {}
```

A `read` and a `write` may run on different coroutines, so one coroutine can
wait for messages while another pushes. After a close from either side `read`
and `write` throw `closed` and `close_code` / `close_reason` say why; a
dropped connection reports 1006. `max_message_size` (16 MB by default) bounds a
message, and `set_timeouts` / `set_cancel` work as on a `TcpConnection`.
Protocol violations by the peer close the connection with 1002 or 1007 and
throw `protocol`. `Server.request_shutdown` interrupts open WebSockets. Not
available over HTTP/2.

`WebSocket.upgrade_events(req, on_message, on_open, on_close)` takes callbacks
instead of a handler that loops over `read`, so a connection that waits for a
message holds no coroutine; use it for many mostly idle connections. Each
message runs `on_message` with the socket and a `&http.WebSocketMessageView`,
whose `data` is a view that is only valid during the call (`to_message()`
copies it). Direct handlers use `res.send_websocket_events(req, on_message)`:

```rust
return http.WebSocket.upgrade_events(req, fn(ws: http.WebSocket, msg: &http.WebSocketMessageView) {
    ws.write(msg.data) ! {}
})
```

Messages can be compressed with permessage-deflate (RFC 7692). The client
offers it by default; a server accepts it when `server.websocket_compression = true`
or per endpoint with `WebSocket.upgrade(req, handler, true)`. Compression saves
bandwidth but costs CPU per message, so it is off on the server by default. Turn
the client's offer off with `http.Options { websocket_compression: false }`.
Messages are compressed at level 6 from 256 bytes; smaller ones go out as they
are. `server.websocket_compression_level` / `websocket_compression_min_size`
change that for a server, and the `http.Options` fields of the same names for
a client (level 1 is the fastest, 9 the smallest, 0 sends nothing compressed).

A server picks a subprotocol with `protocol:`; it is sent back when the client
offered it (in `Sec-WebSocket-Protocol`), and `ws.protocol` tells both sides
what was agreed. `headers:` adds response fields such as cookies:

```rust
return http.WebSocket.upgrade(req, handler, protocol: "chat.v2", headers: http.Headers { "Set-Cookie" => "session=1" })
res.send_websocket(req, handler, protocol: "chat.v2") // the same for direct handlers
```

To send one message to many connections, prepare it once with
`WebSocketFrame.text(data)` or `WebSocketFrame.binary(data)` and send it with
`ws.write_frame(frame)`. The frame is built once and compressed at most once per
compression setting, and it can be shared between threads:

```rust
let frame = http.WebSocketFrame.text("{\"type\":\"update\"}")
each sockets as ws : ws.write_frame(frame) ! continue
```

When several frames wait for one connection, `ws.write_frames(frames)` sends
them in order with one system call instead of one per frame.

On Linux and macOS, writes without TLS do not wait for a slow peer: what its
socket cannot take right away is queued and sent in the background, and writes
made meanwhile go out after it.
Only once 4 MB are queued does a write wait. When a queued write fails, the
connection closes and later calls throw `closed`.

## Sockets

API for [valk.net](api.md#net)

TCP servers and clients, Unix domain sockets (`net.unix_server`, `net.unix_client`),
and UDP sockets. Hosts can be names, IPv4
addresses or IPv6 addresses (`"::1"`, or `"[::1]"` as written in a URL);
a name that resolves to both uses IPv4. A server bound to `"::"` also
accepts IPv4 clients where the system allows it. `net.IpAddr` and `net.Cidr`
parse, classify, and match IPv4/IPv6 addresses and prefixes without DNS lookups,
and `net.dns_lookup` (`lookup_txt`, `lookup_mx`, `lookup_srv`, `lookup_cname`)
queries DNS records directly.

Example

```rust
use valk.net

// Server
fn server() {
    let sock = net.tcp_server("127.0.0.1", 8000) ! panic("Failed to open socket")
    let buffer = [u8]{ 0 x 1000 }
    while true {
        let con = sock.accept() ! {
            println("# Failed to accept connection")
            continue;
        }
        // Handle connection (normally you do this on a separate coroutine so you can keep accepting new connections)
        while true {
            let bytes = con.read(buffer) ! {
                if E == .closed : break // Connection closed
                println("# Server failed to read from connection")
                break
            }
            println("# Server received: " + buffer.view(0, bytes).to_string())
            con.write("PONG") ! {
                println("# Server failed to send data")
                break
            }
        }
    }
}

// Client
fn main() {
    // Start our server in the background
    co server()
    // Open client
    let con = net.tcp_client("127.0.0.1", 8000) ! panic("Failed to open socket")
    // Send
    con.write("PING") ! panic("Client failed to send data")
    // Recv
    let buffer = [u8]{ 0 x 1000 }
    let bytes = con.read(buffer) ! panic("Client failed to read from connection")
    println("# Client received: " + buffer.view(0, bytes).to_string())
    con.close() ! panic("Failed to close connection")
}
```

`write` sends all of its data. `write_many` sends several buffers in order with
one system call where it can, such as a header and a body that were not joined:

```rust
con.write_many(.{ header, body }) ! panic("Failed to send")
```

UDP example

```rust
use valk.net

fn main() {
    let server = net.udp_server("127.0.0.1", 8001) ! panic("Failed to bind")
    let client = net.udp_client("127.0.0.1", 8001) ! panic("Failed to open socket")

    client.write("PING") ! panic("Failed to send")

    let buffer = [u8]{ 0 x 1500 }
    let bytes, from = server.recv_from(buffer) ! panic("Failed to receive")
    println("# Server received " + buffer.view(0, bytes).to_string() + " from " + from.to_string())
    server.send_to("PONG", from) ! panic("Failed to send")

    let reply = client.read(buffer) ! panic("Failed to receive")
    println("# Client received " + buffer.view(0, reply).to_string())
}
```

A `UdpServer` has no connections to accept: each `recv_from` returns one
datagram and its sender, and `send_to` replies to that sender. A `UdpClient`
talks to one server, so it has plain `write` and `read` instead and serves as
an `io.Reader` / `io.Writer`. Both time out after `read_timeout_ms` /
`write_timeout_ms` (5000 by default), report `closed` when closed from another
coroutine, and take a `sync.CancelToken` through `set_cancel`. Port 0 lets the
system pick a port; `local_address()` returns it. `SocketAddress.resolve(host,
port)` looks a name up; `parse` only accepts numeric addresses.

The constructors take the same arguments as their TCP twins, plus:

- `udp_client(host, port, timeout_ms, local_host, local_port)` and
  `tcp_client(...)` bind their own end when a protocol needs a fixed source
  port or a specific interface; 0 and `""` let the system choose.
- `udp_server(host, port, timeout_ms, reuse_address)` lets several sockets
  bind one port, which multicast receivers and per-thread servers need.

Socket options are methods: `set_broadcast`, `set_ttl`, `set_receive_buffer`
and `set_send_buffer` on every UDP socket and (the buffers) on a
`TcpConnection`; `set_multicast_ttl`, `set_multicast_loopback` and
`set_multicast_interface_v4` / `_v6` on both UDP sockets; and
`join_multicast_v4` / `_v6` with their `leave_` twins on a `UdpServer`:

```rust
let group = net.udp_server("0.0.0.0", 5353, 5000, true) ! panic("bind")
group.join_multicast_v4("224.0.0.251") ! panic("join")

let sender = net.udp_client("224.0.0.251", 5353) ! panic("open")
sender.set_multicast_ttl(1) ! panic("ttl")
sender.write("hello group") ! panic("send")
```

## Templates

`valk.template` is a small runtime template engine.

Example template:

```html
<html>
    <head></head>
    <body>
        @include("header.html")

        <h1>{{ title }}</h1>

        @each(articles as art)
        <h2>{{ art.title }}</h2>
        <p>{! art.content !}</p>
        @end
    </body>
</html>
```

How to render:

```rust
use valk.template
//
class Article {
    title: String
    content: String
}
class PageData {
    title: String
    articles: Array[Article]
}
//
fn main() {
    // Embed templates at compile time and register them by relative path.
    let views = template.Engine.new()
    views.set_many(#embed_dir("views"))
    // Template data
    let data = PageData {
        title: "Hello world"
        articles: Array[Article]{
            Article {
                title: "Article 1"
                content: "Some content"
            }
        }
    }
    // Render the template
    let result = views.render("example.html", data) ! panic("Template error: %{E.message}")

    println(result)
}
```

Template engine tokens:

```
@if(...) @elif(...) @else @end        // Conditions: ==, !=, <, <=, >, >=, &&, ||, !, ( )
{{ count + 1 }}                       // Arithmetic: + - * / % and a leading -
@each(... as val) @end                // Loop over an array or map
@each(... as val, key) @end           // With key
@each(... as val, key, index) @end    // With key & index
@each(...) ... @empty ... @end        // @empty renders when the list is empty
@set(name = expr)                     // A variable for the rest of the block
{{ }}   // Print an HTML-escaped value (or use the configured escape function)
{! !}   // Print a raw value without escaping
{{ value | upper | truncate(20) }}   // Filters, applied left to right
{# a comment #}
@include("...")          // Include a template registered with `set`/`set_many`
@include("...", expr)    // The same, with `expr` as the partial's data instead of the caller's
@extend("layout.html") @block("name") ... @end   // Fill the blocks of a layout
@yield("name")           // Where a layout prints a block
@isset(x) @len(x)        // In expressions: whether a value exists, and its length
```

Variables are the fields or keys of the data, with `.` and `[index]` to go
deeper; a name that does not exist is an error, so use `@isset` when it may be
missing. Literals are `"text"`, numbers, `true`, `false` and `null`.
Arithmetic works on numbers: two integers give an integer unless a division
does not come out even, and `+` with text joins the text. Filters bind tighter
than arithmetic, so `a + b | round` rounds `b`.

A directive that stands alone on its line, such as an `@if` or `@end` with
only indentation around it, disappears together with its line, so control
flow does not leave blank lines in the output. Write `\@if` or `\{{` for
text that must stay literal, and note that an `@word` without a `(` after it,
such as `@unsafe` in prose, is plain text.

The built-in filters are `upper`, `lower`, `capitalize`, `trim`, `length`,
`default(x)`, `join(sep)`, `first`, `last`, `reverse`, `round(decimals)`,
`fixed(decimals)` (text with exactly that many decimals, 2 by default: `12.50`),
`truncate(n, suffix)`, `replace(from, to)`, `json`, `escape`, `urlencode`
and `keys`. `views.set_filter(name, fn)` registers your own; the function
receives the value and the evaluated arguments as `json.Value` and returns
the value to continue with, and it is an ordinary closure that may capture
what it needs:

```rust
views.set_filter("money", fn(value: json.Value, args: Array[json.Value]) json.Value {
    return json.from("$" + value.float.to_string(2))
})
// {{ price | money }}
```

An engine is a plain object: nothing in it is shared between threads. A
server that renders on several worker threads gives each thread its own
engine through a `global`, since every thread runs the global initializers:

```rust
global views: template.Engine (load_views())

fn load_views() template.Engine {
    let engine = template.Engine.new()
    engine.set_many(#embed_dir("views"))
    return engine
}

fn handler(req: http.Request) http.Response {
    return http.Response.html(views.render("index.html", data) ! "render failed")
}
```

Templates are not tied to HTML: `{{ }}` output goes through the engine's
`escape`, which is HTML escaping by default. Set `views.escape = null` for
plain text, or your own function for another format; it gets the value's
bytes and the output writer, so nothing is allocated per value:

```rust
views.escape = fn(input: local &[u8], out: io.Writer) uint !io.IoError {
    return out.write(input.to_string().replace("'", "''")) !>
}
```

`RenderOptions.escape` is the same type and applies when options are passed
to a render: HTML by default, `null` for none, so an engine with an escape of
its own passes it along, `RenderOptions { escape: views.escape, max_depth: 2 }`.

A template is compiled the first time it renders and kept until it is
registered again.

Note: `valk.template` works at runtime and therefore cannot detect incorrect template syntax at compile time.

## Crypto

Supported utilities include Argon2id, bcrypt, BLAKE2b, Base64, MD5, SHA-1,
SHA-256, SHA-384, SHA-512, SHA3-256, SHA3-512, HMAC, PBKDF2, HKDF, secure
random values, `zero_bytes`, authenticated encryption (AES-GCM,
ChaCha20-Poly1305), key exchange (X25519, ECDH) and signatures (Ed25519, ECDSA,
RSA).

```rust
use valk.crypto

let hash = crypto.Blake2b.hash_hex("test") ! panic("Failed to hash")
let hex = crypto.sha512_hex("test")
```

The hash functions share the `Hasher` interface: `update` feeds input in
pieces and `finish` writes the digest. `crypto.hash` and `crypto.hash_hex`
take a `HashAlgorithm` and do it in one call; `hex_encode` and `hex_decode`
convert raw digests:

```rust
use valk.crypto

let sha = crypto.hasher(crypto.HashAlgorithm.sha256)
sha.update("ab")
sha.update("c")
let digest: [u8 x 32] = @undefined // or [u8]{ 0 x sha.digest_size() } on the heap
sha.finish(&digest)
println(crypto.hex_encode(&digest)) // same as crypto.sha256_hex("abc")
```

`Hmac` signs and verifies messages with any of those hashes. Compare MACs
and tokens with `verify` or `constant_time_equals`, never with `==`:

```rust
use valk.crypto

let signature = crypto.Hmac.sign_hex(payload, crypto.HashAlgorithm.sha256, "secret")
if !crypto.Hmac.verify(payload, received, crypto.HashAlgorithm.sha256, "secret") {
    println("bad signature")
}
```

`pbkdf2` turns a password into a key of any length, and `hkdf` derives keys
from material that already has entropy, such as a shared secret:

```rust
use valk.crypto

let key = crypto.pbkdf2(password, crypto.HashAlgorithm.sha256, salt, 600000, 32) ! panic("bad input")
let session = crypto.hkdf(secret, crypto.HashAlgorithm.sha256, "", "session v1", 32) ! panic("bad input")
```

Password hashing/verify example:

```rust
use valk.crypto

fn main() {
    let password = "test"
    let hash = crypto.bcrypt_hash(password) ! panic("Failed to hash password")
    if crypto.bcrypt_verify("test", hash) {
        println("👍")
    } else {
        println("❌")
    }
}
```

`seal` encrypts with AES-256-GCM under a 32-byte key and a random nonce, and
`unseal` decrypts and rejects anything that was altered. `encrypt` and
`decrypt` take the cipher and the nonce yourself:

```rust
use valk.crypto

let key = crypto.random_bytes(32)
let sealed = crypto.seal("user=17", key) ! panic("Bad key")
let text = crypto.unseal(sealed, key) ! panic("Altered or wrong key")
```

`PrivateKey` signs and `PublicKey` verifies, with Ed25519, ECDSA or RSA keys.
Keys are generated, or read from PEM, DER or JSON Web Key text:

```rust
use valk.crypto

let key = crypto.PrivateKey.generate_ed25519() ! panic("Failed")
let signature = key.sign(message, crypto.SignatureAlgorithm.ed25519) ! panic("Failed")

let public = crypto.PublicKey.from_pem(pem) ! panic("Not a public key")
if !public.verify(message, signature, crypto.SignatureAlgorithm.rsa_pkcs1_sha256) {
    println("bad signature")
}
```

## Compression

API for [valk.compress](api.md#compress)

DEFLATE, zlib, gzip and Zstandard (zstd) compression, plus the CRC-32 and
Adler-32 checksums. zlib is DEFLATE with a small header and an Adler-32 trailer
(what HTTP calls `deflate`); gzip adds a header and a CRC-32 trailer (`.gz`
files, HTTP `gzip`); zstd (`zstd` / `unzstd`) is a modern, fast format with an
XXH64 checksum (`.zst` files, HTTP `zstd`).

```rust
use valk.compress

fn main() {
    let text = "hello hello hello hello"
    let packed = compress.gzip(text)          // also: deflate(), zlib(), zstd()
    let unpacked = compress.gunzip(packed) ! panic("Corrupt data") // inflate(), unzlib(), unzstd()
    println(unpacked == text)

    let zpacked = compress.zstd(text)
    let zunpacked = compress.unzstd(zpacked) ! panic("Corrupt data")
    println(zunpacked == text)

    let crc = compress.crc32("123456789")      // 0xcbf43926
    let adler = compress.adler32("Wikipedia")  // 0x11e60398
}
```

Levels run from 0 (store only) to 9; the default is 6 for DEFLATE/zlib/gzip and
3 for zstd. Decompression takes an optional `max_size` to bound the output of
untrusted data. `_into` variants (`gzip_into`, `zstd_into`, `unzstd_into`, ...)
write directly to an `io.Writer`. Streams of any size for DEFLATE/zlib/gzip go
through `Compressor` (an `io.Writer`) and `Decompressor` (an `io.Reader`):

```rust
use valk.compress
use valk.fs
use valk.io

fn main() {
    let file = fs.stream("log.txt.gz", fs.OpenOptions { read: false, write: fs.WriteMode.truncate, create: true }) ! panic("Cannot open")
    let writer = compress.Compressor.new(file, compress.Format.gzip)
    writer.write("first line\n") ! panic("Write failed")
    writer.close() ! panic("Write failed") // writes the last block and the trailer
    file.close() ! panic("Close failed")

    let input = fs.stream("log.txt.gz") ! panic("Cannot open")
    let reader = compress.Decompressor.new(input, compress.Format.gzip)
    let text = io.read_all(reader) ! panic("Corrupt data")
}
```

## Embed

With `#embed` & `#embed_dir` you can embed files/assets into your code as strings at compile time. All paths are relative to your `valk.json` config.

```rust
fn main() {
    let content = #embed("views/page1.html")
    println(content)
    let files = #embed_dir("views")
    each files as content, filename {
        println(filename)
    }
    // Example output:
    // page1.html
    // sub-dir/page2.html
    // sub-dir/page3.html
}
```

Note: `#embed_dir` is recursive. Also try to put an embed in a separate function if you need it in multiple places. Embedding the same file in multiple places is a waste of spaces and results in a larger binary size.

## Namespaces

Each directory in a project represents a namespace. Create a `valk.json` file
at the project root; source code goes in `./src` by default.

```
./valk.json
./src
  | main.valk
  > ./ns1
    | MyClass.valk
  > ./ns2
    | MyOtherClass.valk
```

```rust
// main.valk
use ns1
use ns2

fn main() {
    let a = ns1.MyClass {}
    let b = ns2.MyOtherClass {}
}
```

```sh
valk build ./src -o ./myprogram
```

A dependency alias names a directory. Two dependencies that share an alias but
resolve to different directories are different packages: their types, interface
adapters and allocator pools stay separate. A dependency alias that also names
a local namespace is rejected, because `use` would refer to the dependency and
leave the local namespace unreachable; rename one of them.

Use `--lint` to check every source in a package without requiring `main` or
producing an executable:

```sh
valk build ./src --lint
```

A build parses and checks every function of your own package, but of a
dependency only the functions the program reaches, plus what the analysis of
a caller needs. To check all of a dependency as part of your build, for
example while working on it, set `"parse": "all"` on its entry; the same key
under `"valk"` does it for the standard library:

```json
{
    "dependencies": {
        "mysql": { "src": "./mysql", "parse": "all" }
    },
    "valk": { "parse": "all" }
}
```

`"used"` is the default. Errors in unreached dependency code are otherwise
only reported by that dependency's own `--lint`. `valk build --parse-all`
parses everything regardless of these settings, for one build that has to
check all code, such as after a compiler upgrade.

A package names the oldest valk it works with under `require`:

```json
{
    "require": { "valk": { "min": "0.7.7" } }
}
```

A build with an older compiler warns and still builds; when it fails, the
warning is shown with the error. `vman` does not install such a package unless
you pass `--ignore-min`.

A package can ship compiled libraries in `libs/<target>/`, or name directories
of them under `"targets": { "<target>": { "link-dirs": [...] } }`. Such
libraries are linked only when the entry that names the dependency has
`"libs": true`, so a package cannot add binaries to your executable without
you opting in; otherwise the build stops and says so. `vman install <pkg>
--libs` writes the entry for you.

```json
{
    "dependencies": {
        "openssl": { "src": "github.com/valk-lang/openssl-win-x64", "version": "3.5.x", "libs": true }
    }
}
```

The linker searches directories in this order: `-L` flags, the system
directories when building for the machine itself, the project's own
`libs/<target>`, dependencies in `valk.json` order followed by their own
dependencies, and last the libraries bundled with valk. A dependency can
therefore replace a bundled library, such as OpenSSL, by shipping it.

## Unsafe

Although Valk aims to be safe, it still supports low-level operations when needed. Unsafe features include:

- Calling a function with a `ptr` argument
- Offset access on unbounded pointers

Tokens that start with `@`, such as `@ptrv`, `@ref`, and `@cast`, do not by
themselves require an unsafe scope. `@ref(x)` is the address of `x`: a `*T`
when `x` is a `T`, just as `&x` is a `&T`. Both use the type `x` was declared
with, so a `?T` variable gives `*?T` and `&?T`, also after `isset(x)`. A
`*T` converts to `ptr` and `*[T]`. A `ptr` becomes a `*T` only under `@unsafe`,
since a `*T` can be written through. For any other type, use `.@cast`:

```rust
let n : u32 = 7
let bytes = @ref(n).@cast(*[u8 x 4])
```

Use `@unsafe(expr)`, `@unsafe { ... }`, or `@unsafe : ...` to allow these features in a scope:

```rust
fn first(data: *[u8]) u8 {
    return @unsafe(data[0])
}
```

A function marked `@unsafe` can only be called or referenced in an unsafe scope.
`String.data_cstring` is one: the pointer it returns is only valid while the
string is alive.

```rust
fn first_byte(text: String) u8 @unsafe {
    return text.data_cstring.get(0)
}
```

Use `valk build --ignore-unsafe` to allow them for an entire build.

## Structs

A `struct` is an inline value type. Assignment, argument passing, and returning
a struct copy all of its fields by value. A struct initializer such as `.{}`
never allocates manual storage. Use `mem.new[T]()` when a struct must live in a
manual heap allocation, and release it with `mem.free`.

In a struct method `this` is a borrow of the value (`&T`), so `let r = this`
names the same struct. Where a struct is expected, such as a `T` parameter or
`let copy: T = this`, a borrow is copied; `this[0]` also gives a copy.

The struct may live on the stack, so `this` is a `local` borrow. A borrow made
through any `local` borrow, like `&this.x`, `&p[i]` or `p.view(..)`, is `local`
too, and cannot be returned or stored.

```rust
struct MyStruct {
    a: i32
    b: i32
}

fn main() {
    let first = MyStruct{
        a: 5
        b: 100
    }
    let second = first
    second.a = 10

    println(first.a)  // 5
    println(second.a) // 10

    @unsafe { // mem.free takes a raw pointer
        let pointer = mem.new[MyStruct](.{ a: 5, b: 100 })
        defer mem.free(pointer)
    }
}
```

### Local structs

A `local struct` may hold `local` borrows in its fields, so it can describe
data that lives somewhere else without copying it. In return a value of that
type stays in the frame that made it, like a `local` borrow: it cannot be
stored in a class, an `Array` or a global, captured by a closure, or handed to
a coroutine. A function may return one that it built from its parameters.

```rust
local struct Line {
    key: local &[u8]
    value: local &[u8]
}

fn parse_line(text: local &[u8]) Line {
    let colon = text.index_of_byte(':') ! text.length
    let rest = colon < text.length ? colon + 1 : colon
    return Line { key: text.view(0, colon), value: text.view(rest, text.length - rest) }
}

fn main() {
    let raw: [u8 x 6] = { 'a', 'g', 'e', ':', '3', '0' }
    let line = parse_line(raw)
    println(line.key.to_string() + " = " + line.value.to_string()) // age = 30
}
```

A borrow of a local struct, such as `&Line`, is `local` without writing it.
Copy what has to stay, for example with `to_string()`. `http.RequestView` is a
local struct.

## External libraries

To bind with external libraries we have to do 2 things:

- Define the external functions/globals we want to import
- Link with the library

Defining extern symbols is done by using the `extern` keyword

```rust
extern fn malloc(size: uint) ptr;
extern fn free(adr: ptr);
```

C-style variadic declarations use `...` as the final argument. Variadic
arguments are supported only on `extern` functions; ordinary and exported Valk
functions cannot declare them.

```rust
extern fn printf(format: cstring, ...) i32;

fn main() {
    let count: i32 = 7
    @unsafe : printf("\%d \%f\n".data_cstring, count, 1.5)
}
```

A pointer parameter (`*T` or `ptr`) takes an address: pass `&value`, or a
borrow you already have, such as `this` in a struct method.

```rust
struct Vector3 {
    x: f32
    y: f32
    z: f32
}

extern fn vector3_normalize(v: *Vector3) void;

let v = Vector3{ x: 3, y: 4, z: 0 }
vector3_normalize(&v)
```

Variadic arguments keep their own type and follow the C promotion rules
(`f32` becomes `double`, small integers become `i32`); only integers, floats
and raw pointers can be passed.

Structs can be passed and returned by value, in `extern` and `export`
functions alike. A struct has the same layout as the C struct with the same
fields, and is passed the way a C compiler for the target passes it.

```rust
struct Vector3 {
    x: f32
    y: f32
    z: f32
}

extern fn Vector3Scale(v: Vector3, factor: f32) Vector3;
```

## Linking

To link with your library you have 2 options:

- Define the link information inside your code
- Use command line arguments `-L` and `-l`

Option 1: Inside the code

```rust
link "mylib" // Will link with libmylib.so/.a/.dll/.lib/.dylib/.tbd
link [dynamic|static] "mylib" // Optional: you can force it to link static or dynamic
link ":mylib.a" // use ':' the specify the exact name. This will link with `mylib.a`
```

Option 2: Use CLI arguments

```bash
# This will look for libmylib.so in all library directories. It will also add "/usr/my-libs" to that set of directories.
valk build src/*.valk -l mylib -L "/usr/my-libs"
valk build src/*.valk -l mylib -L "/usr/my-libs" --static
```

## Building native libraries

To make a Valk function callable by a native linker, mark it `export`. Exported
functions must have concrete, non-generic signatures. Arguments and return types
cannot contain GC-managed data; use an explicit raw-pointer protocol instead.

```rust
export fn add(left: int, right: int) int {
    return left + right
}
```

Build those exported functions into a library with `--lib`. A library has no
executable entry point, so it does not need `fn main()`.

```bash
valk build src/*.valk --lib -o libmylib
```

This produces a shared library: `libmylib.so` on Linux,
`libmylib.dylib` on macOS, or `libmylib.dll` on Windows. Its automatic
dependencies are linked dynamically.

Use `--static-lib` to produce a static archive instead. The archive leaves
automatic dependencies for the final consumer to link dynamically.

```bash
valk build src/*.valk --lib --static-lib -o libmylib
```

The output is `libmylib.a` on Linux and macOS, or `libmylib.lib` on Windows.
Use `--static` to link dependencies statically. With `--static-lib`, those
dependencies are folded into the archive:

```bash
valk build src/*.valk --lib --static-lib --static -o libmylib
```

## Make commands

A project can name what it builds and what it runs, under `make` in `valk.json`. A make
command that is a line is run; one with a `dir` is compiled:

```json
{
    "vars": {
        "TEST_FLAGS": "--test --def \"GC_DEBUG=1\"",
        "TARGETS": ["linux-x64", "macos-x64", "win-x64"]
    },
    "make": {
        "hello": { "dir": "src", "args": "-o ./hello", "global": true },
        "test": {
            "needs": ["hello"],
            "cmd": [
                "./valk build ./tests $TEST_FLAGS -o ./debug/test",
                "./debug/test"
            ]
        },
        "lint-all": "for t in $TARGETS; do valk build ./src --lint --target $t || exit $?; done"
    }
}
```

```sh
valk ls                 # the make commands of this project
valk ls test            # what one of them does
valk make               # the first one
valk make hello         # one with a directory, compiled
valk make hello -c      # with arguments of your own, which win over the declared ones
valk make test          # one that is a line, run from the project root
valk make test -- -t    # anything after `--` is passed to its last line
```

A make command takes `dir` (what to compile) with `args` (given to the compiler as
written), or `cmd` (a line, or a list of lines run in order), never both; one written as a
plain string or a list of strings is its `cmd`. `needs` names the make commands to run
first, and `global` whether `vman global install` offers it as a program.

A line may be written per platform, for the places where one line cannot serve every
system:

```json
{
    "make": {
        "clean": [
            { "win": "rmdir /s /q debug", "default": "rm -rf ./debug" },
            "echo cleaned"
        ]
    }
}
```

The keys are `linux`, `macos` and `win`, an operating system with its architecture
(`macos-arm64`, `win-x64`, …) and `default`; the most exact one wins. A line that says
nothing about the system it runs on is left out, so a step meant for one platform needs no
`default`.

`vars` holds values of the project, as a string or a list of strings; a list joins with
spaces, which is what a shell `for` loop reads. A make command may name a var or a `define` value with `$NAME` or `${NAME}`, in `args` as well as in `cmd`, and a var may use the ones
declared before it. A name the project does not declare is left as it was written, so
`$HOME`, `$(uname)` and `${NAME:-default}` reach the shell untouched; in `args`, where
there is no shell, `$(…)` and names of the environment are expanded before the build runs.

A line runs only when you ask for it with `valk make`, never as part of a build. A line
that fails stops the make command, and one that needs itself is reported rather than run.

`valk build` and `valk run` take paths, as they always have, and point at `valk make` when
they are given the name of a make command.

## Valk manager

The valk manager aka `vman` can be used to install/update new versions of `valk`. It is also used to install packages for your project.

```sh
vman use latest # Will install/use the latest version of valk
vman use # Will install/use the valk version defined in your {cwd}/valk.json config -> { "use": "x.x.x" }
vman use {version} # Install/use a specific version
vman init # Write a valk.json for this project
vman template # List the starting templates: hello, cli, http-server, package
vman template {name} # Write one into this project
vman install # Install packages defined in valk.json
vman install {pkg} # Install a package in the current project
vman update # Update packages to the newest versions their masks allow
vman remove {pkg} # Remove a package
```

Project: [Link](https://github.com/valk-lang/vman)

## Data races

`atomic T` is a view used to pass data across threads. Through it you can assign properties that hold a number, bool, enum or object, unless they are marked `-` or `~`. Numbers and booleans are assigned atomically, and an object is copied in the way an `atomic` conversion copies it. Strings, slices, borrows, structs and other properties of more than one word cannot be reassigned through the view, but the elements of a slice property can, under the same rules. Every other store, and every method that performs one on data reached from its receiver, is rejected. The view carries over to everything read through it, including struct properties, their methods, and the elements of slice properties. A method marked `@threadsafe` opts out of that check because it synchronizes on its own, like `Mutex.lock()`. Elements of an atomic array of plain values can be assigned with `values[i] = x`, which is an atomic store; the array cannot grow or shrink through the view. Converting `T` to `atomic T` makes a copy of the value, the way `clone` does: the original stays usable, and nothing it changes later is seen through the view. Cycles and objects reached twice keep their shape in the copy, and parts that are already `atomic` are kept as they are. A literal written in place, like `let s: atomic User = User { name: "Ada" }`, is not copied, only the values it was given from elsewhere are. Objects that hold raw memory or a resource released by `_on_free`, like a socket, cannot be copied unless they have a `clone` method; they are made atomic from the start, which is why `Channel.new`, `CancelToken.new`, `Waker.new` and similar constructors return `atomic` objects. An interface method cannot be called on an atomic or locked interface value, since its implementation is not known where it is called; call it through the concrete type. An atomic view cannot be converted back to `T`; `.@cast(T)` is the unsafe escape hatch, and `clone x` makes an ordinary copy. What a method returns from atomic data stays atomic when its type could reach what that data holds, like `list.get(0)`; a new result is ordinary data, so `items.copy()` or `items.sorted()` on an `atomic Array[User]` is an `Array[atomic User]` that can be changed, with the same atomic elements. A struct, tuple or fixed array that carries references is copied the same way.

### Mutable atomic data

`Lock[T]` holds a value that threads may change. The value is only reachable inside a `lock` block, which holds the lock's mutex until the block ends. A `Lock` is always atomic, so `Lock[Stats]` needs no `atomic` in front; the same goes for `Channel`, `CancelToken`, `Waker`, `WaitGroup`, `Semaphore` and `ConcurrentMap`. A class of your own does this with the `$atomic` flag, as in `class Counter $atomic { ... }`: its methods see `this` as atomic data, except `@threadsafe` ones.

```rust
class Stats {
    count: uint (0)
    names: Array[String] (.{})
}

let stats: Lock[Stats] = .new(Stats {}) !!

lock stats as s {
    s.count++
    s.names.append("x")
}
```

Inside the block `s` is a `locked Stats`: a mutable view that is valid until the block ends. Anything read through it, like `s.names`, is a locked view too. The block releases the lock on every exit, including `return`, `throw` and `!>`. `break` and `continue` cannot leave a lock block.

A locked view cannot escape the block: it cannot be returned past the block, captured by a closure, handed to a coroutine, stored in a property or global, or assigned to a variable declared outside the block. Data moves around inside one lock as it is, like `s.items.append(s.first)`. Anything stored into locked data from elsewhere is copied in, as for an `atomic` conversion: a plain object stored with `s.items.append(user)` is a copy, and so is data taken from another lock. A method called on locked data takes its object arguments as locked data, so those are copied at the call too. Functions can take and return `locked T` views while the originating lock is held. A closure stored in locked data, like the order function of a `Heap`, is an `atomic fn`: it may capture numbers and `atomic` values only, as it runs from whichever thread holds the lock. Such a closure cannot be handed locked objects, so a `Heap` of numbers or strings works under a lock and a `Heap` of objects does not. Locked bytes and numbers can be passed to a `local` borrow parameter such as `local &[u8]` inside the block; a borrow of locked objects stays locked, and `&` cannot borrow a locked view. Independent copies made with `clone` may leave the block; a `clone` method used on locked or atomic data cannot hand back the original.

Callbacks of methods on locked data get the elements as locked views, so they cannot keep them past the block:

```rust
lock stats as s {
    s.users.sort(fn(a: locked User, b: locked User) bool { return a.name > b.name })
    s.users.remove_where(fn(u: locked User) bool { return u.banned })
}
```

Methods that put the elements in a new container or return a view of them, like `copy`, `filter`, `sorted`, `values` or `view()`, return locked data on a locked collection of objects, so their results stay in the block. Take an independent copy with `.clone()` to keep elements past it.

`T` must be a class type. Waiting for the lock yields to other coroutines on the thread, like `core.Mutex`. Taking a free lock is a single atomic operation, and locks, channels and cancel tokens hold no file descriptors, so a program can create as many as it likes. The lock is not reentrant: locking the same `Lock` again inside its own `lock` block deadlocks. Another coroutine on the same thread that locks it just waits until the block ends, as a coroutine on another thread would. Reading the value outside a `lock` block is not possible; every reader takes the lock too. A thread whose entry function returns while one of its coroutines is still inside a `lock` block keeps running its coroutines until that block ends.
