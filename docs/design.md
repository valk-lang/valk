# Language design

This document defines the intended language and compiler model. It is a design
contract for the compiler, standard library, diagnostics, and generated ABI. It
is not a collection of independent syntax experiments.

Valk distinguishes value aggregates from reference objects. Structs and fixed
arrays are copied values, while classes are references. The language defines
its own syntax, GC, tagged unions, error handling, modes, `local` borrows, and
shared data that is copied when it is published.

## Goals

- Syntax must be parseable without resolving identifiers.
- Parsing and ordinary incremental builds should remain fast.
- Value and reference behavior must be predictable from the type.
- Safe code must not create dangling references or untracked GC pointers.
- Unsafe operations must be explicit and visually recognizable.
- The compiler should infer mechanical safety contracts when it can do so
  cheaply and deterministically.

## Compiler stages

The compiler separates syntax from semantic resolution:

1. Lex and parse declarations and raw function bodies.
2. Load packages and namespaces from `use` declarations.
3. Register named declarations, aliases, errors, traits, and extensions.
4. Resolve types and finalize aggregate layouts.
5. Parse and type-check function bodies when required.
6. Determine reachability and lower required functions to IR.
7. Generate objects and link only when the selected command requires them.

Syntax parsing may use grammar context, but never the resolved meaning of an
identifier. Semantic stages may resolve identifiers and specialize generics.

### Limits

Expressions, types and blocks may nest at most 1000 levels deep
(`MAX_NESTING`): the parser and the lowering recurse once per level on a
bounded coroutine stack, so deeper input is a compile error, never a crash.
The frontend also reports "nesting too deep" when its stack is nearly
exhausted, since the frames differ per construct. Left-associative operator
chains (`a + b + c + ...`) are lowered and emitted in a loop, and every 32nd
operator-hook call in a chain is bound to a slot, so their length is not
limited by nesting.

## Core type model

### Scalar values

- `bool` is one byte.
- Signed integers: `i8`, `i16`, `i32`, `i64`, and pointer-sized `int`.
- Unsigned integers: `u8`, `u16`, `u32`, `u64`, and pointer-sized `uint`.
- Floating-point values: `f32`, `f64`, and pointer-sized `float`.
- `void` represents no value.

Scalar values are copied by value.

### Numeric operations

Integer addition, subtraction, multiplication, negation, increment, and
decrement wrap modulo the width of their result type. This applies to both
signed and unsigned integers and does not require runtime overflow checks.

An operation's type comes from its operands alone; the type of the variable,
argument, or return it feeds never widens or narrows the operation, so `i8 +
i8` wraps to `i8` before it is stored in an `i16`. A number written in the
source has no type of its own: an integer literal is `int`, or `uint` when it
exceeds `i64.$max`, and a negative literal is never unsigned. Such a literal
adopts the type of the other operand when its value fits, else the hinted
destination type when it fits, else it keeps `int`; a float literal takes the
width of the other float operand. A literal, or an expression built only from
literals, that does not fit its type is a compile error rather than a wrapped
value, while constants that already have a type (`u8.$max + 1`, enum values,
`255.to(u8) * 3`) wrap exactly like runtime values.

Integer division and remainder truncate toward zero. A zero divisor, and for
a signed type the minimum value divided by `-1` or its remainder taken with
`-1`, panics at runtime with a message naming the location; the process does
not trap. A literal divisor needs no runtime check. A violation known at
compile time is a compile error.

The shift amount must be non-negative and less than the bit width of the left
operand. A statically invalid shift is a compile error; a dynamically invalid
shift panics at runtime like a zero divisor. A literal amount needs no runtime
check.

Integer narrowing retains the least-significant bits. Signed and unsigned
conversions preserve that bit pattern, extending with the source type's sign or
with zero when the destination is wider.

An operation that mixes a signed and an unsigned operand widens both to the
signed type of twice the wider operand's size, so `u8 255 == i8 -1` is false.
At the pointer width there is nothing wider: the unsigned operand converts to
signed and its bit pattern decides, so `uint.$max == -1` is true.

Floating-point addition, subtraction, multiplication, division, and comparisons
follow IEEE 754, including its rules for infinities, signed zero, and NaN.
Floating remainder is `x - trunc(x / y) * y`, so a nonzero result has the sign
of `x`. Converting a finite, representable float to an integer truncates toward
zero. The conversion saturates: NaN becomes `0`, and infinity or a value
outside the destination integer's range becomes the nearest representable
bound.

`bool` converts explicitly to numeric types as `0` or `1`. Numeric values do
not convert to `bool` through `.to(bool)`; code must state the intended
condition with a comparison. Conversion hooks may still return `bool`.

### Value aggregates

The following types have inline storage and are copied by value:

- Fixed arrays: `[T x N]`.
- Tuples and multiple values: `(T1, T2, ...)`.
- `struct` values.
- Tagged unions.
- Closures, represented as a function pointer and an optional environment
  pointer.

Copying a value aggregate copies its fields. It does not recursively clone
referenced class or array objects stored in those fields.

```valk
struct Point {
    x: int
    y: int
}

fn move(point: Point) Point {
    point.x++
    return point
}
```

`Point` has no object identity: assignment creates an independent value copy.
If it contains a class reference, the reference is copied and both structs
refer to the same class object.

### Reference types

The following types have reference identity and are assigned by reference:

- `class` values.
- `Array[T]`.
- Interface values.
- Coroutine handles.
- Non-inline/manual pointers to structs.

Reference values are non-null by default. Use `?T` when `null` is valid.

### Classes

Classes are GC-managed reference types. A class initializer allocates an object
and evaluates its property initializers before publishing the resulting
reference.

```valk
class User {
    name: String
    age: uint (0)
}

let first = User { name: "Ada" }
let second = first
second.age = 37 // also observable through first
```

Class assignment copies the reference, not the object. Deep copying is only
performed by an explicit clone operation or user-defined clone hook.

### Structs

Structs are inline value types with fields in declaration order. Local structs
normally live in their containing stack frame, class, array, or aggregate.

```valk
struct Header packed {
    kind: u8
    length: u32
}
```

`packed` suppresses normal padding between fields. Pointers to structs and
manual heap allocation are unsafe facilities; the value type itself is safe.
A struct initializer always creates an inline value; an expected pointer type
does not implicitly change it into a heap allocation. Typed manual allocation
uses `mem.new[T]()` and must eventually be released with `mem.free`.
A struct may contain GC references, in which case its containing storage is
walked using the struct's generated GC layout.

A struct cannot contain itself inline, directly or through another inline
aggregate. Recursive structures must use a class, array, nullable reference,
or explicit pointer indirection.

### Fixed arrays, arrays, and slices

Valk distinguishes three sequence categories:

| Type | Storage | Copy behavior | Resize |
| --- | --- | --- | --- |
| `[T x N]` | Inline elements | Copies all elements | No |
| `Array[T]` | GC-managed reference to `&[T]` storage | Copies the reference | Yes |
| `&[T]` | Owned borrow of fixed-size storage | Copies the borrow | No |
| `mut &[T]` | The same borrow, writable | Copies the borrow | No |
| `String`, `slice X of T` | `&[T]` with a class attached | Copies the borrow | No |

