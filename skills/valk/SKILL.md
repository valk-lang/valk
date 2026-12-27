---
name: valk
description: Write, edit, debug, and test idiomatic Valk 0.12 code. Use whenever creating or modifying .valk files, valk.json projects, or running valk/vman commands.
---

# Valk 0.12 Language & Toolchain Reference

Valk is a statically typed, compiled language with per-thread garbage collection, automatic region/frame allocation, stackful coroutines (`io_uring` / `kqueue` / `epoll` / IOCP), and an embedded LLVM 22 backend.

Always verify unfamiliar APIs with `valk doc <symbol>` (e.g. `valk doc --list`, `valk doc valk.json.Document`, `valk doc Array.sort`, `valk doc mydep.Client`) instead of guessing, search `vpkg.dev` via `vman search <query> --json` before re-implementing third-party libraries, and validate edits with `valk check` and `valk test`.

## CLI & Project Workflow

```bash
valk check ./src                       # Type-check & lint without emitting a binary (--all-errors, --test)
valk check ./src --error-format json   # Structured diagnostics (spans, notes, fixes)
valk fix ./src --dry-run               # Preview safe auto-fixes (deprecations, imports, local)
valk fix ./src                         # Apply safe auto-fixes in place
valk fmt ./src                         # Format source files in place (--check in CI)
valk build ./src -o app                # Debug build (--release = O3+LTO, --release-fast = fast sharded O3)
valk build ./src --release --cpu native -o app  # Enable host SIMD/CPU features (AVX2, etc.)
valk build ./src --io epoll -o app     # Linux containers/sandboxes where io_uring is blocked
valk run ./src -- arg1 arg2            # Build and run; pass program args after `--`
valk test                              # Auto-discover & run tests (-f <pattern> to filter, --io epoll if needed)
valk bench                             # Run benchmarks (-f <pattern>)
valk ls                                # List project make commands declared in valk.json
valk make <name>                       # Run a valk.json make command
valk doc --list                        # List stdlib namespaces and project dependencies
valk doc valk.http.Request             # Look up stdlib docs for any namespace/type/method
valk doc <dep>.<Symbol>                # Look up docs for an installed vman dependency (or `valk doc <dir> <Symbol>`)
```

## Packages (`vpkg.dev`) & `vman`

Third-party packages are indexed on **https://vpkg.dev** and managed with `vman` (configured in `valk.json`). Always search `vpkg.dev` before writing database drivers, CLI parsers, protocol clients, or bindings from scratch.

```bash
vman search <query> --json             # Search vpkg.dev (omit <query> to list latest packages; -n <limit>)
vman versions github.com/user/repo     # List versions and minimum Valk versions required
vman install github.com/user/repo      # Add & install a package (optional: [version] [alias], e.g. 0.2.x mypkg)
vman install <pkg> --libs              # Required if package ships prebuilt native libraries (e.g. OpenSSL cross-compile)
vman install                           # Install all dependencies in valk.json (--frozen in CI)
vman update                            # Update dependencies within allowed version ranges
vman remove <alias>                    # Remove a dependency
vman outdated --json                   # Check for newer dependency versions
vman new <dir> -t <template>           # Scaffold project: hello (default), cli, http-server, package
vman init --name <name> --use 0.12.3   # Create valk.json in an existing directory
vman use                               # Install & activate the Valk version in valk.json (`latest` or `x.y.z`)
vman global install <pkg>              # Build & link a package's global CLI tools into ~/.local/bin
```

For `valk.json` schema, namespaces, `make` commands, and cross-compilation, see [references/vman-and-projects.md](references/vman-and-projects.md).

## Project Layout & Namespaces

- A `valk.json` package defaults to `src/` as its `main` namespace and each subdirectory `src/<ns>/` as namespace `<ns>` (or custom paths under `"namespaces"` in `valk.json`).
- All `.valk` files in the same namespace share scope automatically (no intra-namespace imports).
- Import other namespaces at the top of a file: `use valk.http`, `use valk.fs`, `use myns` (local namespace), `use mydep.sub` (installed dependency), or `use mydep.sub as s`. `valk.core` is imported automatically.

