# Unsafe Boundary & C FFI in Valk 0.12

Valk is designed so ordinary and high-performance code stays completely safe. Only drop into unsafe code for C/OS FFI bindings or a hotspot proven by benchmarks where safe Valk cannot match performance.

## Complete List of Unsafe Constructs

### 1. Constructs gated by `@unsafe`
- Calling any function declared with `@unsafe` (e.g., `String.data_cstring`, `mem.free`, `extern fn` taking `ptr`)
- Passing a `ptr` argument to a function or converting `ptr` to `*T`
- Unbounded pointer indexing/offsets (e.g. `raw_ptr[i]`)
- Uninitialized reference slices `[RefType]{ null x n }`
- Writing raw internal storage fields of `array` / `slice` types

Always use **scoped** `@unsafe` (never deprecated bare `@unsafe` at function top):
```valk
let rc = @unsafe(c_call(arg))        // expression or single-call statement
@unsafe : p[0] = v                   // single statement
let h = @unsafe { <- open_raw() }    // block or value scope (null narrowing escapes)
```
Never pass `valk build --ignore-unsafe` to silence safety errors.

### 2. `@`-Prefixed Escape Hatches (Unsafe WITHOUT Requiring `@unsafe`)
Even though the compiler does not require an enclosing `@unsafe` block for these tokens, **they bypass safety checks** and should be avoided in normal code:
- `@cast(T)` — unchecked type/pointer/constness/view reinterpretation (can break `imut T` / `locked T` guarantees). Use `f64.to_bits()`/`f64.from_bits()` for float bit-punning and `.to(T)` for checked conversions.
- `@ref(x)` — takes a raw `*T` address with no lifetime tracking. Use safe `&x` borrows instead.
- `@ptrv` / `@memcpy` / `p.@offset(bytes)` — unchecked raw memory load/store/copy/pointer arithmetic. Use safe slices, `mem.copy`/`mem.clear`/`mem.fill` on slices, and `$load`/`$store` for SIMD.
- `@shared` global — unsynchronized process-wide mutable global (data race hazard). Use `shared` global + `imut T`, `Lock[T]`, `RwLock[T]`, or `sync.Once`.
- `@undefined` — leaves struct/class fields uninitialized in an initializer. Initialize fields explicitly unless benchmarking proves otherwise.
- `@threadsafe` — opts a method out of the compiler's data-race checker. Only use when the method performs verified internal synchronization (e.g., locking a mutex or using atomic intrinsics).
- `@ignore_access` — bypasses visibility modifiers (`-`, `~`). Do not use in application code.

### 3. Raw Pointers & Manual Memory (`use valk.mem`)
- Types: `ptr` (untyped raw address), `*T` (single-element raw pointer), `*[T]` (multi-element raw pointer), `cstring`.
- **Critical GC rule:** The garbage collector **never** traces raw pointers. Storing a GC object address in `ptr`/`*T` does not keep it alive; you must keep an owning GC reference alive for the entire duration the raw pointer is used.
- Manual allocation (`mem.alloc`, `mem.calloc`, `mem.new[T]`, `mem.free`): pair with `defer @unsafe(mem.free(p))` or a class `_on_free()` finalizer.
- Bridging raw buffers to safe slices: use `mem.view[T](p, n)` / `mem.view_mut[T](p, n)` to obtain non-escaping `local &[T]` / `local mut &[T]` slices over unmanaged memory rather than constructing slice headers manually.

## C FFI (`extern`, `link`, `export`)

```valk
link "mylib"                      // libmylib.so / .a / .dylib / .dll
// link static "mylib" | link dynamic "mylib" | link ":exact.a"

struct Vec3 { x: f32, y: f32, z: f32 }  // C-compatible layout

extern fn vec3_scale(v: Vec3, s: f32) Vec3;
extern fn vec3_normalize(v: *Vec3) void;
extern fn printf(fmt: cstring, ...) i32;  // C variadics allowed on extern fn only

fn use_c() {
    let v = Vec3 { x: 3, y: 4, z: 0 }
    vec3_normalize(&v)
    @unsafe : printf("\%f\n".data_cstring, v.x)
}
```

Exporting Valk functions for C / native callers (`valk build ./src --lib -o libmylib`, or `--lib --static-lib`):
- Mark concrete, non-generic functions `export fn name(...) ...`.
- Arguments and return types cannot contain GC-managed data; use scalars, C-layout structs, or raw pointers.