Fixed arrays store their elements inline. `Array` is a GC reference type that
owns resizable element storage. That storage is an `&[T]` block: a header
with the slot count followed by the elements, traced by the block itself. The
array is `{ data, size, length }`: `data` is the block, `size` its slot count,
and the elements start at the block's storage header offset. Growth
allocates a new block and registers the elements there as well; the old block
stays alive only while something else, such as a view, still holds it. Every
operation that drops an element clears its slot, so the array never keeps a
removed element reachable.

`&array[i]` borrows one element as `&T` with the storage block as owner, and
the same works on named slices; `&view[a..b]` borrows a range of an
`&[T]` as `&[T]`. A class `$offset` or `$range` hook takes precedence for
`value[i]` and `value[a..b]`, and a `$view` hook for `&value[a..b]`, which is
how `&array[a..b]` reaches `array.view(start, length)`: it
returns an `mut &[T]` over the array's block without copying. The view shares the elements it covers, observes in-place
writes through the array, and survives the array growing because it keeps the
block it was taken from. A view keeps its whole block alive, including slots
past the elements it covers. `array.range(...)` copies into a new array.

Fresh slice storage comes from the language itself. `[T]{ a, b, c }`
allocates from a list and hands back the `mut &[T]` that owns the elements.
`[T]{ v x n }` repeats `v` `n` times; `n` may be any runtime value. Both
allocate exactly once and never need `@unsafe`. `[T]{ null x n }` leaves the storage
zeroed, which is safe when all-zero bytes are a valid `T` (numbers, and
aggregates of them) and requires `@unsafe` otherwise, because a zero slot of a
reference type is an empty slot. `[T]{ owner: o, data: p, length: n }`
describes existing storage and always requires `@unsafe`; it is how the
library builds views such as `array.view` and `buffer.spare`. The count
belongs to the value, never to the type: `[T x N]{ a, b }` is a fixed array,
an inline aggregate whose length `N` is part of its type. In a fixed-array
initializer one entry is one element, exactly as in the initializer of a
dynamic array: a value of the element type fills one slot, so a whole tuple
element is written as it is (`[(u8, u64) x 1]{ pair() }`) and a tuple never
spreads over several slots. `v...` evaluates `v` once and copies it into the
remaining slots;
a constant fill lowers to one `memset`, and `S{}` leaves a zero-filled array
field to the zeroing of the whole struct. Copies of plain aggregates larger
than 64 bytes are `memcpy` calls, never first-class LLVM aggregates, whose
lowering is per element. A fixed array is limited to 1 GB. The methods of
`&[T]` live in `extend &[T] { ... }` blocks in the core library, and the
compiler declares the type they extend; there is no class named `Slice`.

A `slice X of T` class is an `&[T]` with a name attached: the same three words
(`owner`, element pointer, `length`), the same GC handling, and the same
bounds policy. `String` is the one in the core library. The name is a
promise that only the class itself can make, so conversions run one way: a
named slice converts implicitly to `&[T]`, and a writable one to `mut &[T]`,
but no bare view ever becomes a named slice, and two different names never
convert to each other. `@cast` is the only way through. `String` storage
always carries a terminating zero byte so `data_cstring` is valid, which an
arbitrary `&[u8]` cannot promise; and a string is immutable, so it only ever
converts to a read-only view.

A bare borrow only reads. `&T` and `&[T]` are read-only views of their
storage; `mut &T` and `mut &[T]` are the writable forms, with the same words
and the same lifetime rules. `mut` and `local` are modifiers written before
the ampersand, and they compose: `mut` allows writes, `local` marks a frame
borrow that cannot escape, so `local mut &T` is the writable non-escaping
form and `local &T` the read-only one.

The `&` operator is the only borrow form: `&storage` borrows the storage as
writable as the storage allows, so a writable local yields `local mut &T`.
Behind a read-only view, on a capture, or on an `$immutable` slice, `&`
yields the read-only form instead; there is no `&mut` operator. Read-only-ness
then only widens at use sites, since a writable borrow converts to a read-only
one implicitly and never back.
A named slice declared `slice X of T $immutable`
is read-only in the same way everywhere outside its own class: no element
assignment, no writable re-borrow, no `$offset_assign` hook, no conversion to a
writable view, and methods that write to their receiver are rejected. The
class's own methods may still write through unsafe pointers to build values.
`String` is declared that way, which is what makes strings immutable. A writable borrow converts to the read-only one
implicitly and never back, except through `@cast`; `String` converts only to
`&[u8]`, and `String.view` hands out `&[u8]`. Through a
read-only borrow, assignment to the storage or to an inline aggregate inside
it, `++`, writable re-borrows (`&` behind a read-only view stays read-only),
and methods that write to their receiver are
compile errors. A class object reached through a borrow is an ordinary object:
`ref.field = x` on `&Box` writes the object, not the borrowed slot. A bare
`&[T]` offers only the methods that read; a borrow handed back by a
method on a read-only borrow is read-only too. `local &T` and `local mut &T`
stay the exclusive frame borrows: a writable one is written `local mut &T`.
Functions that only read take `&[u8]`,
so string literals and shared strings pass to them without a copy; functions
that fill a buffer take `mut &[u8]`. `[u8]{ 0 x n }` owns fresh fixed-length
storage, while `slice.view(offset, length)` creates a bounded alias of
existing storage without allocating or copying elements.

Indexing has one policy for every native sequence. A class hook comes first:
`$offset`, `$offset_assign`, `$range`, and `$view` on the class define the operation
when present, which is how `String[i]` answers 0 past the end. Without a hook
the compiler emits the native access, which checks the index against the
length and panics when it is out of bounds. A native read of a non-nullable
reference element also panics when the slot is empty: storage can be
zero-filled or cleared by a removal, and the language never hands out an empty
slot as a valid reference. This applies to `Array[T]`,
`&[T]`, named slices, and named unbound pointers alike. The `get` and `set`
methods remain the fallible forms that return `LookupError`. For assignment,
`Array[length] = value` appends. Fixed arrays use checked inline indexing and
reject a known invalid index at compile time.

```valk
let fixed: [int x 3] = { 1, 2, 3 }
let values = Array[int]{ 1, 2, 3 }
let first_two = values[0 .. 2]
```

### Functions, function pointers, and closures

Function declarations use an optional return type and optional error type:

```valk
fn parse(text: String) int !ParseError {
    // ...
}
```

Callable type syntax is:

- `fn(A, B)(R1, R2 !Error)` for a closure-compatible callable.
- `fnptr(A, B)(R1, R2 !Error)` for a raw function pointer.
- `co(R1, R2 !Error)` for a coroutine returning values when awaited.

Multiple return types and the optional error type appear inside the return
parentheses. `()` means no return value, and `(!Error)` means error-only.

A tuple value is a single value: one name holds it whole, and it may be passed,
returned, compared, and stored, including as an array element or a property.
Naming several variables for a tuple destructures it into its members in order,
and `_` discards a member:

```valk
fn pair() (String, int) { return ("a", 1) }

let whole = pair()          // the tuple value
let text, number = whole    // destructures it
let first, _ = pair()       // only the first member
```