## Critical Syntax Rules (Avoid Common Hallucinations)

1. **`each start .. count as i`: the second number is a COUNT, NOT an end index.**
   - `each 5 .. 3 as i` yields `5, 6, 7` (3 items starting at 5).
   - `each items as v, i { ... }`, `each items skip 2 as v { ... }`, `each items as &v` / `mut &v` (zero-copy borrow), `each 0 .. 4 : work()`.
2. **No `mut` on `let`.** Variables are reassignable by default (`let x = 1; x = 2`). `mut` is only for borrow types (`mut &T`, `mut &[T]`, `local mut &[T]`) and `lock mut`. Never write `&mut x` — `&x` borrows as mutably as the storage allows.
3. **Function types wrap return types in parentheses (no `->`):** `fn(int, int)(bool)`, `local fn(int)(bool)`, `fn(String)(int !MyError)` — **NOT** `fn(int) -> bool` or `fn(int) bool`. Function declarations also have no `->`: `fn add(a: int, b: int) int { ... }`.
4. **Postfix dereference on single-item borrows:** `ref.*` (reads and writes: `counter.* += 1`), **NOT** `*ref`.
5. **Value scopes use `{ ... }` with `<-` (and `<--` for outer scopes):**
   - `let x = { let a = 1; <- a + 1 }` — **NOT** `<{ ... }` and **NEVER** `}>`.
   - `return` inside `{ ... }` returns from the enclosing function, not the value scope.
6. **Unified `??`, `!`, and `is` (0.12):**
   - Null handling: `opt ?? fallback`, `opt ?? return`, `opt ?? { log(); <- fallback }`. (Do NOT use deprecated `?!`.)
   - Error handling: `call() ! fallback`, `call() ! return`, `call() ! { log(E); <- fallback }`, `call() !>` (propagate), `call() !!` (panic), `call() _` (ignore). (Do NOT use deprecated `!?`.)
   - Runtime type check: `iface is ConcreteType` (Do NOT use deprecated `is_a`.)
7. **Errors are named tagged `union` types, NOT `enum`s:**
   ```valk
   union ConfigError {
       missing
       invalid(String)
   }
   fn load(path: local &[u8]) String !ConfigError {
       if path.length == 0 : throw .missing
       return path.to_string()
   }
   ```
8. **Tuple destructuring has NO parens on the left:** `let a, b = pair()` (return syntax uses parens: `return (1, 2)`).
9. **Default values use parentheses, NOT `=`:**
   - Parameters: `fn connect(host: String, port: u16 (8080), tls: bool (false))`
   - Properties & globals: `count: uint (0)`, `name: ?String (null)`, `items: Array[int] (.{})`, `buf: [u8 x 16] ({ 0... })`
10. **Visibility modifiers** (prefix on declarations/properties/methods):
    - (none) = package-internal, `+` = public, `-` = file-private, `~` = read-only outside file, `-+` = private write / public read.
11. **Initializers:**
    - Typed: `Point { x, y }`, `Array[int]{ 1, 2 }`, `Map[int]{ "a" => 1 }`, `[int x 2]{ 1, 2 }`, `[u8]{ 0 x n }`.
    - Contextual: `.{ x, y }`, `.{ 1, 2 }`, `.{}` (inferred from target type).
    - Fixed-array init also accepts bare braces: `let pair: [int x 2] = { 1, 2 }`, `let buf: [u8 x 64] = { 0... }`.
12. **Compiler hooks (0.12):**
    - `each` iteration: `fn _each_next(index: uint) T !IterError` (or `(V, K) !IterError`), optional `fn _each_value(index: uint) V !IterError`, cursor `fn _each_iter(skip: uint) Iter`, lifecycle `_each_begin` / `_each_end` / `_each_skip`. (Do NOT use deprecated `_next`.)
    - GC finalizer: `fn _on_free()` (instance method, no args, `void`, no throws, no GC allocation). (Do NOT use deprecated `gc_free`.)
    - Named hooks (no `$`): `clone()`, `copy()`, `hash()`.
    - Flag hooks: `$to`, `$auto`, `$eq`, `$lt`/`$gt`/`$lte`/`$gte`, `$add`/`$sub`/`$mul`/`$div`, `$offset`, `$offset_assign`, `$range`, `$view`, `$append`, `$set_key`, `$default`.

