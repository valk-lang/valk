---
name: valk
description: Write, edit, debug, and test idiomatic Valk 0.12 code. Use whenever creating or modifying .valk files, valk.json projects, or running valk/vman commands.
---

# Valk 0.12 Language & Toolchain Reference

Valk is a statically typed, compiled language with per-thread garbage collection, automatic region/frame allocation, stackful coroutines (`io_uring` / `kqueue` / `epoll` / IOCP), and an embedded LLVM 22 backend.

Always verify unfamiliar stdlib signatures with `valk doc <symbol>` (e.g. `valk doc valk.json.Document`, `valk doc Array.sort`, `valk doc http.Request.form`) instead of guessing, and validate edits with `valk check` and `valk test`.

## CLI & Project Workflow

```bash
valk check ./src                       # Type-check & lint without emitting a binary
valk check ./src --error-format json   # Structured diagnostics (spans, notes, fixes)
valk fix ./src --dry-run               # Preview safe auto-fixes (deprecations, imports, local)
valk fix ./src                         # Apply safe auto-fixes in place
valk fmt ./src                         # Format source files in place (--check in CI)
valk build ./src -o app                # Debug build (--release = O3+LTO, --release-fast = fast sharded O3)
valk run ./src -- arg1 arg2            # Build and run; pass program args after `--`
valk test                              # Auto-discover & run tests (-f <pattern> to filter)
valk bench                             # Run benchmarks (-f <pattern>)
valk doc valk.http.Request             # Look up stdlib docs for any namespace/type/method
```

Profile-guided optimization (LLVM IR PGO):

```bash
valk build ./src --release --prof-gen -o ./app-prof
LLVM_PROFILE_FILE=./app.profraw ./app-prof
llvm-profdata merge -o ./app.profdata ./app.profraw
valk build ./src --release --prof-opt ./app.profdata -o ./app
```

Package manager (`vman`, configured in `valk.json`): `vman use`, `vman install`, `vman update`, `vman new <name>`, `vman search <query>`.

## Critical Syntax Rules (Avoid Common Hallucinations)

1. **`each start .. count as i`: the second number is a COUNT, NOT an end index.**
   - `each 5 .. 3 as i` yields `5, 6, 7` (3 items starting at 5).
   - `each items as v, i { ... }`, `each items skip 2 as v { ... }`, `each items as &v` / `mut &v` (zero-copy borrow), `each 0 .. 4 : work()`.
2. **No `mut` on `let`.** Variables are reassignable by default (`let x = 1; x = 2`). `mut` is only for borrows (`mut &T`, `mut &[T]`) and `lock mut`.
3. **Function types wrap the return type in parentheses:** `fn(int, int)(bool)`, `local fn(int)(bool)`, `fn(String)(int !MyError)` — **NOT** `fn(int) bool`.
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
    - Typed: `Point { x, y }`, `Array[int]{ 1, 2 }`, `Map[int]{ "a" => 1 }`, `[int x 2]{ 1, 2 }`, `[u8]{ 0 x n }`, `User { id: 1, @undefined }`.
    - Contextual: `.{ x, y }`, `.{ 1, 2 }`, `.{}` (inferred from target type).
    - Direct fixed-array init also accepts bare braces: `let pair: [int x 2] = { 1, 2 }`, `let buf: [u8 x 64] = { 0... }`.
12. **Scoped `@unsafe`:**
    - Expression: `let rc = @unsafe(c_call(ptr_arg))` (also works as statement: `@unsafe(mem.free(raw))`).
    - Block / value scope: `@unsafe { p[0] = 1; mem.free(raw) }` or `let h = @unsafe { <- open_raw() }`.
    - Single statement: `@unsafe : p[0] = v`.
    - Do NOT use deprecated bare `@unsafe`. Tokens with `@` (`@cast`, `@ref`, `@ptrv`, `@memcpy`, `.@offset`) do not need an enclosing `@unsafe`. Null narrowing escapes `@unsafe { ... }`.
13. **Compiler hooks (0.12):**
    - `each` iteration: `fn _each_next(index: uint) T !IterError` (or `(V, K) !IterError`), optional `fn _each_value(index: uint) V !IterError` (preferred by single-var `each`), cursor `fn _each_iter(skip: uint) Iter`, lifecycle `_each_begin` / `_each_end` / `_each_skip`. (Do NOT use deprecated `_next`.)
    - GC finalizer: `fn _on_free()` (instance method, no args, `void`, no throws, no GC allocation). (Do NOT use deprecated `gc_free`.)
    - Pointer offset: `p.@offset(bytes)` (Do NOT use deprecated `.$offset`.)
    - Named hooks (no `$` flag): `clone()`, `copy()`, `hash()`.
    - Flag hooks: `$to`, `$auto`, `$eq`, `$lt`/`$gt`/`$lte`/`$gte`, `$add`/`$sub`/`$mul`/`$div`, `$offset`, `$offset_assign`, `$range`, `$view`, `$append`, `$set_key`, `$default`.