`each ... as ...` splits a tuple value across the names, which is how map
iteration exposes value, key and index. Over a sequence of tuples, one name
holds each element whole (so generic code's `each items as item` gets the
element), several names split it and must name every member, and
`each ... into ...` binds the element whole with an extra trailing name for the
index:

```valk
each pairs as pair { }                 // the pair value
each pairs as left, right, index { }   // split, with the element index
each pairs into pair, index { }        // the pair value, with the index
```

A closure is an inline two-word value:

```text
{ function: fnptr, environment: ?GcPtr }
```

Capture-free functions have a null environment and may convert to `fnptr`.
Captured values live in a GC-managed environment. A raw function pointer does
not carry an environment and cannot represent a capturing closure.

Capture is by value: creating the closure copies each captured variable into
the environment, so the closure never observes later assignments to the
variable and the variable never observes writes made by the closure. Writes to
a captured variable inside the closure body are therefore rejected: assignment,
compound assignment, `++`/`--`, and stores into inline storage the capture
holds, such as a field of a captured struct or an element of a captured fixed
array. So is anything that would write that storage indirectly: a writable
borrow of it (`&` yields a read-only borrow of a capture), passing it to a
`mut &` or `local mut &` parameter, and calling
a method that writes its receiver on it. Read-only borrows and reads remain
allowed. Writes through a captured reference (`obj.count++`) reach the shared
object and are allowed. An atomic closure cannot capture non-atomic managed
data, so an `atomic fn` never carries a private copy of mutable state that
looks shared.

A capture is a use of the variable. Capturing a variable whose graph was
already published as `atomic` is rejected like any other use after
publication, and capturing links the variable's graph to the world so it cannot
be published afterwards.

`object.method` on a struct that lives in the frame binds a stack borrow as
the receiver, and the callable inherits the frame rules of that borrow: it may
be called and passed to callees that do not keep it, but not stored, returned,
or handed to a coroutine. `co` on such a callable is rejected directly, through
a local, and through a parameter: `co f(...)` inside a function makes `f`
escape, so passing a frame-bound method for `f` is an error at the call site.

A failed coroutine keeps its error's payload with its results, and `await`
restores it, so other coroutines throwing on the same thread cannot overwrite it.

### Interfaces

Interfaces describe method and getter requirements. Only classes implement
interfaces. A class-to-interface conversion is implicit when the class
implements the complete interface contract.

```valk
interface Printable {
    fn text(prefix: String) String;
}

class User is Printable {
    name: String

    fn text(prefix: String) String {
        return prefix + this.name
    }
}
```

Valk interface values are two-word values containing:

```text
{ object: GcPtr, vtable: ptr }
```

The object field keeps the concrete class alive. Vtables are static, and method
slots are assigned in interface declaration order. `value is_a Type` checks
the concrete class stored in an interface value. Interface methods cannot be
generic, and an implementation must match argument types, return types,
getter/function form, variadic behavior, and error type exactly.

### Tagged unions

A tagged union stores exactly one value from a closed set of alternatives:

```valk
union Value : String | int | bool {
}

fn describe(value: Value) String {
    return match value : String {
        String as text => text
        int as number => "number: %number"
        bool as enabled => enabled ? "enabled" : "disabled"
    }
}
```

The current tagged-union ABI uses:

```text
{ tag: u8, padding to byte 8, payload: largest alternative }
```

- A union may contain at most 256 distinct alternatives.
- Tags are assigned from `0` through `255` in canonical type-identity order.
- The payload has enough size and alignment for the largest alternative.
- The complete union receives the required tail padding.
- GC walking inspects the active tag.
- Recursive inline alternatives are rejected.
- Tagged unions are not allowed directly in `extern` or `export` signatures.

Anonymous union types use `A | B`. A named union may also define methods and
getters. Nullability is represented separately with `?` rather than by adding
an implicit union alternative:

- A declared `null` alternative is a real alternative with an empty payload: it
  has its own tag and the union itself is not nullable. `isset` on the union is
  false while that alternative is active, and true otherwise. `null` converts
  to that tag, and a `?X` converts to the union when `X` is an alternative
  (missing selects the `null` tag).
- `?U` adds the outer missing state on top, so `isset` on a `?U` tests only the
  outer state: it stays true when the stored union holds the `null` alternative.
  `u ?? fallback` yields the stored union even when it holds the `null`
  alternative.
- An alternative cannot itself be nullable (`?int | String` is rejected); the
  whole union is made nullable with `?` instead.
- In a `match` on `?U`, the `null` case covers both the missing value and the
  `null` alternative, so exhaustiveness works without a second null syntax.
- After a `null` case, the remaining arms see the subject as non-null, the same
  way an `isset` check narrows a declaration.

### Enums

Enums are named constants over an underlying type. The default underlying type
is `int`.

```valk
enum Status {
    pending       // 0
    complete (2)  // 2
    running       // 1
}

enum Header: String {
    json ("application/json")
    text ("text/plain")
}
```

An implicit integer value is the smallest non-negative value not already used
by an earlier implicit item or an explicit integer literal anywhere in the
enum. Explicit duplicate values are allowed. Non-integer enum items require an
explicit value.

Enum items with the same underlying value are aliases and cannot be
distinguished at runtime. A match case handles every alias for that value, and
a later case with the same value is rejected as duplicate and unreachable. A
`default` case may be omitted when the compiler can prove that the match covers
every distinct declared value. If any declared value or case cannot be resolved
at compile time, the match must include `default`. Values created through
unsafe casts do not affect exhaustiveness.

The underlying type does not implicitly convert to the enum, and `.to(Enum)`
cannot manufacture an enum value. `.@cast(Enum)` remains the unsafe escape
hatch. A `$to` or `$auto` conversion hook may return a declared enum value.

### Modes

A mode is a distinct named view of an existing named type. It preserves the
base representation and is implicitly compatible with the base type in both
directions, while allowing methods and operator hooks to be replaced.

```valk
mode Path for String {
    fn add(part: String) Path {
        // ...
    }
}
```

A mode cannot add stored properties. Member lookup checks the mode first and
then falls through to the base type. Nested modes ultimately use the original
base representation.

Mode identity is preserved during overload and hook selection. An overload
whose parameter exactly matches the static type passed at the call site wins
over one that matches only through mode/base compatibility.

Generic arguments are invariant and do not inherit mode compatibility.
Specializations retain distinct identities because their methods and hooks may
differ. Consequently, `Array[Mode]` is not compatible with `Array[Base]` in
either direction, and `HashMap[Mode, V]` is not compatible with
`HashMap[Base, V]`. Converting a hash map between those types could otherwise
make entries unreachable when the mode supplies different equality or hashing.

## Nullability

`T` is non-null unless its type inherently represents no value. `?T` permits
`null`.

- Nullable pointer-represented types use a null pointer as the empty state.
- Nullable closures use a null function pointer as the empty state.
- Nullable inline values use a presence tag plus the inline payload.
- Flow checks such as `isset(value)` narrow `?T` to `T` on the proven path.
- `value ?? fallback` evaluates and returns `fallback` only when `value` is
  null.

- A `struct` declared `$null_zero` holds exactly one integer property, and `?T`
  is the same integer with all-zero bytes as the empty state, so it takes no
  extra room and zero-filled storage reads as `null`. `Link[T]` is one.