## Declarations, Control Flow & Types

```valk
// Reference type (GC-managed heap object) vs Value type (inline/stack, copied by value)
+ class User is Printable {
    + name: String
    - age: uint (0)
    get label: String { return this.name }
    set label(v: String) { this.name = v }
    use AuditTrait                       // mix in trait methods
}
+ struct Point { + x: f64, + y: f64 }    // zero GC allocation; `this` in methods is `local &Point`
+ local struct SlicePair { + a: local &[u8], + b: local &[u8] }  // non-escaping stack borrow holder
+ interface Printable { fn label() String; }
+ enum Mode : u8 { fast, safe }          // `.items()`, `.name()`, `Mode.from_name("fast")`
+ union Val : String | int | bool | null {}  // type union (distinct from error union variants)
extend Point { + fn len2() f64 { return this.x * this.x + this.y * this.y } }
value MAX_BUF (4096)                     // compile-time constant
type Predicate (fn(int)(bool))           // type alias

// Cleanup, nullable narrowing, match, closures, generics
fn process(path: local &[u8]) String !io.IoError {
    let f = fs.stream(path, true, false) !>
    defer f.close()
    let name: ?String = null
    if name == null : return "hi"
    return "hi, %name (%{1 + 1:.0f})"    // interpolation: %var, %{expr}, escape \% or r"..."
}

let msg = match err { .missing => "missing", .invalid(r) => "invalid: %r" }
let doubled = nums.map(fn(x) => x * 2)
fn max_of[T is $order](a: T, b: T) T { return a > b ? a : b }
// Built-in generic bounds: $eq, $hash, $order, $integer, $float, $number (combine with `+`)
```

## Safe-First Performance Idioms

Write **100% safe Valk first**, benchmark with `valk bench` / `--release --cpu native`, and only consider `@unsafe` if profiling proves safe code is measurably slower.

- **Use `struct` and `local struct`** for small/hot records (zero GC overhead, inline cache locality).
- **Accept `local &[u8]`** for read-only byte/text inputs — accepts `String`, `ByteBuffer`, slices, and stack `[u8 x N]` without copying (works directly in `"%slice"` and `+`).
- **Use `local fn(...)`** for non-escaping callback parameters (zero closure heap allocation).
- **Use `_in(out: local mut &[u8])`** (stack buffer) and **`_into(out: io.Writer)`** (streaming to `ByteBuffer`) in hot loops; transfer finished `ByteBuffer`s with **`buf.into_string()`** instead of `buf.to_string()`.
- **Never allocate temp `String`s to write into `ByteBuffer`:** use `buf.write_uint_ascii(n)`, `buf.write_int_ascii(n)`, `buf.write_f64_ascii_shortest(x)`, `buf.write(s.view(off, len))`, and `_into(out)` directly (compiler lints `write_string(...to_string())`).
- **Use safe SIMD vectors** (`u8x16`/`u8x32`/`i32x4`/`f64x2`, `$splat`, `$load`, `$store`, `$eq`, `$mask_bits`, `$count_ones`, `$select`, `$reduce_*`) directly on `&[u8]`/`Array`/`String` — bounds-checked, alignment-free, portable, and fast with `--cpu native` or runtime `core.cpu_has(.avx2)` + `$target_avx2`.
- **Pick the right collection:**
  - `Arena[T]` + `Link[T]` for trees/graphs/grids (1 GC object for millions of nodes, 4-byte links; use `nodes.view()` in read loops).
  - `Deque[T]` for FIFO/ring queues (never `Array.prepend()` / `pop_first()` in loops).
  - `FlatMap[K, V]` for cache-friendly open-addressed hash maps; `Array.reserve(n)` when size is known.
  - `Pool[T]` / `json.Document.clear()` for reusable allocations across requests/iterations.