## Types, Control Flow & Closures

```valk
// Nullable narrowing (isset, != null, == null, ??, ?.)
fn greet(name: ?String) String {
    if name == null : return "hi"
    return "hi, %name"  // narrowed to String; interpolation supports %var and %{expr}
}

// Match (inferred result type, dot shorthand for enum/union variants)
let msg = match err {
    .missing => "missing"
    .invalid(reason) => "invalid: %reason"
}

// Arrow closures & non-escaping stack closures (local fn = zero GC allocation)
let doubled = nums.map(fn(x) => x * 2)

fn count_if(items: local &[int], pred: local fn(int)(bool)) uint {
    let n: uint = 0
    each items as v {
        if pred(v) : n++
    }
    return n
}

// Generics & constraints (`is` + `$eq`/`$hash`/`$order`/`$integer`/`$float`/`$number`)
fn max_of[T is $order](a: T, b: T) T {
    return a > b ? a : b
}
```

Optimization hints: `$inline`, `$noinline`, `$cold`, `$hot`, `$likely(cond)`, `$unlikely(cond)`.

## Performance & Borrowing Idioms

- **Safe-first performance rule:** Never write `@unsafe`, `extern fn`, `ptr`, `@ptrv`, `@cast`, or `mem.alloc` by default — even in performance-critical code. Write safe Valk first (`local &[u8]`, `$load[u8x64]`, `Array[T]`, `ByteBuffer`, `fs.mmap`, `fs.open_dir`, `imut T`, `Thread[T]`), benchmark it, and only introduce a narrow scoped `@unsafe { ... }` when a benchmark proves safe code is measurably slower.
- **Accept `local &[u8]`** for read-only text/byte parameters — callers can pass `String`, `ByteBuffer`, slices, or stack `[u8 x N]` without copying. `local &[u8]` also works directly in `"%slice"` interpolation and `+` concatenation.
- Use **`_in(out: local mut &[u8])`** (zero-alloc fixed buffer) and **`_into(out: io.Writer)`** (streaming to `ByteBuffer`/writer) when avoiding allocations in hot loops.
- Use **`local struct`** for stack structs that hold `local` borrows (zero heap allocation, statically non-escaping).
- Use **`local fn(...)`** for callback parameters that never escape the call (zero closure heap allocation).
- **Never allocate temporary `String`s just to write into a `ByteBuffer`/`io.Writer`:** use `buf.write_uint_ascii(n)`, `buf.write_int_ascii(n)`, `buf.write_f64_ascii_shortest(x)`, `buf.write(slice.view(off, len))`, and `_into(out)` helpers directly instead of `buf.write_string(n.to_string())`, `buf.write_string(s.range(...))`, or `a + b` string concatenation. For float bit-punning use `f64.to_bits()` / `f64.from_bits(bits)` (and `f32.to_bits()` / `f32.from_bits(bits)`), not `@ref`/`@cast`.
- **Prefer stdlib directly over thin `sys_*` wrappers:** call `core.cpu_thread_count()`, `thread.yield()`, `core.exit_fast(code)`, `signal.restore_pipe()`, `io.stdout().is_terminal()`, `io.write_all(io.stdout(), data)`, `fs.stat`/`fs.lstat`/`fs.mmap`/`fs.stream`/`fs.open_dir` directly; remove dead helpers and avoid `extern fn` unless profiling proves a syscall wrapper is faster.
- **Raw memory & SIMD views (`use valk.mem`):** use `*[T]` for multi-element raw pointers (`*T` is single-element only), `mem.view[T](p, n)` / `mem.view_mut[T](p, n)` for non-escaping `local &[T]` / `local mut &[T]` slices over unmanaged buffers (no manual `[u8]{ owner: null, ... }` boilerplate), and `mem.clear_bytes`/`mem.fill_bytes` (or `mem.clear`/`mem.fill` on slices) to zero/fill memory.

## Concurrency

