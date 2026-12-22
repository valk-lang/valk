
# Project Guidelines

## Priority of the code

1. Correctness (Most important)
2. Performance
3. Low memory usage
4. Simplicity
5. Everything else (Least important)

## Method

- Be sure your code works, doesnt crash or leak memory
- When changing code that could affect the performance, verify and measure the performance gain/loss.

## API Design

### Argument order

1. Input / source / from
2. If there is an input argument: arguments essential to know what the output should be like (e.g. algorithm, format, base, pattern)
3. Target / out / to
4. Remaining required arguments (e.g. output limit, byte count)
5. Optional arguments — ordered by most commonly used

Note: on methods, `this` counts as the input argument.
Note: `fs.write` has filepath first, content: second. even though filepath could be seen as an out, the function has to first open the file before starting to write content. So filepath is an input and it comes first because it's used in the first phase of the function (opening the file).

### Naming & defaults

- Prefer `?T (null)` over empty-string (`""`) for optional values.
- A `0` integer value for `unlimited` is prefered unless `0` should be a valid value for the argument.
- A `0` integer value for `donothing` is also prefered over a nullable integer.
- Use clear, descriptive parameter names e.g. `route_prefix` over `prefix` when it's not clear what the prefix is for
- Accept `local &[u8]` instead of `String` for read-only text/byte inputs unless the function retains the `String`. `String` auto-converts to `local &[u8]`, avoiding caller allocations and duplicate `*_bytes` functions.
- Expose reusable handles or `reset()` for stateful operations (parsers, encoders/decoders, ciphers, hashers) so hot loops can reuse allocations and setup across calls.
- When writing a function that outputs a String, try having an `_in` and an `_into` variant of that function in order to avoid allocating a new String each time you call that function:
  - `_into` has an `out: io.Writer` argument and returns the result length. When writing many small chunks, fast-path `out is ByteBuffer` (or batch into a scratch buffer) instead of dispatching per byte.
  - `_in` has an `out: local mut &[u8]` argument and returns the result length. This variant should only exist if the result/output length is somewhat known upfront because this variant is used to e.g. write the output directly to a slice allocated on the stack. Also dont create this variant if the output can be too big to be realistically allocated on the stack. Keep `_in` implementations allocation-free (stack state / concrete dispatch, no heap boxing).

## Performance & Allocations

- **No allocations in scanning, parsing, or formatting loops:**
  - Scan offsets/slices (`local &[u8]`) directly instead of calling `.split()`, `.lower()`, or `.substring()` inside parsers.
  - Use stack buffers (`[u8 x N]`) for bounded formatting (numbers, hex, timestamps, IPs, small frames) instead of allocating temporary `String`s.
  - Construct error messages and paths lazily — never format or allocate them on the happy path.
- **Avoid extra copies and zero-fills:**
  - Use `buf.into_string()` instead of `buf.to_string()` when transferring ownership of a `ByteBuffer`, and `str.range(...)` for zero-copy slices where appropriate.
  - Read/decompress directly into a `ByteBuffer`'s spare capacity instead of via an intermediate buffer.
  - For escaping/encoding passes, check for a no-change fast path and bulk-copy unchanged spans instead of appending byte-by-byte.
  - Prefer `String.alloc_unfilled` when immediately overwriting the entire buffer.
- **Watch `coro.temp_buffer()` aliasing:**
  - Never hold a slice/pointer into `coro.temp_buffer()` across a call to another function that may also use `coro.temp_buffer()`.
- **Use O(1) data structures & avoid materializing collections:**
  - Use `Deque` instead of `Array.pop_first()` / `Array.prepend()` for FIFO, waiter, and ring queues.
  - Don't materialize full arrays/maps (`headers()`, `keys()`, `to_array()`) just to look up one item or iterate/compare collections.
- **Cache expensive setup:**
  - Reuse shared/thread-local heavy resources (e.g., default `SSL_CTX`, parsed config files keyed by mtime, reusable C/OpenSSL contexts) instead of rebuilding or reading from disk per operation.

- **Declare constant lookup tables as `@shared`:** a plain `global` is thread-local, so every thread gets and fills its own copy. Fill a table built at run time through a `sync.Once`.
- **Take callbacks as `local fn`** when the function does not keep them, so callers don't allocate a closure.
- **Scan and convert bytes in blocks** (`u8x16` or `u64`) with a byte loop for the rest, and test it in `tests/src/block-boundaries.valk` against a plain byte loop.

## Stateful Objects & Flags

- **No accidental one-way latches:** Whenever a flag or counter disables a fast path, grows a buffer/read size, or switches to a fallback on a long-lived object (connections, workers, caches, compiled regexes), define how and when it turns back off (decay, cooldown, or per-item check). Make sure the recovery/decay path actually runs while the fast path is disabled — don't put decay logic inside the disabled path itself.
- **Separate unsupported features from transient errors:** Only latch off an OS/kernel optimization (e.g., GSO, `io_uring`, inotify) on errors proving the feature itself is unsupported (`EINVAL`, `EOPNOTSUPP`, `ENOSYS`, etc.), never on transient or single-peer errors (`EINTR`, `ENOBUFS`, `EMSGSIZE`, `EHOSTUNREACH`, queue overflows).
- **Reset every field on pooled/reusable objects in the right order:** When adding state to a pooled or `reset()`-able type, update every `reset()`, `reuse()`, and pool-pop path (and every fallback branch in loops). Clear membership/in-use flags (like `in_send_queue` or `input_signaled`) *before* calling cleanup, recycle, or I/O helpers that inspect them.