- **Avoid interface boxing in hot loops:** prefer constrained generics (`fn write_all[W is io.Writer](out: W, ...)`) or fast-path `match out { ByteBuffer as buf => ... default => ... }`.
- **Use `shared` for read-only cross-thread tables** (`global` is thread-local, so each thread initializes its own copy).
- **Prefer stdlib directly over `extern fn` wrappers:** use `f64.to_bits()`/`from_bits()`, `core.cpu_thread_count()`, `thread.yield()`, `core.exit_fast(code)`, `signal.restore_pipe()`, `io.stdout().is_terminal()`, `fs.mmap`, `fs.open_dir`, `fs.stat`/`lstat`/`stat_fd`.
- Optimization hints: `$inline`, `$noinline`, `$cold`, `$hot`, `$likely(cond)`, `$unlikely(cond)`.

For SIMD examples, PGO, and memory/allocation patterns, see [references/performance-and-simd.md](references/performance-and-simd.md).

## Unsafe Syntax — Avoid by Default

**Never** introduce unsafe syntax unless writing FFI bindings or fixing a benchmark-proven bottleneck. Two categories exist in Valk — **both are unsafe** even when the compiler does not require an `@unsafe` wrapper:

| Unsafe syntax | Why it's unsafe | Safe alternative |
|---|---|---|
| `@unsafe { ... }` / `@unsafe(expr)` / `@unsafe : stmt` | Enables unchecked pointer ops & `@unsafe` calls | Safe slices, `Array`, `ByteBuffer`, stdlib `fs`/`io`/`net` |
| `@cast(T)`, `@ref(x)`, `@ptrv`, `@memcpy`, `p.@offset(n)` | **Do NOT require `@unsafe`**, yet bypass type/bounds/lifetime checks | `f64.to_bits()`, `&x`, slices, `mem.copy` on slices |
| `ptr`, `*T`, `*[T]`, `cstring`, `.data_cstring` | Unbounded raw pointers; **GC does not trace them** (UAF risk) | `&T`, `mut &T`, `local &[T]`, `local mut &[T]`, `String` |
| `mem.alloc`, `mem.calloc`, `mem.new`, `mem.free` | Manual heap memory (leaks / double-free / UAF) | `class`, `struct`, `Array[T]`, `Arena[T]`, `ByteBuffer` |
| `[T]{ null x n }` / `User { ..., @undefined }` | Uninitialized memory; UB/crash if read before write | `[u8]{ 0 x n }`, `{ 0... }`, explicit field values |
| `@shared` global | Unsynchronized cross-thread global (data race) | `shared` global + `imut T`, `Lock[T]`, `RwLock[T]`, `sync.Once` |
| `@threadsafe` | Opts method out of compiler data-race checking | `imut T`, `atomic` properties, `Lock[T]`/`RwLock[T]` |
| `extern fn` / `link` / `--ignore-unsafe` | Unchecked C ABI / silences safety checks globally | Stdlib APIs (`valk.fs`, `valk.net`, `valk.crypto`, etc.); **never** pass `--ignore-unsafe` |

If `@unsafe` is genuinely required (FFI or proven hotspot), keep the scope as narrow as possible (`@unsafe(expr)` or tight `@unsafe { ... }`; never deprecated bare `@unsafe`). See [references/unsafe-and-ffi.md](references/unsafe-and-ffi.md).

## Concurrency

