# Concurrency, Threads & Data-Race Safety in Valk 0.12

## Coroutines vs Threads

- **Coroutines (`co` / `await`):** Stackful, lightweight (4–32 KB initial stack, grows automatically), cooperative, and **thread-affine** (always stay on the thread that spawned them). Ideal for high-concurrency network/file I/O.
  ```valk
  let task = co fetch(url)
  let body = await task ! "fallback"
  ```
- **OS Threads (`use valk.thread`):** Needed for CPU-bound parallelism. Each thread runs its own independent per-thread GC (no stop-the-world pauses across threads).
  ```valk
  use valk.thread
  let t = thread.run(fn() => compute_chunk(data))
  let res = t.wait()
  ```

## Cross-Thread Sharing (`imut T` & `atomic` Properties)

Valk prevents data races statically via transitive cross-thread views:

- **`imut T`** (preferred; `atomic T` is deprecated — run `valk fix`): a frozen cross-thread view.
  - All ordinary `+`/`~`/`-` fields are read-only and compiled as plain, LLVM-hoistable loads (zero atomic overhead).
  - Declare specific single-word fields with **`atomic`** when they must mutate atomically through an `imut T` view:
    ```valk
    class Metrics {
        + name: String                  // plain read-only load through `imut Metrics`
        + atomic hits: uint (0)         // atomic load/store/RMW through `imut Metrics`
        + atomic latest: ?imut Snapshot (null)
    }
    ```
  - Only single-word types (integers, floats, bools, enums, object/imut references) can be marked `atomic` properties; multi-word values (`String`, slices, structs) cannot.
- **Zero-copy publish moves:** fresh unaliased constructor calls, literals, and dead-after-publish locals move directly into `imut T`, `Lock[T].new(...)`, and `RwLock[T].new(...)` without deep cloning — including types holding raw resources or `_on_free()`. Aliased values are deep-copied on publish so no thread retains a mutable alias.
- **`clone x`** turns an `imut T` (or `locked T`) back into an ordinary mutable local copy.

## Mutable Shared State (`Lock[T]` and `RwLock[T]`)

```valk
class Stats {
    + count: uint (0)
    + items: Array[String] (.{})
}

let stats: Lock[Stats] = .new(Stats {}) !!
lock stats as s {
    s.count++
    s.items.append("ok")
}

let cache: RwLock[Stats] = .new(Stats {}) !!
lock cache as r {
    println(r.count)          // read-only locked view; multiple readers allowed
}
lock mut cache as w {
    w.count++                 // exclusive mutable locked view
}
```

- `locked T` views cannot escape the `lock` block (cannot be returned, captured, stored in globals/fields, or passed to coroutines). Use `.clone()` to take an independent copy out.
- Waiting on `Lock` / `RwLock` / `Channel` yields cooperatively to other coroutines on the same thread.
- Locks are non-reentrant; `lock` releases automatically on `return`, `throw`, and `!>`.

## Synchronization Primitives (`use valk.sync`)

- **`shared` globals:** Process-wide globals read as `imut`/atomic (`global` is thread-local!).
- **`sync.Once`:** Zero-initializable one-time init: `shared init: sync.Once (.{})`.
- **`sync.Lazy[T]`:** Thread-safe lazy initialization.
- **`sync.Channel[T]`:** Bounded/unbounded cross-thread & cross-coroutine channels.
- **`sync.WorkDeque[T]`:** Lock-free Chase-Lev work-stealing deque for parallel task schedulers.
- **`sync.WaitGroup`**, **`sync.CancelToken`**, **`sync.Semaphore`**, **`sync.ConcurrentMap`**, **`sync.delay(ms)`**.
- **`$atomic` classes:** Classes whose values are always shared (`class Counter $atomic { ... }`), like `Lock`, `Channel`, and `WaitGroup`.