The compiler must not erase nullable state until control-flow analysis proves
the value non-null.

## Borrows and raw pointers

### Borrows

Valk has two borrow forms. Both are safe: neither can dangle, and neither
requires the programmer to track lifetimes. They share one layout; what
differs is where the storage may live and whether the borrow may escape. The
`mut` and `local` modifiers are written before the ampersand and compose:
`mut` allows writes, `local` keeps the borrow inside its frame.

| Type | Layout | Kept alive by | May be stored or returned |
| --- | --- | --- | --- |
| `local &T` | `{ owner: ?GcPtr, adr: ptr }` | The frame, or `owner` when set | No |
| `local &[T x N]` | `{ owner: ?GcPtr, adr: ptr }` | The frame, or `owner` when set | No |
| `local &[T]` | `{ owner: ?GcPtr, adr: ptr, length: uint }` | The frame, or `owner` when set | No |
| `&T` | `{ owner: ?GcPtr, adr: ptr }` | Its own `owner` field | Yes |
| `&[T]` | `{ owner: ?GcPtr, adr: ptr, length: uint }` | Its own `owner` field | Yes |

#### Stack borrows

`local &T` borrows storage for the rest of the frame: an inline local, an
argument, a temporary aggregate, or, through another borrow, storage inside a
GC object. `&local` produces it with a null owner; `&ref.prop` through a
`local &T` produces it with that borrow's owner word. A stack borrow follows
the frame rules:

- May be stored only in local variables and passed only to `local` parameters.
- Cannot be stored in a class, array, map, global, interface adapter, or closure.
- Cannot be returned, except as a `local` result made from the parameters.
- Is handed to a raw-pointer parameter only under `@unsafe`: the callee may keep it.

A function with a `local` result (`fn tail(d: local &[u8]) local &[u8]`) hands
back part of what it was lent. Its body may only return storage reached through
its parameters, checked at each `return`. At the call the result is `local` when
any argument for a `local` parameter (the receiver included) may be frame
storage, and the owned type otherwise: the borrow carries the owner words of
the arguments it came from. Methods of mutable slices take their receiver as a
`local` borrow; one marked `$owned` keeps the owned receiver and cannot be
called on frame storage. A struct method bound as a closure to frame storage
cannot be passed on; bound to a struct inside an object, it carries that
object's owner word.
- May cross a coroutine suspension point when its stabilized storage is
  retained in the coroutine frame.

A stack borrow is read-only unless declared `local mut &T`: without `mut` it
only reads, with `mut` it may be written through.

Taking a stack borrow makes the local addressable. The compiler uses native
stack storage when the function is proven not to suspend. If the function may
suspend directly or through a call, address-taken inline locals use stable
storage so their addresses remain valid while another coroutine uses the
execution stack.

`local &[T x N]` is the bounded form; its length is part of the type and
indexing is checked against it, so it keeps the two-word layout.
`local &[T]` is the unbounded form: the same three-word layout as `&[T]`
(`{ owner, adr, length }`), only the escape rule differs.

Struct method receivers are stack borrows: `this` is `local mut &T`. Calling a
method on a struct that lives inside a GC object hands the method that
object's owner word, so a store to a managed field through `this` updates the
owner's bookkeeping. A method called on a frame local or through a raw
pointer gets a null owner and a plain store.

#### Owned borrows

`&T` is an owned borrow: a fat reference whose `owner` names the GC allocation
that contains the storage. The collector walks `owner` and ignores `adr`.
Because the heap does not move objects, `adr` stays valid for as long as
`owner` is reachable, so the borrow needs no lifetime tracking and may live
anywhere a GC reference may live: class properties, arrays, globals, closures,
return values, and coroutine frames.

`&obj.prop` on a GC object produces `&T` with `owner` set to that object, and
so does `&ref.prop` through another owned borrow. A property of inline
aggregate type converts implicitly, as in `let p: &Payload = owner.payload`.
The members of `&T` are the members of `T`, read through the address. When
`T` is itself a reference type, such as a class, the borrow names the slot
that holds the reference: `ref.label` and `ref.method()` read the object out
of the slot first, while `ref[0]` addresses the slot, so `ref[0] = other` and
`ref[0] = null` replace what the owner holds with the owner's bookkeeping.

`&[T]` is the sequence form: an owned borrow plus a visible length, without a
class. Indexing and ranges are checked against `length` and panic when out of
bounds. `each` iterates it natively. It converts from `&[T x N]`, from a fixed
array inside an owner, and from any `String` or other named slice value: the
named slices are `&[T]` with a class, so the conversion is a retype.

An owned borrow is an alias into `owner`, and its owner word is part of the
borrow value, so it keeps `owner` alive wherever it is stored. Borrowing
`atomic T` data remains an error.

#### Null owner

`owner` is nullable, and null means nothing owns the storage. For `local &T`
that includes frame storage. For `&T` safe code produces a null owner only
for permanent storage: globals and other static data. Unsafe code may build
an `&T` from a raw pointer with `.@cast(&T)`, which yields a null owner over
memory whose lifetime the programmer manages. A `local &T` does not convert to
`&T`, because its null owner may stand for a frame, and the compiler reports
the missing owner instead of the old "cannot be stored" errors.

#### Conversions

- `mut &T` converts to `local mut &T` in place; the layouts are the same and
  only the escape rule changes. The same holds for the read-only pair: `&T`
  converts to `local &T` in place.
- `local &T` does not convert to `&T` or `&[T]`.
- `&[T x N]` converts to `&[T]`; `[T x N]` storage with an owner converts to
  either.
- A raw pointer converts to `local &T` implicitly, as before, and to `&T` only
  through explicit `.@cast(&T)` under `@unsafe`.
- Every writable borrow converts to `ptr` and to a matching `*T`; a bounded
  `*[T x N]` takes exactly its own length. Read-only storage becomes a raw
  pointer only under `@unsafe`. A raw pointer taken from a `local &T` keeps
  the frame rules: it may be passed to a pointer parameter but not stored.
- `?&T` uses a null address as its empty state and costs no extra word.
  Equality on borrows compares addresses.

The convention that follows: a function that only reads takes `&T`, a
function that writes but does not keep the borrow takes `local mut &T`, and one
that may store it takes `mut &T`. Callers may pass a writable owned borrow to
any of them.

#### Owners are fixed-size

An owned borrow points into its owner's storage, which must not relocate.
Valid owners are class objects, and structs or fixed arrays inlined in them,
plus slice and `String` storage, and the storage blocks of arrays. An
element borrowed out of an `Array[T]` names the block as its owner, so it
stays valid when the array grows, although it then points into the old block.

#### Stores through borrows

A store through any borrow whose target holds managed references runs the
owner's ownership bookkeeping when `owner` is set and a plain store when it
is null. The check is a runtime test of the owner word, so it holds across
function boundaries and struct method receivers. The same applies to
`sequence[i] = value` and `storage.prop = value` on inline storage that lives
inside a GC object. Reads of managed elements through any borrow or fixed
array strip the collector's tag bits.

Internally, every read or write through a borrow goes through its address as
a one-word value that the user cannot name; the fat borrow itself is only
copied, passed, and stored.

