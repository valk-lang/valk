# Safe Performance & SIMD in Valk 0.12

Always write idiomatic safe Valk first and verify bottlenecks with `valk bench` or profiling before adding complexity or `@unsafe`.

## Choosing Types & Memory Layouts

- **`struct` vs `class`:** `struct` is stored inline on the stack or inside arrays/classes (zero GC allocation, copied by value). `class` is a GC-managed heap object passed by reference. Use `struct` for small records, coordinates, tokens, and keys.
- **`local struct`:** Stack-only struct that can hold `local &[T]` / `local &T` borrows with zero heap allocation and static non-escaping guarantees:
  ```valk
  local struct Line {
      key: local &[u8]
      value: local &[u8]
  }
  fn parse_line(text: local &[u8]) Line {
      let colon = text.index_of_byte(':') ! text.length
      let rest = colon < text.length ? colon + 1 : colon
      return Line { key: text.view(0, colon), value: text.view(rest, text.length - rest) }
  }
  ```
- **`Arena[T]` and `Link[T]`:** Ideal for trees, ASTs, graphs, and grids. Stores all nodes in one contiguous block (1 GC object instead of millions) with 4-byte `Link[T]` handles (including `?Link[T]`). Use `let view = nodes.view()` in read-only loops:
  ```valk
  struct Node { value: int, left: ?Link[Node] (null), right: ?Link[Node] (null) }
  let nodes = Arena[Node]{}
  let leaf = nodes.add(Node { value: 2 })
  let root = nodes.add(Node { value: 1, left: leaf })
  nodes.ref(leaf).value = 3
  ```
- **Collections:**
  - `Array[T]`: call `arr.reserve(n)` upfront; use `&arr[i]` or `each arr as &item` / `mut &item` to avoid copying structs; use a flat 1D `Array[u8]{ 0 x width * height }` indexed by `x + y * width` instead of nested arrays.
  - `Deque[T]`: O(1) push/pop at both ends (never `Array.prepend` or `Array.pop_first` in loops).
  - `FlatMap[K, V]`: open-addressed hash map with better cache locality than `HashMap` for hot lookups.
  - `Pool[T]`: object pooling for reusable buffers/state across requests.

## Zero-Allocation Text, Bytes & Formatting

- Accept **`local &[u8]`** for read-only byte/text inputs; callers pass `String`, `ByteBuffer`, slices, or `[u8 x N]` stack arrays without copying.
- Use **`_in(out: local mut &[u8])`** when output size is bounded (writes into a stack `[u8 x N]`) and **`_into(out: io.Writer)`** when streaming into a `ByteBuffer` or writer.
- Fast-path concrete writers inside `_into`:
  ```valk
  fn write_fast(out: io.Writer, text: local &[u8]) uint !io.IoError {
      match out {
          ByteBuffer as buf => { buf.write(text); return text.length }
          default => return out.write(text) !>
      }
  }
  ```
- Avoid intermediate `String` allocations when writing into a `ByteBuffer`:
  - `buf.write_uint_ascii(n)`, `buf.write_int_ascii(n)`, `buf.write_f64_ascii_shortest(x)`
  - `buf.write(s.view(off, len))` instead of `buf.write_string(s.range(off, len))`
  - `buf.into_string()` instead of `buf.to_string()` when transferring ownership
- Use constrained generics `fn encode[W is io.Writer](out: W)` to monomorphize without interface boxing (especially for `struct` writers).
- Use `local fn(...)` for non-escaping callback parameters to avoid heap closure allocation.
- Use `json.Document.new()` + `doc.clear()` for fast repeated JSON parse/edit/encode without per-node GC churn.
- Use `fs.mmap(path)` (convertible to `&[u8]` and shareable as `imut fs.MappedFile`) and `fs.open_dir(path)` (`each_entry_in(buf, ...)`) for zero-copy file/directory scanning.

## Safe SIMD Vectors

Vector types (`u8x16`, `u8x32`, `u8x64`, `i32x4`, `i32x8`, `f32x4`, `f32x8`, `f64x2`, `f64x4`, `i64x8`, etc.) are completely safe, bounds-checked, and need no alignment:

```valk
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

Key safe SIMD builtins:
- `$splat[T](x)`, `$load[T](view, byte_offset)`, `$store(view, byte_offset, v)`
- `$eq`, `$ne`, `$lt`, `$gt`, `$lte`, `$gte` (return per-lane masks), `$select(mask, a, b)`, `$mask_bits(mask)`, `$count_ones(bits)`
- `$extract(v, i)`, `$insert(v, i, x)`, `$shuffle(a, b, i0, ...)`
- `$reduce_add`, `$reduce_min`, `$reduce_max`, `$reduce_and`, `$reduce_or`, `$reduce_xor`, `$bitcast[T](v)`
- `$lookup(table, indexes)` (requires `$target_ssse3` for 16 lanes or `$target_avx2` for 32 lanes on x86-64)
- `$clmul(a, b)` (carry-less multiply, requires `$target_pclmul`)

Runtime CPU dispatch (works even without `--cpu native`):
```valk
fn scan(data: local &[u8]) uint {
    if core.cpu_has(.avx2) : return scan_avx2(data)
    return scan_scalar(data)
}

fn scan_avx2(data: local &[u8]) uint $target_avx2 {
    // Compiled with AVX2; cannot be `$inline` or take/return vectors > 128 bits
    ...
}
```

## Build Flags & Profile-Guided Optimization (PGO)

```bash
valk build ./src --release -o ./app                   # O3 + LTO
valk build ./src --release --cpu native -o ./app      # Host CPU ISA (AVX2/NEON/etc.)
valk build ./src --release-fast -o ./app              # Fast parallel O3 without LTO
valk build ./src --release --stack-traces -o ./app    # Optimized with panic stack traces

# LLVM IR PGO
valk build ./src --release --prof-gen -o ./app-prof
LLVM_PROFILE_FILE=./app.profraw ./app-prof
llvm-profdata merge -o ./app.profdata ./app.profraw
valk build ./src --release --prof-opt ./app.profdata -o ./app
```