- **Coroutines:** `let task = co fetch(url)` / `let res = await task ! fallback`. Single-threaded cooperative scheduling per thread; I/O and timers suspend only the current coroutine.
- **Cross-thread sharing:**
  - **`imut T`** (preferred; `atomic T` is deprecated with `valk fix`): frozen cross-thread view where all ordinary `+`/`~`/`-` fields use plain, LLVM-hoistable loads. Declare individual fields with **`atomic`** (`+ atomic hits: uint (0)`, `- atomic state: uint (0)`, `+ atomic latest: ?imut Snapshot (null)`) when they must mutate atomically through `imut T`.
  - **Zero-copy publish moves:** fresh unaliased calls (including `mem.alloc`/`mem.calloc`-backed constructors), literals, and dead-after-publish locals move directly into `imut T`, `Lock[T].new(...)`, and `RwLock[T].new(...)` without cloning — even for classes with raw `ptr`, `-`/`~` fields, or `_on_free()`.
  - **Primitives:** `$atomic` classes (with `@threadsafe` methods), `Lock[T]` (`lock state as s { ... }`), `RwLock[T]` (`lock state as r { ... }` / `lock mut state as w { ... }`), zero-init `sync.Once` (`shared init: sync.Once (.{})`), `sync.Lazy[T]`, `sync.Channel[T]`, `sync.WorkDeque[T]` (lock-free Chase-Lev work-stealing deque), `sync.WaitGroup`, `sync.CancelToken`, `sync.delay(...)`, `thread.run(fn() => ...)`, `thread.yield()`.

## Standard Library Highlights (`use valk.<ns>`)

`valk.core` is imported automatically (`String`, `Array[T]` with `reserve`/`truncate`/`&arr[i]` borrows, `Arena[T]`/`Link[T]`, `Pool[T]`, `Map[V]`/`HashMap[K, V]`, `FlatMap[K, V]`, `HashSet[T]`, `BTreeMap[K, V]`, `BTreeSet[T]`, `Deque[T]`, `Heap[T]`, `ByteBuffer`, `ByteReader`, `Weak[T]`, `Lock[T]`, `RwLock[T]`, `Process`).

- **`valk.http`:** HTTP/1.1, HTTPS, HTTP/2, HTTP/3/QUIC, WebSockets.
  - `http.Server.new(host, port, handler)` accepts `fn(http.Request)(http.Response)` or zero-copy `fn(&http.RequestView, http.ResponseWriter)`.
  - In 0.12, `req.form(max_fields)` returns `Map[String] !FormParseError` and `req.json()` returns `json.Value !json.ParseError` (`parse_form` / `parse_json` were removed).
- **`valk.json`:**
  - Owned tree / typed structs: `json.decode(src)`, `json.decode_to[T](src)`, `json.encode(val)`, `json.encode_into(val, out)`.
  - Reusable mutable arena DOM (fast parse/edit/encode): `let doc = json.Document.new()`, `let root = doc.parse(src) !>`, `root.set_bool("ok", true)`, `root["items"].append_int(1)`, `root.remove("old")`, `root.encode_into(buf) !>`, `doc.clear()`.
- **`valk.time`:** `DateTime.now()`, `DateTime.now_in_zone(zone)`, `DateTime.new_in_zone(...)`, `DateTime.from_format_in_zone(...)`, `time.sleep_ms(ms)`, `time.mono_ns()`.
- **`valk.fs`:** `fs.read`/`write`/`stat`/`lstat`/`stat_fd`/`glob` (`FileInfo` includes `size`, `allocated_size`, `device`, `inode`, `links`, and `is_symlink`/`is_fifo`/`is_socket`/`is_char_device`/`is_block_device`), `fs.open_dir(path: local &[u8])` (`Dir` handle with `openat`/`fstatat`/`fstat` via `stat_self`, `read_file_into(name, buf)`, `each_entry`, and zero-alloc `each_entry_in(buf, ...)`), `fs.read_dir(path)` (`next`, `next_into`, `next_with_kind`), `FileStream.read_at`/`write_at`, and cross-platform read-only `fs.mmap(path)` (`MappedFile` with `$view`/`$auto` `&[u8]`, `advise(...)`, `close()`, and zero-copy `imut fs.MappedFile` cross-thread sharing).
- **Other namespaces:** `valk.io` (`io.stdin()`/`stdout()`/`stderr()`, `.is_terminal()`), `valk.net`, `valk.sync`, `valk.thread` (`thread.yield()`), `valk.coro`, `valk.crypto`, `valk.compress` (gzip/deflate/zstd), `valk.regex`, `valk.template`, `valk.html`, `valk.url`, `valk.markdown`, `valk.log`, `valk.math`, `valk.mem`, `valk.ansi`, `valk.signal` (`ignore_pipe`/`restore_pipe`), `valk.validate`. Also `core.exit_fast(code)` (`_exit`).

## Common Pitfalls & Tests

- Declare tests with `test "name" { assert(...) }` (runs in parallel) or `synctest "name" { ... }` (runs one at a time in isolation so concurrent tests don't interfere). Run with `valk test`.
- `String.trim(sub)` strips an exact substring, not a character set; omit the argument (`s.trim()`) to trim whitespace.
- Always run `valk check --deny-warnings` (or `valk fix` when migrating older 0.11 code) and `valk test` before finishing.