#### Not done here

Allocating class objects in the frame when escape inference proves they do not
escape is a separate optimization. Promoting a frame-allocated object to the
heap at the moment it escapes is rejected: raw pointers and existing borrows
may already hold the frame address, and rewriting them would require a moving
collector for frames.

### Checked variants

The compiler infers no effects across functions. When a call needs to know what
a method does with its receiver, the method's body is type-checked again with
the receiver as the call sees it: as an `atomic` or `locked` view, or read-only
for a struct or slice method called on read-only storage, an element copied out
of an array, a temporary, a captured variable or an enum value. A store in that
variant, or in a method it calls on the same receiver, is an error reported at
the call. A read-only variant is only checked, never emitted; the call runs the
ordinary method. Hooks that store through raw memory (`$offset_assign`,
`$append`, `$set_key`) are marked as mutating and never run on a view. Lending
and sharing are type rules, and the compiler keeps no ownership or uniqueness
analysis.

**What checks the checks.** `tests/probe/gen.py` runs every rule under every
syntax form an expression can take (value scopes, ternaries, tuples, `??`, calls,
generics, handlers, structs, classes, loops, `match`, interface calls,
recursion, coroutines, nested forms). A refusal rule's safe program must build
and its unsafe one must not; a copy rule's program must build and print the
value that shows the copy was made. In `GC_DEBUG` builds the shared collector
panics when shared data refers to an object that is not shared.

A package is identified by its directory, not by the alias that refers to it.
Two dependencies that share an alias but resolve to different directories are
separate packages with separate types, interface adapters and allocator pools;
a package under the main package is keyed by its path relative to it and a
package outside it by the chain of dependency names that reached it, which
keeps the emitted IR independent of where the project is checked out.

A dependency alias that shares its name with a namespace of the using package
is a compile error: the `use` names the dependency, so the local namespace
would be silently unreachable.

### Raw pointers

Raw pointer types are `ptr`, `*void`, `*T`, and bounded forms such as
`*[T x N]`. They have no ownership and are not GC roots.

Raw-pointer operations are unsafe even when expressed with ordinary operators.
`@ref(value)` creates a raw pointer whose lifetime the programmer must enforce.
Integer-to-pointer conversions are never implicit and require
`value.@cast(ptr)`. A raw `ptr` converts implicitly to pointer-sized `uint`,
which preserves every address bit; conversions to other integer types remain
explicit. Dereferences that cannot be proven safe use explicit unsafe
operations. `pointer.@offset(bytes)` computes an address offset without
converting the integer offset itself to `ptr`.

Raw pointers may erase to `ptr`, and a bare `ptr` may acquire either a raw `*T`
element type or a `local &T` borrow type. Converting any raw pointer to an owned
`&T` requires explicit `.@cast(&T)` and yields a borrow without an owner.

Bitwise `ptr & integer`, `ptr | integer`, and `ptr ^ integer` operations retain
the pointer type. Assigning such a result to `uint` uses the same one-way
implicit conversion.

The GC never walks arbitrary raw pointers. Converting a GC reference to a raw
pointer does not keep the object alive; safe code must retain the owning GC
reference for as long as the raw pointer is used.

## Cross-thread views

### `imut T` (and legacy `atomic T`)

`imut T` is the preferred transitive view for data published across threads (`atomic T` is deprecated in favor of `imut T` plus explicit `atomic` fields). No safe conversion turns an `imut T` back into ordinary mutable `T`; `value.@cast(T)` is the explicit unsafe way back, and `clone x` makes an independent ordinary copy. Through `imut T`, all ordinary `+`, `~`, and `-` fields are read-only and use plain, LLVM-hoistable loads; only properties explicitly declared `atomic` (single-word numbers, bools, enums, or `imut` object references) may be mutated atomically through the view. Under the deprecated `atomic T` view, any non-`-`/`~` single-word property or slice element could be assigned atomically. Properties of more than one word (strings, slices, borrows, interfaces, closures, structs, tuples, unions) cannot be marked `atomic` or reassigned through a shared view, since a reader could see a torn value. A `@threadsafe` method synchronizes on its own and is not checked; other explicitly synchronized low-level code uses the shared-unsafe mechanisms.

Language-level atomic reads use acquire ordering, atomic writes use release
ordering, and atomic read-modify-write operations are sequentially consistent.
An acquire operation that observes a release operation also observes everything
sequenced before that release. Mutex unlock and lock form the corresponding
release/acquire synchronization boundary.

Starting a thread publishes everything sequenced before the start to the new
thread. Successfully waiting for a thread observes everything sequenced before
that thread completed. Coroutines are thread-affine and do not migrate between
threads. A thread ends when its entry function returns; coroutines it leaves
suspended are abandoned, as when `main` returns, except that the thread keeps
scheduling while any of its coroutines is inside a `lock` block, so a lock
never outlives the coroutine holding it. Ordinary `global` storage is thread-local; `shared` and `@shared`
storage is process-wide.

Global default values run before `main` in dependency order: a default runs
after every global read by its expression or by any function the expression
calls, transitively. Literal defaults and globals without a default depend on
nothing. Defaults that call code the compiler cannot follow (closures,
interface calls) run after every default with known dependencies. Ties keep the
declaration order, and a dependency cycle between defaults is a compile error.

Creating an `atomic T` view does not by itself move its reachable GC graph to the
shared collector. GC publication occurs only at an actual cross-thread transfer
or shared-storage boundary.

An ordinary value becomes `imut T` (or `atomic T`) via a zero-copy publish move when it is a fresh unaliased constructor call, literal, or local variable dead after publication — including classes with raw pointers, `-`/`~` fields, or `_on_free()` finalizers. Otherwise it is published as a deep copy so no mutable alias of the shared graph remains. The copy is the one `clone` makes, with two differences: `clone` methods run through their shared-receiver variant, so a method's body is checked against a read-only `this` and cannot hand back the original's parts (a `@threadsafe` one, like `Mutex.clone` returning itself, is trusted); and every generated object copy notes what it copied in a per-thread table, so cycles and objects reached twice keep their shape. Parts already `imut`/`atomic` are kept by reference. A value made from a raw pointer with `.@cast` is unsafe code's own claim and is not copied. Aliased values whose types hold raw memory, have an `_on_free` finalizer, or have properties marked `-` or `~` without a `clone` method cannot be copied, so publishing an aliased one is an error. Inline aggregates follow the same rule, and strings and other immutable values are never copied. The same publish rule applies to `shared` global stores and defaults, `imut T` parameters, `Lock[T].new(...)`, `RwLock[T].new(...)`, and stores into locked data.

What a method returns through an atomic or locked receiver keeps the view when
its type could reach what the receiver holds: a borrow always does, and so does
a result whose reachable classes overlap those of the receiver's properties and
type arguments, or that reaches an interface or closure. Parts of the result
already typed as views do not count, and neither does the receiver's own class,
so `copy()` on an `atomic Array[T]` returns an ordinary `Array[atomic T]`. A
method that returns its receiver itself as ordinary data fails the variant's
type check instead. This is decided from the types alone; a clone hook's result
is always ordinary.