- **Coroutines:** `let task = co fetch(url)` / `let res = await task ! fallback`. Cooperative single-threaded scheduling per thread; I/O and timers suspend only the current coroutine.
- **Cross-thread sharing (`imut T`):** preferred frozen cross-thread view (`atomic T` is deprecated — use `valk fix`). Ordinary fields use plain, LLVM-hoistable loads; mark specific fields `atomic` (`+ atomic hits: uint (0)`, `+ atomic latest: ?imut Snapshot (null)`) when they must mutate atomically through `imut T`.
- **Zero-copy publish moves:** fresh unaliased calls, literals, and dead-after-publish locals move directly into `imut T`, `Lock[T].new(...)`, and `RwLock[T].new(...)` without cloning.
- **Primitives:** `$atomic` classes, `Lock[T]` (`lock state as s { ... }`), `RwLock[T]` (`lock state as r { ... }` / `lock mut state as w { ... }`), zero-init `sync.Once` (`shared init: sync.Once (.{})`), `sync.Lazy[T]`, `sync.Channel[T]`, `sync.WorkDeque[T]`, `sync.WaitGroup`, `sync.CancelToken`, `sync.delay(...)`, `thread.run(fn() => ...)`, `thread.yield()`.

See [references/concurrency.md](references/concurrency.md) for patterns and rules.

## Standard Library Highlights (`use valk.<ns>`)

- **`valk.core` (auto-imported):** `String`, `Array[T]`, `Arena[T]`/`Link[T]`, `Pool[T]`, `Map[V]`/`HashMap[K, V]`, `FlatMap[K, V]`, `HashSet[T]`, `BTreeMap[K, V]`, `BTreeSet[T]`, `Deque[T]`, `Heap[T]`, `ByteBuffer`, `ByteReader`, `Weak[T]`, `Lock[T]`, `RwLock[T]`, `Process`.
- **`valk.http`:** HTTP/1.1, HTTPS, HTTP/2, HTTP/3/QUIC, WebSockets. `http.Server.new(host, port, handler)` accepts `fn(http.Request)(http.Response)` or zero-copy `fn(&http.RequestView, http.ResponseWriter)`. `req.form(max_fields)` / `req.json()` (0.12; `parse_form`/`parse_json` removed).
- **`valk.json`:** `json.decode(src)`, `json.decode_to[T](src)`, `json.encode(val)`, `json.encode_into(val, out)`, and fast reusable arena DOM `json.Document.new()` (`parse`, `set_*`, `append_*`, `remove`, `encode_into`, `clear`).
- **`valk.fs`:** `fs.read`/`write`/`stat`/`lstat`/`stat_fd`/`glob`, `fs.open_dir(path)` (`Dir` with `stat_self`, `read_file_into`, `each_entry`, `each_entry_in`), `fs.read_dir(path)` (`next`, `next_into`, `next_with_kind`), `FileStream.read_at`/`write_at`, cross-platform read-only `fs.mmap(path)` (`imut fs.MappedFile` cross-thread sharing).
- **`valk.time`:** `DateTime.now()`, `DateTime.now_in_zone(zone)`, `DateTime.new_in_zone(...)`, `DateTime.from_format_in_zone(...)`, `time.sleep_ms(ms)`, `time.mono_ns()`.
- **Other namespaces:** `valk.io`, `valk.net`, `valk.sync`, `valk.thread`, `valk.coro`, `valk.crypto`, `valk.compress` (gzip/deflate/zstd), `valk.regex`, `valk.template`, `valk.html`, `valk.url`, `valk.markdown`, `valk.log`, `valk.math`, `valk.mem`, `valk.ansi`, `valk.signal`, `valk.random`, `valk.validate`.

## Common Pitfalls & Tests

- `s[start .. length]` and `arr[start .. length]` return a **copy** (`length` is a count, not end index); `&s[start .. length]` / `&arr[start .. length]` return a **zero-copy view**.
- `arr[i]` on `Array[MyStruct]` returns a **copy** (mutating it fails to compile); use `&arr[i]`, `arr.view()`, or `arr.set(i, v)`.
- `map["k"]` returns the zero value if missing; `map.get("k")` throws `LookupError`.
- `String.trim(sub)` strips an exact substring, not a character set; omit the argument (`s.trim()`) to trim whitespace. `s.length` is bytes; `s.utf8.length` is Unicode characters.
- Declare tests with `test "name" { assert(...) }` (parallel) or `synctest "name" { ... }` (isolated, one at a time). Run with `valk test`.
- Always run `valk check --deny-warnings` (or `valk fix` when migrating older code) and `valk test` before finishing.