Everything read out of a view keeps it: properties, array and map elements,
elements of `&[T]` and `mut &[T]` properties, and copies made with a bracket
range. A struct of plain words reads out as an ordinary copy, but a store
into it in place (`view.pair.n++`) or a struct method called on it in place
still hits the view's storage, so it follows the view's rules: integer stores
are atomic and the method gets the atomic or locked receiver variant, with its
`this` typed as a borrow of the viewed struct.
A class declared `$atomic` is only ever reached through its view: naming
`X` means `atomic X`, and its methods see `this` as atomic data, except
`@threadsafe` ones, which synchronize on their own and see it plainly. Such an
object is never copied on publication, since no plain alias of it can exist.
`Lock`, `Channel`, `CancelToken`, `Waker`, `WaitGroup`, `Semaphore` and
`ConcurrentMap` are declared this way.
A `shared` global reads as `atomic T`, so it is governed by the same rules.
`@shared` globals are the explicit unsafe override when an external protocol
guarantees synchronization and lifetime safety. Within an expression,
`value.@cast(atomic T)` is the corresponding explicit unsafe conversion.

### `locked T`

`locked T` is the mutable counterpart of `atomic T`, produced only by a
`lock` block over an `Lock[T]`. The block holds the lock's mutex
and releases it on every exit through the function cleanup path. Reads through
a locked view keep the view, and integer fields use atomic access. A value
stored into locked data from elsewhere is copied in, as for an `atomic`
conversion. Locked data moves without a copy only within one lock: inside a
function, every locked value traces back to a `lock` block's binding or to the
function's own locked receiver and arguments, and one call takes all of its
locked inputs from one lock; an argument from another lock is copied. Methods
called on a locked receiver get a `__locked` variant whose `this` is locked and
whose object parameters are locked too, so plain arguments are copied in at the
call; callbacks keep their plain types and get the elements as locked views.
Unlike the atomic variant, mutating methods are allowed. Struct methods get the
same variants as class methods. A `mut &[T]` property keeps its mutability
through the view: the slice can be reassigned and its elements stored; the
elements read back as `locked T`. A locked view cannot be returned as ordinary
data, captured, stored in a property, global or generic type argument, assigned
to a variable declared outside its block, or converted to `atomic`. Raw stores
in unsafe code may take a locked value only into storage of the same locked
data.

## GC and lifetime model

The GC manages classes, arrays, slices, coroutine objects, closure environments,
interface adapters, and other types explicitly defined as GC objects.

The compiler generates layout-specific GC walking information:

- Direct GC references contribute one root.
- Structs, tuples, and fixed arrays recursively expose contained roots.
- Closures expose their environment pointer.
- Interfaces expose the concrete object stored in their adapter.
- Tagged unions expose roots only from the active alternative.
- Nullable inline values expose their payload only when present.
- Raw pointers and borrows stored in objects are not independent roots.

Inline aggregates may contain GC references. The compiler must preserve and
walk those references wherever the aggregate is stored, copied, buffered, or
returned.

Exhausting a native or coroutine stack is reported as a `Stack overflow`
panic on Linux and macOS: every stack ends in a guard page, large frames probe
each page so they cannot skip it, and the fault handler runs on an alternate
signal stack. Any other memory fault keeps its default action. Windows reports
it through a vectored exception handler when the system can still deliver the
exception; otherwise the process ends with the system's stack overflow status.

Stack roots are found conservatively. The collector scans the native stacks
of the thread and of its coroutines, plus the registers saved when a stack
was suspended, and treats every word that points into a live GC allocation
(at any interior address) as a root. Functions carry no shadow stack, so
locals live in registers and ordinary stack slots. A word that only used to
hold a reference may keep its object alive until the slot is overwritten or
the frame returns; code that needs a collection to reclaim an object should
let the frame that referenced it return first.

The local collector works by ownership instead of tracing the heap. A live
object is owned by one slot that refers to it, and the other slots that refer
to it count as co-owners. A collection looks at what changed: slots that were
written, references that were removed, and objects the stack no longer refers
to. When an owner goes, what it owned is walked: objects that still have
co-owners are owned again, the rest is freed. An object without an owning slot
is a root, kept by the stack or by its co-owners; when one of those co-owners
goes, the root is walked the same way, which is how unreachable cycles are
found.

Three rules keep a large structure from being walked again and again. A root
that co-owners keep stays as it is while a local refers to it. A root that
loses its owner or a co-owner while others still refer to it is walked after
the slots written since the last collection are read: it keeps what it owns
until then, so a written slot counts as a reference to those objects and a
temporary result does not become their owner. And a slot that is reached while
a root is marked again takes over a root that only co-owners kept, which puts
a structure back under the object that holds it.

Shared memory is collected in rounds that stop every thread. A round runs each
thread's local collection and then marks the shared objects that thread-local
data, stacks and globals still reach. The threads that wait at their
allocation safepoint mark too, claiming objects with an atomic mark bit and
handing work to each other, so the marking scales with them. Sweeping happens
after the round: each thread frees its own unmarked shared objects at its next
collection, and the collecting thread sweeps for threads blocked in a call.
Rounds alternate between two mark bits, so a sweep only reads the headers of
live objects that other threads may be updating. Unmarked objects that sit in
another thread's blocks wait for the next round, when that thread is stopped.

The one lifetime the compiler still guarantees is for objects with an
`_on_free` hook, and for interface values that may hold one: such receivers,
arguments and locals stay alive until they are overwritten or the function returns,
so a raw handle taken from them remains valid while the function waits on it.
A buffer the kernel works on while its coroutine is suspended is held by
`Coro.yield_holding`.

The local collector invokes `_on_free` for unreachable local objects on the
thread that owns that local collector. Once an object has been published as
shared, only the shared collector may invoke its `_on_free`. The call runs on
whichever thread sweeps the object, usually the one that published it, with the
object treated as a shared value; code must not depend on a particular
finalizer thread. A
particular object receives at most one `_on_free` call, finalization order is
unspecified, and program shutdown does not guarantee that every remaining
object is finalized. Deterministic resource release therefore uses an explicit
operation such as `close`.

`_on_free` is a restricted instance method:

- Its implicit `this` is a borrow. It cannot escape into persistent storage,
  be captured, or otherwise resurrect the object.
- It takes no explicit arguments, returns `void`, and cannot return or throw an
  error. It may call `panic`, which terminates the process.
- It cannot allocate GC-managed objects, directly or through known callees, and
  cannot call code whose allocation effects are unknown. Raw/native resource
  allocation and release remain permitted.
- It cannot start a nested local or shared collection.
- It must not access other GC-managed objects: their finalizers may already
  have run and finalization order is unspecified.
- It must not acquire or wait on locks. A shared finalizer can run on an
  arbitrary collecting thread while collector locks are held; blocking can
  deadlock collection. Releasing or destroying an unheld native lock is
  permitted.

### Regions

An object that provably stays in one scope is not given to the collector. It
is made in a region: memory of that scope, freed as a whole when the function
returns, or reused when the loop the scope is one round of starts its next
round. A thread keeps the state of its regions in a stack of records apart
from the native stack, innermost last. The first 176 bytes of a region are in
its record; a region that grows past them takes chunks from the allocator,
and a thread keeps a few small chunks for the next region, and larger chunks
until a collection finds that no region took one. A region is set
up when its first object is made, so a call that makes none only takes a
record and gives it back.

An object is made in the frame, with no region at all, when its size is known
and small and it lives exactly as long as the scope it is made in: the function,
or one round of the loop it is made in, so one place in the frame is enough for
it. Its header says it is neither the collector's nor a region's. What it
refers to is found by the scan of the stack, so nothing is pinned for it, and
that also makes it fine in a function that waits, where a region is not.
`GC_DEBUG` builds stop when an object of the collector refers to one.

An object in a frame may refer to any object of the collector, like a local
variable does, where a region object may only refer to plain data of the
collector. So a group that is ruled out for a region only because of what it
refers to is let off when all of it can be made in the frame. A summary says
for each group whether its reason is of that kind, so this also goes for an
object that a callee fills. It is decided once every summary is final, and
dropped for a function when anything its callers see would come to depend on
it.

A function gets no region for a number of objects that does not depend on its
data: none made in a loop, and none by a callee of which that cannot be said.
Taking a record and giving it back costs every call the same, an object costs
about as much in a region as with the collector, and objects that are gone
before the next collection cost the collector nothing. `$region` on the
function asks for the region all the same.

The records are not in the frame because the collector scans frames word by
word. A region in a frame becomes part of the frame of whatever its function
is inlined into, long before the region is set up, and a function that waits
there (a parked coroutine, a thread on a lock) would show the collector the
stale words of memory the region never used. A record that is not in use is
all zero, and the collector scans only the records that are in use.

The proof groups every value that holds references. Two values share a group
when one can be the other. What an object refers to is not in its group: a
group refers to the group of the objects its objects refer to, and to the
group of the plain data (text, a slice of numbers) they refer to. What a group
refers to has to live at least as long as the group, never the other way
around. So the objects of one round of a loop may refer to an object of the
function around the loop, or to an argument, and still be freed every round.

A group is a region when all its objects are made by the function or by
functions it calls for that, and nothing rules it out: a global, the result of
unknown code, a closure, a coroutine, a shared value, a number. What an object
of the collector refers to is the collector's, so nothing collected points
into a region. A function that makes objects in a group its caller can see has
a second form that takes a region for each such group from its caller, so
`Node.tree(depth)` builds a whole tree in the region of the function that uses
it. Every call decides for itself: a caller that keeps one of the groups on
the heap passes no region for it, and one that keeps them all calls the first
form.

The summary of a function is the small graph of the groups its callers can
see: those of its parameters and its result, and what they refer to, up to
four references away. A group the function only reads is left out, so reading
through a structure tells a caller nothing, and `Array.append` tells it that
the array refers to storage that refers to the element, three groups. What a
function makes together and links together is one group.

What the compiler cannot follow stays with the collector, so regions change
where an object lives and never what a program may do. A region is also
refused where it could hold on to garbage: in a function that can suspend, and
when its objects are made in a loop inside the scope it belongs to, unless the
loop provably leaves nothing behind. That takes two things. Every object a
round makes is kept on every way through the round: stored in an object,
passed to a parameter the callee keeps, or returned, without a branch or a way
out in between. And what keeps it lives as long as the region and never lets
go inside a loop: a store that replaces or removes a reference is a drop, and
a drop on the way from the keeping variable to the object refuses the region.
Summaries carry both facts, so a builder may be a callee: where each parameter
and each object it makes ends up, also when it fails, and which groups it
drops from. An object counts as kept when both arms of a branch keep it in the
same place, and a struct value keeps what its fields were given when the
struct is kept. `list.append(x)` in a loop passes, a conditional append,
`map.set` and `slot.x = y` do not. `json.decode` passes: the parser adds
members with a setter that keeps both the name and the value, and vouches for
what a repeated name replaces, so a document that is read and dropped lives in
a region. `$region` on a function vouches for its own loops and
drops: what they leave behind stays until the region ends. `Array` and
`ByteBuffer` use it where they replace their storage, which leaves at most as
much again as they end up with.

A region object may refer to something the collector owns in two cases: plain
data, which has no references and no finalizer, and an argument or what is
read out of one, which the caller holds. The collector does not look inside a
region, so the region pins the owner of every such reference until it ends or
starts its next round: an argument may live until the function returns. The
header of a region object says where its region is, so a store that pins finds
the region from the object it stores into, and a function that only stores
takes no region from its caller. An
object that refers to any other object of the collector stays with the
collector, or a region would delay that object's finalizer.

An array is an object like any other, and the compiler follows the array's own
code. It only has to be told what a few runtime functions do that work on raw
memory: the write barrier, `gc.transfer_refs`, `gc.moved_elements`,
`mem.move_bytes`, `mem.copy_bytes` and `mem.identity`. Memory copied from one
place to another makes the two one group. Bytes copied out of memory that holds
no references (the data of a `[u8]` slice, by the type of the pointer and not
behind a cast) link nothing, and a copy into such memory only makes the two
refer to the same things. `mem.identity` gives a
number for an object that is not a reference to it; any other pointer that
becomes a number keeps its object with the collector. What an error is thrown
with stays with the collector: its handler reads it after the function is gone.

A `GC_DEBUG` build checks the analysis while the program runs. A region
overwrites its memory when it ends or starts a new round, so an object that was
wrongly kept reads as an address that crashes at once, and the collector stops
when an object of its own refers to an object in a region.

`valk build --region-report` lists where every object of a program lives and
why; `--no-regions` turns regions off.

## Layout and ABI

- Layout is target-specific and computed from the target pointer size and
  alignment rules.
- Struct fields appear in declaration order; class fields are reordered (GC
  references first, then descending alignment) to group traced pointers at
  offset 0 and eliminate internal padding.
- Natural padding is inserted before fields and at the end of aggregates.
- `packed` suppresses normal inter-field padding for a struct.
- Classes, arrays, and coroutines are reference-sized values.
- Named slices contain a backing reference, an element pointer, and a visible
  length: the same three words as `&[T]`.
- Closures and interfaces are two pointers.
- Fixed arrays contain `N` consecutive elements.
- Tuple members use their natural alignment in tuple order.
- The tagged-union payload begins at byte offset 8 in the current ABI.

Source-level layout compatibility does not by itself guarantee a C ABI.
Extern/export lowering must validate every argument and return type supported
by the selected target ABI. Unsupported aggregate or tagged-union signatures
are compile errors rather than silently using an incorrect calling convention.

Extern and export signatures cannot contain GC-managed references, including
references nested in inline aggregates. Extern signatures also cannot contain
`&T`. Pointer parameters use raw `*T` or `ptr`, and callers must cross an extern
boundary explicitly, with a borrow: C gets the address the borrow points at.
A borrow held in a variable, such as `this` in a struct method, passes the same
way.

```valk
extern fn inspect(value: *Value) void

let value = Value {}
inspect(&value)
```

C-style variadic arguments use a final `...` marker and are restricted to
extern declarations. Valk-defined and exported functions cannot be variadic.

One C symbol has one prototype: extern declarations that share a name are
checked against each other, and a differing signature is a compile error, since
one module would otherwise emit a declaration that disagrees with a call site.

`@ref` stabilizes inline stack storage and retains the exact GC owner of an
interior address for the current function or coroutine frame. `@ref(x)` is
typed `*T` for `x` declared as `T`, as `&x` is `&T`: the declared type, never a
narrowed one, so a `?T` variable gives `*?T` and `&?T` after `isset(x)` too, and
a variable holding a borrow gives `*&T`. Typed pointers are invariant in what
they point at. It still returns
an unsafe raw pointer with no lifetime guarantee beyond that frame. An extern
API that retains a pointer must therefore use a longer-lived explicit
pinning/rooting protocol.

## Traits, extensions, and type finalization

Traits reuse declarations inside classes or structs. Generic trait parameters
are resolved in the receiving type's scope. Conflicting member names are compile
errors.

Extensions attach methods, getters, and hooks to classes and structs. An
extension in the type's defining package may also add stored properties unless
the type uses `$no_new_properties`:

```valk
extend User {
    fn display_name() String {
        return this.name
    }
}
```

The bracket of an `extend` header declares, positionally, the parameter names
the body uses (`extend HashMap[MAP_KEY, MAP_VALUE] { ... }`). A name that is
already a type is rejected: writing a concrete type there would bind that name
as a parameter and silently extend every instantiation instead of one
specialization.

Extensions from other packages may add only methods and getters. Exported ABI
types cannot receive extension properties. All declarations and extensions in
the build's package graph are discovered before type layouts are finalized.
Exported ABI reachability is transitive through properties, generic arguments,
sequence elements, union members, callable arguments and returns, and error
payloads; every reachable type is subject to the same restriction.
Therefore:

- Extension discovery order must not affect the final layout.
- Duplicate stored property names are errors.
- Adding an extension property changes the extended type's ABI.
- Precompiled code cannot assume an extended layout unless it was built against
  the same complete extension set.

Modes, interfaces, unions, arrays, slices, and other representation-sensitive
built-ins do not accept extension properties.

## Access control

Access markers follow the current compiler contract:

- No marker: accessible throughout the package, private outside it.
- `-`: private outside the defining source file.
- `~`: read-only outside the defining source file.
- `+`: public everywhere.
- `-~`: read-only in the namespace, private outside it.
- `-+`: public in the namespace, private outside it.
- `~+`: public in the namespace, read-only outside it.
- `-~+`: public in the namespace, read-only in the package, private outside it.

Markers containing `~` are only allowed on properties and globals, including
`shared` and `@shared` globals.

Operator and collection hooks (`$add`, `$eq`, `$to`, `$offset`, `$append`, ...,
and the `hash`, `copy` and `clone` methods) are subject to the same markers when they are dispatched:
`x + y` and generic container operations check the hook they call. Since that
dispatch happens inside the generic library code, a hook called by a generic
container has to be reachable from the library's package, which in practice
means `+`.

`alias`, `type`, `value` and `group` carry their own marker, which is checked
where the name is used; their unmarked form stays reachable from other packages
because the generated `ext` bindings are shared that way.

An interface implementation has to be at least as accessible as the requirement
it satisfies; a call through the interface only checks the requirement's access,
so a narrower implementation would be reachable through it.

A declaration that reaches beyond its source file must not name a file-private
type in its signature, including through the types it contains; the callers
would hold values of a type they cannot name. The implicit `this` receiver is
exempt, so a private class can implement a wider interface.

`@ignore_access` is an unsafe file-level escape hatch for compiler and low-level
library code.

## Errors and control flow

Errors are explicit return channels rather than exceptions.

```valk
error ParseError (invalid, missing) payload {
    message: String
}

fn parse(text: String) int !ParseError {
    if text.length == 0 {
        throw .missing { message: "Input is empty" }
    }
    return text.to(int) ! throw .invalid { message: "Invalid integer" }
}
```

The `!Error` suffix belongs to function declaration/type grammar. Postfix `!`
forms belong to call error handling. Prefix `!` is boolean negation. These are
distinguished by grammar context, not by resolving identifiers.

`!!` on a failed call, a failed runtime check (bounds, division, shift), and a
direct `panic(msg)` call all end in `core.panic(msg, location)`. The compiler
fills `location` with the source position of the failing expression, as
`path:line` relative to the root of its package; a position inside a dependency
adds ` in package <name>`. `panic` writes the message, the location, and a
newline, then leaves through `_exit` without running C exit handlers.

`main` may omit a return type, in which case it returns `void` and the process
exits successfully. An integer return type supplies the process exit code.
Other `main` return types are compile errors.

Divergence analysis looks at the statements that can run: a statement after a
`return` is reported as unreachable and cannot change whether a `while true`
body diverges, so a dead `break` does not turn a diverging loop into one that
falls through to a required `return`.

## Context-sensitive punctuation

The parser uses its current grammar context to classify overloaded punctuation:

- `{` starts a declaration/control-flow body when a body is expected.
- `{` after a type/value constructor starts an initializer.
- `{` at the start of a value is a type-hinted initializer.
- `{` after a call error operator starts an error-handler body.
- `!` in a function declaration or a callable type's result group introduces
  an error type.
- Postfix `!` after a call introduces error handling.
- Prefix `!` in a value expression is boolean negation.
- Prefix `?` in a type context creates a nullable type.
- In a value context, `condition ? yes : no` is a conditional expression.
- `??` is nullable fallback and is lexed as one operator.
- `[` in a type context introduces generics, fixed arrays, or bounded pointer
  information; in a value context it introduces indexing or a range.

New syntax must preserve the ability to determine these forms from tokens and
parser context alone.

## Documentation comments

A `///` block directly above a declaration is that declaration's documentation.
The block is positional and needs no new grammar: `///` is a comment to every
stage that does not ask for documentation.

- The block is contiguous and ends at the first line that is not `///`, so a
  blank line or any other line detaches it.
- `///` and one following space are removed; the rest is markdown and is kept
  verbatim, including indented code blocks.
- `////` and anything longer is an ordinary comment, so ruler lines in the
  sources stay comments.
- Lines starting with `@` between the block and the declaration are attributes
  of that declaration and are skipped, not documented.
- Functions (including methods, getters, externs and generic bases), classes,
  structs, unions, interfaces, modes, class properties, globals and `value`
  aliases carry documentation. Generic instantiations report the documentation
  of the declaration they came from.
- The text is sliced from the source when `valk doc` or an editor hover asks for
  it, so ordinary builds store no documentation and pay no parse cost.
- Markdown keeps a reference compact: the first paragraph of the block is shown
  as a comment above the signature. `valk doc --full` adds the whole block as a
  section under the signatures.

## Unsafe boundary

Safe code cannot:

- Forge or perform unchecked arithmetic on raw pointers.
- Return or persist a borrow beyond its owner.
- Store an untracked GC reference in raw memory.
- Bypass bounds, access, or shared-data checks.
- Call an unknown external pointer operation without entering an unsafe path.

Tokens beginning with `@` identify operations that bypass one or more of these
checks. Raw pointer types may appear in declarations and extern signatures, but
creating, converting, dereferencing, or persisting them requires an operation
whose safety is either proven by the compiler or explicitly accepted by the
programmer.
