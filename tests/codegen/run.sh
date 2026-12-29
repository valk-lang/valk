#!/bin/bash
# Generated-code regressions that are observable only in LLVM IR.

set -u

VALK="${VALK:-./valk}"
DIR="$(cd "$(dirname "$0")" && pwd)"
case "$(uname -s)" in
    MINGW*|MSYS*) DIR="$(cd "$(dirname "$0")" && pwd -W)" ;;
esac

workdir=$(mktemp -d)
case "$(uname -s)" in
    MINGW*|MSYS*) workdir=$(cygpath -m "$workdir") ;;
esac
trap 'rm -rf "$workdir"' EXIT

# Every IR fixture is built up front, in parallel; the checks below read the
# saved output and status of their build.
export VALK DIR workdir
ir_build() {
    local path="$1"
    shift
    # One form per function: these fixtures are about how a function is lowered, and a region
    # gives some a second form. The last test builds with regions
    "$VALK" build "$@" --no-regions -o "$path" > "$path.log" 2>&1
    echo "$?" > "$path.status"
}
export -f ir_build
job_count=0
queue_ir() {
    local job="$workdir/job-$job_count.sh" arg
    job_count=$((job_count + 1))
    printf 'ir_build' > "$job"
    for arg in "$@"; do printf " '%s'" "$arg" >> "$job"; done
    echo "" >> "$job"
}
ir_result() {
    cat "$1.log"
    return "$(cat "$1.status")"
}
for target in linux-x64 linux-arm64 macos-arm64 win-x64; do queue_ir "$workdir/c-abi-$target.ll" "$DIR/../library/c-abi.valk" --target "$target" --ir --no-warn; done
for target in linux-x64 macos-x64 macos-arm64 win-x64; do queue_ir "$workdir/gc-direct-entry-$target.ll" "$DIR/gc-direct-entry.valk" --target "$target" --ir --no-warn; done
queue_ir "$workdir/buffer-roots.ll" "$DIR/buffer-roots.valk" --ir --no-warn
queue_ir "$workdir/native-address.ll" "$DIR/native-address.valk" --ir --no-warn
queue_ir "$workdir/windows-coro-stack.ll" "$DIR/native-address.valk" --target win-x64 --ir --no-warn
queue_ir "$workdir/gc-fast-paths.ll" "$DIR/gc-fast-paths.valk" --release --ir --no-warn
queue_ir "$workdir/alias-tags.ll" "$DIR/alias-tags.valk" --ir --no-warn
queue_ir "$workdir/atomic-alignment.ll" "$DIR/atomic-alignment.valk" --ir --no-warn
queue_ir "$workdir/shared-refs.ll" "$DIR/shared-refs.valk" --ir --no-warn
for target in linux-x64 linux-arm64; do queue_ir "$workdir/http-epoll-$target.ll" "$DIR/http-epoll.valk" --target "$target" --ir --no-warn; done
for target in linux-x64 linux-arm64; do queue_ir "$workdir/io-epoll-$target.ll" "$DIR/http-epoll.valk" --target "$target" --io epoll --ir --no-warn; done
queue_ir "$workdir/vectors.ll" "$DIR/vectors.valk" --ir --no-warn
queue_ir "$workdir/pointer-integer-compare.ll" "$DIR/pointer-integer-compare.valk" --target win-x64 --ir --no-warn
queue_ir "$workdir/windows-bool.ll" "$DIR/windows-bool.valk" --target win-x64 --ir --no-warn
queue_ir "$workdir/tagged-union-scalars.ll" "$DIR/tagged-union-scalars.valk" --ir --no-warn
queue_ir "$workdir/export.ll" "$DIR/export.valk" --ir --no-warn
queue_ir "$workdir/shared-pool.ll" "$DIR/shared-pool.valk" --ir --no-warn
queue_ir "$workdir/fixed-array-bounds.ll" "$DIR/fixed-array-bounds.valk" --ir --no-warn
queue_ir "$workdir/fixed-array-fills.ll" "$DIR/fixed-array-fills.valk" --ir --no-warn
queue_ir "$workdir/direct-initializer.ll" "$DIR/direct-initializer.valk" --ir --no-warn
queue_ir "$workdir/interface-values.ll" "$DIR/interface-values.valk" --ir --no-warn
queue_ir "$workdir/interface-values-win.ll" "$DIR/interface-values.valk" --ir --no-warn --target win-x64
queue_ir "$workdir/await-error.ll" "$DIR/await-error.valk" --ir --no-warn --target macos-arm64
for target in linux-x64 macos-x64 macos-arm64 win-x64; do queue_ir "$workdir/array-conversions-$target.ll" "$DIR/array-conversions.valk" --ir --no-warn --target "$target"; done
for target in linux-x64 macos-x64 macos-arm64 win-x64; do queue_ir "$workdir/borrow-methods-$target.ll" "$DIR/borrow-methods.valk" --ir --no-warn --target "$target"; done
for target in linux-x64 macos-x64 macos-arm64 win-x64; do queue_ir "$workdir/operator-hooks-$target.ll" "$DIR/operator-hooks.valk" --ir --no-warn --target "$target"; done
for target in linux-x64 macos-x64 macos-arm64 win-x64; do queue_ir "$workdir/clone-borrows-$target.ll" "$DIR/clone-borrows.valk" --ir --no-warn --target "$target"; done
for target in linux-x64 macos-x64 macos-arm64 win-x64; do queue_ir "$workdir/closure-layouts-$target.ll" "$DIR"/../cli/closure-layouts/*.valk --release --ir --no-warn --target "$target"; done
for target in linux-x64 macos-x64 macos-arm64 win-x64; do queue_ir "$workdir/optimization-flags-$target.ll" "$DIR/../cli/optimization-flags.valk" --release --ir --no-warn --target "$target"; done
for target in linux-x64 macos-x64 macos-arm64 win-x64; do queue_ir "$workdir/callable-compatibility-$target.ll" "$DIR/callable-compatibility.valk" --release --ir --no-warn --target "$target"; done
for target in linux-x64 macos-x64 macos-arm64 win-x64; do queue_ir "$workdir/conditional-values-$target.ll" "$DIR/conditional-values.valk" --ir --no-warn --target "$target"; done
for target in linux-x64 macos-x64 macos-arm64 win-x64; do queue_ir "$workdir/nonreturning-expressions-$target.ll" "$DIR/nonreturning-expressions.valk" --ir --no-warn --target "$target"; done
for target in linux-x64 macos-x64 macos-arm64 win-x64; do queue_ir "$workdir/call-evaluation-$target.ll" "$DIR/call-evaluation.valk" --ir --no-warn --target "$target"; done
for target in linux-x64 macos-x64 macos-arm64 win-x64; do queue_ir "$workdir/fnptr-closures-$target.ll" "$DIR/fnptr-closures.valk" --target "$target" --ir --no-warn; done
for target in linux-x64 macos-x64 macos-arm64 win-x64; do queue_ir "$workdir/bound-callables-$target.ll" "$DIR/bound-callables.valk" --target "$target" --ir --no-warn; done
for target in linux-x64 macos-x64 macos-arm64 win-x64; do queue_ir "$workdir/cleared-views-$target.ll" "$DIR/cleared-views.valk" --target "$target" --ir --no-warn; done
for target in linux-x64 macos-x64 macos-arm64 win-x64; do queue_ir "$workdir/array-sorting-$target.ll" "$DIR/array-sorting.valk" --target "$target" --ir --no-warn; done
for target in linux-x64 macos-x64 macos-arm64 win-x64; do queue_ir "$workdir/enum-safety-$target.ll" "$DIR/enum-safety.valk" --target "$target" --ir --no-warn; done
for target in linux-x64 macos-x64 macos-arm64 win-x64; do queue_ir "$workdir/enum-representations-$target.ll" "$DIR/enum-representations.valk" --target "$target" --ir --no-warn; done
for target in linux-x64 macos-x64 macos-arm64 win-x64; do queue_ir "$workdir/enum-storage-$target.ll" "$DIR/enum-storage.valk" --target "$target" --ir --no-warn; done
for target in linux-x64 macos-x64 macos-arm64 win-x64; do queue_ir "$workdir/bound-locals-$target.ll" "$DIR/bound-locals.valk" --target "$target" --ir --no-warn; done
for target in linux-x64 macos-x64 macos-arm64 win-x64; do queue_ir "$workdir/borrow-evaluation-$target.ll" "$DIR/borrow-evaluation.valk" --target "$target" --ir --no-warn; done
for target in linux-x64 macos-x64 macos-arm64 win-x64; do queue_ir "$workdir/index-storage-$target.ll" "$DIR/index-storage.valk" --target "$target" --ir --no-warn; done
for target in linux-x64 macos-x64 macos-arm64 win-x64; do queue_ir "$workdir/owner-stores-$target.ll" "$DIR/owner-stores.valk" --target "$target" --ir --no-warn; done
for target in linux-x64 macos-x64 macos-arm64 win-x64; do queue_ir "$workdir/fixed-element-borrows-$target.ll" "$DIR/fixed-element-borrows.valk" --target "$target" --ir --no-warn; done
for target in linux-x64 macos-x64 macos-arm64 win-x64; do queue_ir "$workdir/fixed-range-evaluation-$target.ll" "$DIR/fixed-range-evaluation.valk" --target "$target" --ir --no-warn; done
for target in linux-x64 macos-x64 macos-arm64 win-x64; do queue_ir "$workdir/matrix-borrows-$target.ll" "$DIR/matrix-borrows.valk" --target "$target" --ir --no-warn; done
for target in linux-x64 macos-x64 macos-arm64 win-x64; do queue_ir "$workdir/pointer-array-copies-$target.ll" "$DIR/pointer-array-copies.valk" --target "$target" --ir --no-warn; done
for target in linux-x64 macos-x64 macos-arm64 win-x64; do queue_ir "$workdir/iterator-contracts-$target.ll" "$DIR/iterator-contracts.valk" --target "$target" --ir --no-warn; done
for target in linux-x64 macos-x64 macos-arm64 win-x64; do queue_ir "$workdir/generic-iterators-$target.ll" "$DIR/generic-iterators.valk" --target "$target" --ir --no-warn; done
jobs=$(getconf _NPROCESSORS_ONLN 2>/dev/null || echo 4)
ls "$workdir"/job-*.sh | xargs -n 1 -P "$jobs" bash


echo ""
echo "# Test generated-code optimizations"
echo "> Read packed epoll data without assuming integer alignment"

for target in linux-x64 linux-arm64; do
    http_ir="$workdir/http-epoll-$target.ll"
    out=$(ir_result "$http_ir")
    if [ "$?" -ne 0 ]; then
        echo "# Failed to build HTTP epoll fixture for $target"
        echo "$out"
        exit 1
    fi
    watch_body=$(sed -n '/^define .*__Worker__watch_parked__/,/^}/p' "$http_ir")
    if ! grep -Eq 'call i64 @".*__read_uint_le__.*\(ptr ' <<< "$watch_body" \
        || grep -q 'getelementptr i64,' <<< "$watch_body"; then
        echo "# Epoll slot decoding assumes integer alignment on $target"
        echo "$watch_body"
        exit 1
    fi
done

echo "> Build the epoll backend on Linux x64 and arm64 without liburing"

for target in linux-x64 linux-arm64; do
    epoll_ir="$workdir/io-epoll-$target.ll"
    out=$(ir_result "$epoll_ir")
    if [ "$?" -ne 0 ]; then
        echo "# Failed to build --io epoll fixture for $target"
        echo "$out"
        exit 1
    fi
    if grep -q 'io_uring_' "$epoll_ir"; then
        echo "# --io epoll emitted io_uring declarations on $target"
        grep 'io_uring_' "$epoll_ir"
        exit 1
    fi
done

echo "> Call the native GC entry directly on every target"

for target in linux-x64 macos-x64 macos-arm64 win-x64; do
    collect_ir="$workdir/gc-direct-entry-$target.ll"
    out=$(ir_result "$collect_ir")
    if [ "$?" -ne 0 ]; then
        echo "# Failed to build direct GC entry fixture for $target"
        echo "$out"
        exit 1
    fi
    collect_body=$(sed -n '/^define .*__explicit_collect__/,/^}/p' "$collect_ir")
    if [[ "$collect_body" != *'call void @"valk_gc_collect"()'* ]]; then
        echo "# Explicit collection did not call the assembly entry directly on $target"
        echo "$collect_body"
        exit 1
    fi
    shared_collect_body=$(sed -n '/^define .*__explicit_collect_shared__/,/^}/p' "$collect_ir")
    if [[ "$shared_collect_body" != *'call void @"valk_gc_collect_shared"()'* ]]; then
        echo "# Shared collection did not call the assembly entry directly on $target"
        echo "$shared_collect_body"
        exit 1
    fi
    accept_body=$(sed -n '/^define .*__TcpServer__accept__/,/^}/p' "$collect_ir")
    accept_returns=$(grep -c '^  ret ' <<< "$accept_body")
    accept_uses=$(grep -c 'call void asm sideeffect "", "r"(ptr' <<< "$accept_body")
    if [ "$accept_returns" -lt 2 ] || [ "$accept_uses" -lt "$accept_returns" ]; then
        echo "# Accept did not keep its receiver alive on every exit on $target"
        echo "$accept_body"
        exit 1
    fi
done

echo "> Keep managed values on the native stack without shadow frames"

ir="$workdir/buffer-roots.ll"
out=$(ir_result "$ir")
status=$?
if [ "$status" -ne 0 ]; then
    echo "# Failed to build IR fixture"
    echo "$out"
    exit 1
fi

body=$(sed -n '/^define .*__coalesced_roots__/,/^}/p' "$ir")
if [ -z "$body" ]; then
    echo "# Missing coalesced_roots in generated IR"
    exit 1
fi
if grep -q 'valk\.gc\.stack' "$ir" || [[ "$body" == *"alloca { ptr, ptr, ["* ]]; then
    echo "# Generated code still links a GC shadow frame"
    echo "$body"
    exit 1
fi

coro_helper=$(sed -n '/^define internal void @"valk\.coro\./,/^}/p' "$ir")
if [ -z "$coro_helper" ] || [[ "$coro_helper" == *"alloca { ptr, ptr, ["* ]]; then
    echo "# Coroutine helper unexpectedly allocated a GC frame"
    echo "$coro_helper"
    exit 1
fi

echo "> Keep inline nullable and multi-value GC layouts naturally aligned"

layout_body=$(sed -n '/^define .*__inline_layout_roots__/,/^}/p' "$ir")
layout_union=$(sed -n '/^define .*__aligned_layout_union__/,/^}/p' "$ir")

if [[ "$layout_body" != *"[2 x { i1, [7 x i8], [1 x i64] }]"* ]] \
    || [[ "$layout_union" != *"insertvalue { i1, ptr }"* ]] \
    || [[ "$layout_union" != *"store { i1, ptr }"* ]]; then
    echo "# Inline nullable or naturally aligned multi-value storage disagreed with its byte layout"
    exit 1
fi

echo "> Construct fixed inline values in stack storage"

fixed_body=$(sed -n '/^define .*__inline_fixed_value__/,/^}/p' "$ir")
if [[ "$fixed_body" != *"alloca [3 x i8]"* ]] \
    || [[ "$fixed_body" != *"store i8 1"* ]] \
    || [[ "$fixed_body" != *"store i8 2"* ]] \
    || [[ "$fixed_body" != *"store i8 3"* ]] \
    || [[ "$fixed_body" == *"call "* ]]; then
    echo "# Fixed inline value did not use stack storage"
    echo "$fixed_body"
    exit 1
fi

echo "> Keep address-taken locals on native stacks"

address_ir="$workdir/native-address.ll"
out=$(ir_result "$address_ir")
status=$?
if [ "$status" -ne 0 ]; then
    echo "# Failed to build native address IR fixture"
    echo "$out"
    exit 1
fi

native_address_body=$(sed -n '/^define .*__native_address_storage__/,/^}/p' "$address_ir")
suspending_address_body=$(sed -n '/^define .*__suspending_address_storage__/,/^}/p' "$address_ir")
clock_time_body=$(sed -n '/^define .*__clock_ns__/,/^}/p' "$address_ir")
if [[ -z "$clock_time_body" ]]; then
    clock_time_body=$(sed -n '/^define .*__mono_ns__/,/^}/p' "$address_ir")
fi
if [[ "$native_address_body" != *"alloca"* ]] \
    || [[ "$native_address_body" == *"__Pool__get__"* ]]; then
    echo "# Proven non-suspending address storage did not use the native stack"
    echo "$native_address_body"
    exit 1
fi
if [[ "$clock_time_body" != *"alloca"* ]] \
    || [[ "$clock_time_body" == *"__Pool__get__"* ]]; then
    echo "# OS clock helper did not keep its address-taken structure on the native stack"
    echo "$clock_time_body"
    exit 1
fi
if [[ "$suspending_address_body" != *"alloca"* ]] \
    || [[ "$suspending_address_body" == *"__Pool__get__"* ]]; then
    echo "# Transitively suspending address storage did not use its private stack"
    echo "$suspending_address_body"
    exit 1
fi

echo "> Reserve Windows coroutine stacks with a 32 KiB commit"

windows_coro_ir="$workdir/windows-coro-stack.ll"
out=$(ir_result "$windows_coro_ir")
status=$?
if [ "$status" -ne 0 ]; then
    echo "# Failed to build Windows coroutine stack IR fixture"
    echo "$out"
    exit 1
fi

if ! grep -q 'call ptr @"CreateFiberEx"(i64 32768, i64 %' "$windows_coro_ir" \
    || grep -q 'valk_stack_swap' "$windows_coro_ir"; then
    echo "# Windows coroutines did not use the expected native fiber stack"
    grep -E 'CreateFiberEx|valk_stack_swap' "$windows_coro_ir" || true
    exit 1
fi

echo "> Keep property stores and Array append on their GC fast paths"

fast_path_ir="$workdir/gc-fast-paths.ll"
out=$(ir_result "$fast_path_ir")
status=$?
if [ "$status" -ne 0 ]; then
    echo "# Failed to build GC fast-path IR fixture"
    echo "$out"
    exit 1
fi

property_fast_body=$(sed -n '/^define .*__property_update__/,/^}/p' "$fast_path_ir")
if [[ "$property_fast_body" != *"property_update_slow"* ]] \
    || [[ "$property_fast_body" != *"store ptr"* ]]; then
    echo "# Managed property update did not contain its guarded fast path"
    echo "$property_fast_body"
    exit 1
fi

if grep -q 'valk\.gc\.stack' "$fast_path_ir"; then
    echo "# Generated code still links a GC shadow frame"
    exit 1
fi

echo "> Use natural alignment for atomic property accesses"

shared_refs_ir="$workdir/shared-refs.ll"
out=$(ir_result "$shared_refs_ir")
status=$?
if [ "$status" -ne 0 ]; then
    echo "# Failed to build shared-refs IR fixture"
    echo "$out"
    exit 1
fi
# References other threads may read are stored with release and loaded with acquire
for check in "shared_ref_global_store:store atomic ptr" "shared_ref_global_load:load atomic ptr" \
    "shared_ref_element_store:property_update" "shared_ref_element_load:property_get_acquire"; do
    name="${check%%:*}"
    want="${check#*:}"
    body=$(sed -n "/^define .*__${name}__/,/^}/p" "$shared_refs_ir")
    if [[ "$body" != *"$want"* ]]; then
        echo "# $name lacks '$want'"
        echo "$body"
        exit 1
    fi
done

atomic_ir="$workdir/atomic-alignment.ll"
out=$(ir_result "$atomic_ir")
status=$?
if [ "$status" -ne 0 ]; then
    echo "# Failed to build atomic-alignment IR fixture"
    echo "$out"
    exit 1
fi

atomic_body=$(sed -n '/^define .*__atomic_alignment__/,/^}/p' "$atomic_ir")
if [[ "$atomic_body" != *"load atomic i8"*"align 1"* ]] \
    || [[ "$atomic_body" != *"load atomic i16"*"align 2"* ]] \
    || [[ "$atomic_body" != *"load atomic i32"*"align 4"* ]]; then
    echo "# Atomic property access overstated its alignment"
    echo "$atomic_body"
    exit 1
fi
readonly_body=$(sed -n '/^define .*__atomic_readonly_load__/,/^}/p' "$atomic_ir")
if [[ -z "$readonly_body" || "$readonly_body" == *"load atomic"* ]]; then
    echo "# Read-only field on non-threadsafe atomic view should use plain load"
    echo "$readonly_body"
    exit 1
fi
imut_plain_body=$(sed -n '/^define .*__imut_plain_load__/,/^}/p' "$atomic_ir")
if [[ -z "$imut_plain_body" || "$imut_plain_body" == *"load atomic"* ]]; then
    echo "# Public non-atomic field on imut view should use plain load"
    echo "$imut_plain_body"
    exit 1
fi
imut_atomic_load_body=$(sed -n '/^define .*__imut_atomic_prop_load__/,/^}/p' "$atomic_ir")
if [[ -z "$imut_atomic_load_body" || "$imut_atomic_load_body" != *"load atomic"* ]]; then
    echo "# Atomic property read on imut view must emit load atomic"
    echo "$imut_atomic_load_body"
    exit 1
fi
imut_atomic_inc_body=$(sed -n '/^define .*__imut_atomic_prop_inc__/,/^}/p' "$atomic_ir")
if [[ -z "$imut_atomic_inc_body" || "$imut_atomic_inc_body" != *"atomicrmw"* ]]; then
    echo "# Atomic property increment on imut view must emit atomicrmw"
    echo "$imut_atomic_inc_body"
    exit 1
fi
locked_body=$(sed -n '/^define .*__locked_plain_store__/,/^}/p' "$atomic_ir")
if [[ -z "$locked_body" || "$locked_body" == *"atomicrmw"* || "$locked_body" == *"store atomic"* ]]; then
    echo "# Locked view integer stores should not emit atomic operations"
    echo "$locked_body"
    exit 1
fi
elide_body=$(sed -n '/^define .*__publish_elide_dead__/,/^}/p' "$atomic_ir")
if [[ -z "$elide_body" || "$elide_body" == *"__clone__"* ]]; then
    echo "# Publishing a dead fresh local should elide the clone call"
    echo "$elide_body"
    exit 1
fi
keep_body=$(sed -n '/^define .*__publish_keep_live__/,/^}/p' "$atomic_ir")
if [[ -z "$keep_body" || "$keep_body" != *"__clone__"* ]]; then
    echo "# Publishing a local used afterwards must still clone it"
    echo "$keep_body"
    exit 1
fi
lock_elide_body=$(sed -n '/^define .*__lock_elide_dead__/,/^}/p' "$atomic_ir")
if [[ -z "$lock_elide_body" || "$lock_elide_body" == *"__clone__"* ]]; then
    echo "# Lock.new on a dead fresh local should elide the clone call"
    echo "$lock_elide_body"
    exit 1
fi
rwlock_elide_body=$(sed -n '/^define .*__rwlock_elide_dead__/,/^}/p' "$atomic_ir")
if [[ -z "$rwlock_elide_body" || "$rwlock_elide_body" == *"__clone__"* ]]; then
    echo "# RwLock.new on a dead fresh local should elide the clone call"
    echo "$rwlock_elide_body"
    exit 1
fi

echo "> Vector types lower to LLVM vectors with element alignment"

vectors_ir="$workdir/vectors.ll"
out=$(ir_result "$vectors_ir")
status=$?
if [ "$status" -ne 0 ]; then
    echo "# Failed to build vectors IR fixture"
    echo "$out"
    exit 1
fi

vectors_body=$(sed -n '/^define .*__vector_ops__/,/^}/p' "$vectors_ir")
if [[ "$vectors_body" != *"add <16 x i8>"* ]] \
    || [[ "$vectors_body" != *"icmp ugt <16 x i8>"* ]] \
    || [[ "$vectors_body" != *"sext <16 x i1>"*"to <16 x i8>"* ]] \
    || [[ "$vectors_body" != *"shufflevector <16 x i8>"*"<16 x i32> <i32 16, i32 1,"* ]] \
    || [[ "$vectors_body" != *"select <16 x i1>"* ]] \
    || [[ "$vectors_body" != *"call i8 @llvm.vector.reduce.add.v16i8(<16 x i8>"* ]] \
    || [[ "$vectors_body" != *"bitcast <16 x i1>"*"to i16"* ]]; then
    echo "# Vector operations did not lower to LLVM vector instructions"
    echo "$vectors_body"
    exit 1
fi
# Every vector load and store from Valk storage states the element alignment, never the
# natural vector alignment
if grep -E "(load|store) <16 x i8>" "$vectors_ir" | grep -qv "align 1"; then
    echo "# A vector load or store assumed the natural vector alignment"
    grep -E "(load|store) <16 x i8>" "$vectors_ir"
    exit 1
fi
if ! grep -q "^declare i8 @llvm.vector.reduce.add.v16i8(<16 x i8>)" "$vectors_ir"; then
    echo "# Missing the vector reduce intrinsic declaration"
    exit 1
fi

echo "> Compare pointers with integer sentinels through pointer-sized integers"

pointer_ir="$workdir/pointer-integer-compare.ll"
out=$(ir_result "$pointer_ir")
status=$?
if [ "$status" -ne 0 ]; then
    echo "# Failed to build pointer-integer comparison IR fixture"
    echo "$out"
    exit 1
fi

pointer_left=$(sed -n '/^define .*@"pointer_equal_invalid"/,/^}/p' "$pointer_ir")
pointer_right=$(sed -n '/^define .*@"invalid_equal_pointer"/,/^}/p' "$pointer_ir")
if [[ "$pointer_left" != *"ptrtoint ptr"* ]] \
    || [[ "$pointer_left" != *"icmp eq i64"*", -1"* ]] \
    || [[ "$pointer_right" != *"ptrtoint ptr"* ]] \
    || [[ "$pointer_right" != *"icmp eq i64 -1,"* ]] \
    || grep -Eq 'icmp (eq|ne) ptr [^,]+, -?[0-9]+' "$pointer_ir"; then
    echo "# Pointer/integer comparison was not lowered through pointer-sized integers"
    echo "$pointer_left"
    echo "$pointer_right"
    exit 1
fi

echo "> Use 32-bit Win32 BOOL at FFI boundaries"

windows_bool_ir="$workdir/windows-bool.ll"
out=$(ir_result "$windows_bool_ir")
status=$?
if [ "$status" -ne 0 ]; then
    echo "# Failed to build Win32 BOOL IR fixture"
    echo "$out"
    exit 1
fi

if ! grep -q '^declare i32 @"CloseHandle"(i64)' "$windows_bool_ir" \
    || grep -q '^declare i1 @"CloseHandle"' "$windows_bool_ir"; then
    echo "# CloseHandle did not use the 32-bit Win32 BOOL ABI"
    grep 'CloseHandle' "$windows_bool_ir"
    exit 1
fi

echo "> Lower tagged unions to inline value aggregates"

scalar_ir="$workdir/tagged-union-scalars.ll"
out=$(ir_result "$scalar_ir")
status=$?
if [ "$status" -ne 0 ]; then
    echo "# Failed to build scalar tagged-union IR fixture"
    echo "$out"
    exit 1
fi

for name in box_int box_i32 box_u8 box_bool box_f32 box_f64 box_scalar_only box_gc_only; do
    scalar_body=$(sed -n "/^define .*__${name}__/,/^}/p" "$scalar_ir")
    if [ -z "$scalar_body" ]; then
        echo "# Missing $name in generated IR"
        exit 1
    fi
    if [[ "$scalar_body" == *"__Pool__get__"* ]] || [[ "$scalar_body" == *"__Payload__"* ]]; then
        echo "# $name allocated boxed tagged-union storage"
        echo "$scalar_body"
        exit 1
    fi
done

int_body=$(sed -n '/^define .*__box_int__/,/^}/p' "$scalar_ir")
i32_body=$(sed -n '/^define .*__box_i32__/,/^}/p' "$scalar_ir")
u8_body=$(sed -n '/^define .*__box_u8__/,/^}/p' "$scalar_ir")
bool_body=$(sed -n '/^define .*__box_bool__/,/^}/p' "$scalar_ir")
f32_body=$(sed -n '/^define .*__box_f32__/,/^}/p' "$scalar_ir")
f64_body=$(sed -n '/^define .*__box_f64__/,/^}/p' "$scalar_ir")
scalar_only_body=$(sed -n '/^define .*__box_scalar_only__/,/^}/p' "$scalar_ir")
gc_only_body=$(sed -n '/^define .*__box_gc_only__/,/^}/p' "$scalar_ir")

if [[ "$int_body" != *"{ i8, [3 x i64] }"* ]] \
    || [[ "$i32_body" != *"{ i8, [3 x i64] }"* ]] \
    || [[ "$u8_body" != *"{ i8, [3 x i64] }"* ]] \
    || [[ "$bool_body" != *"{ i8, [3 x i64] }"* ]] \
    || [[ "$f32_body" != *"{ i8, [3 x i64] }"* ]] \
    || [[ "$f64_body" != *"{ i8, [3 x i64] }"* ]] \
    || [[ "$scalar_only_body" != *"{ i8, [1 x i64] }"* ]] \
    || [[ "$gc_only_body" != *"{ i8, [3 x i64] }"* ]]; then
    echo "# Tagged-union aggregate layout did not match tag / shared payload fields"
    exit 1
fi

if [[ "$i32_body" != *"store i32"* ]] \
    || [[ "$u8_body" != *"store i8"* ]] \
    || [[ "$bool_body" != *"store i1"* ]] \
    || [[ "$f32_body" != *"store float"* ]] \
    || [[ "$f64_body" != *"store double"* ]]; then
    echo "# Tagged-union payloads were not stored with their source types"
    exit 1
fi

for name in union_equal_member member_equal_union; do
    compare_body=$(sed -n "/^define .*__${name}__/,/^}/p" "$scalar_ir")
    if [ -z "$compare_body" ] || grep -Eq 'extractvalue \{[^}]+\} [0-9]+,' <<< "$compare_body"; then
        echo "# Tagged-union member comparison did not wrap both operands"
        echo "$compare_body"
        exit 1
    fi
done

string_compare_body=$(sed -n '/^define .*__union_equal_string__/,/^}/p' "$scalar_ir")
if [[ "$string_compare_body" != *"__String__equals__"* ]]; then
    echo "# Tagged-union equality did not use the active member comparison hook"
    echo "$string_compare_body"
    exit 1
fi

echo "> Keep exported symbols unmangled and reachable"

export_ir="$workdir/export.ll"
out=$(ir_result "$export_ir")
status=$?
if [ "$status" -ne 0 ]; then
    echo "# Failed to build exported-symbol IR fixture"
    echo "$out"
    exit 1
fi

if ! grep -q '^define dso_local i64 @"exported_function"' "$export_ir" \
    || ! grep -q '^@"exported_global" = thread_local(initialexec) global i64 ' "$export_ir"; then
    echo "# Exported definitions were not emitted with their raw symbol names"
    exit 1
fi

if ! grep -q '^define dso_local .*i64 @".*__export_helper__' "$export_ir" \
    || grep -q 'unreachable_function' "$export_ir" \
    || grep -q 'unreachable_global' "$export_ir"; then
    echo "# Export reachability did not retain dependencies and discard unused definitions"
    exit 1
fi

echo "> Reuse one allocator pool for local and shared objects"

pool_ir="$workdir/shared-pool.ll"
out=$(ir_result "$pool_ir")
status=$?
if [ "$status" -ne 0 ]; then
    echo "# Failed to build shared-pool IR fixture"
    echo "$out"
    exit 1
fi

pool_globals=$(grep -c '^@".*__ALC_.*__SharedPoolValue__' "$pool_ir")
pool_loads=$(grep -c '= load ptr, ptr @".*__ALC_.*__SharedPoolValue__' "$pool_ir")
if [ "$pool_globals" -ne 1 ] || [ "$pool_loads" -ne 2 ]; then
    echo "# Expected local and shared SharedPoolValue allocations to use one pool"
    exit 1
fi

echo "> Check variable indices for every known-length sequence"

fills_ir="$workdir/fixed-array-fills.ll"
out=$(ir_result "$fills_ir")
status=$?
if [ "$status" -ne 0 ]; then
    echo "# Failed to build fixed-array fills IR fixture"
    echo "$out"
    exit 1
fi
fills_body=$(sed -n "/^define .*__zero_struct__/,/^}/p" "$fills_ir")
if [[ "$fills_body" != *"llvm.memset.p0.i64(ptr %"*", i8 0, i64 4096"* ]] || [[ "$fills_body" == *"load [4096 x i8]"* ]] || [[ "$fills_body" == *"i64 4095"* ]]; then
    echo "# zero_struct did not zero its array field with a single memset"
    echo "$fills_body"
    exit 1
fi
fills_body=$(sed -n "/^define .*__seven_local__/,/^}/p" "$fills_ir")
if [[ "$fills_body" != *"llvm.memset.p0.i64(ptr %"*", i8 7, i64 4095"* ]] || [[ "$fills_body" == *"i64 4094"* ]]; then
    echo "# seven_local did not fill its array with a single memset"
    echo "$fills_body"
    exit 1
fi
fills_body=$(sed -n "/^define .*__word_fill__/,/^}/p" "$fills_ir")
if [[ "$fills_body" != *"fill.body"* ]] || [[ "$fills_body" == *"i64 511"* ]]; then
    echo "# word_fill did not fill its array with a loop"
    echo "$fills_body"
    exit 1
fi
fills_body=$(sed -n "/^define .*__copy_block__/,/^}/p" "$fills_ir")
if [[ "$fills_body" != *"llvm.memcpy.p0.p0.i64(ptr %"*", i64 4096"* ]] || [[ "$fills_body" == *"load %"*"Block"* ]]; then
    echo "# copy_block did not copy its struct with memcpy"
    echo "$fills_body"
    exit 1
fi
fills_body=$(sed -n "/^define .*__return_fill__/,/^}/p" "$fills_ir")
if [[ "$fills_body" != *"ptr %sret.out"* ]] || [[ "$fills_body" == *"load [4096 x i8]"* ]] || [[ "$fills_body" == *"store [4096 x i8]"* ]]; then
    echo "# return_fill loaded or stored a 4096-byte fixed array by value"
    echo "$fills_body"
    exit 1
fi
fills_body=$(sed -n "/^define .*__pass_fill__/,/^}/p" "$fills_ir")
if [[ "$fills_body" == *"load [4096 x i8]"* ]] || [[ "$fills_body" == *"store [4096 x i8]"* ]]; then
    echo "# pass_fill loaded or stored a 4096-byte argument by value"
    echo "$fills_body"
    exit 1
fi

bounds_ir="$workdir/fixed-array-bounds.ll"
out=$(ir_result "$bounds_ir")
status=$?
if [ "$status" -ne 0 ]; then
    echo "# Failed to build fixed-array bounds IR fixture"
    echo "$out"
    exit 1
fi

for name in fixed_read bounded_read named_bounded_read fixed_write; do
    bounds_body=$(sed -n "/^define .*__${name}__/,/^}/p" "$bounds_ir")
    if [[ "$bounds_body" != *"icmp uge"* ]] || [[ "$bounds_body" != *"__panic__"* ]]; then
        echo "# $name did not check its known sequence bound before indexing"
        echo "$bounds_body"
        exit 1
    fi
done

native_each_body=$(sed -n '/^define .*__native_array_each__/,/^}/p' "$bounds_ir")
if [[ "$native_each_body" != *"icmp ult"* ]] || [[ "$native_each_body" == *"_each_next"* ]] || [[ "$native_each_body" == *"_next"* ]]; then
    echo "# Array each did not use native length/data iteration"
    echo "$native_each_body"
    exit 1
fi

echo "> Initialize fixed arrays directly in destination storage"

direct_ir="$workdir/direct-initializer.ll"
out=$(ir_result "$direct_ir")
status=$?
if [ "$status" -ne 0 ]; then
    echo "# Failed to build direct initializer IR fixture"
    echo "$out"
    exit 1
fi

direct_body=$(sed -n '/^define .*__direct_array_initializer__/,/^}/p' "$direct_ir")
direct_slots=$(grep -c 'alloca \[2 x i8\]' <<< "$direct_body")
if [ "$direct_slots" -ne 1 ]; then
    echo "# Expected only the destination slot for fixed-array initialization"
    echo "$direct_body"
    exit 1
fi

echo "> Store interface values as receiver and static vtable pairs"

interface_ir="$workdir/interface-values.ll"
out=$(ir_result "$interface_ir")
status=$?
if [ "$status" -ne 0 ]; then
    echo "# Failed to build interface value IR fixture"
    echo "$out"
    exit 1
fi

interface_body=$(sed -n '/^define .*__interface_fat_value__/,/^}/p' "$interface_ir")
if [[ "$interface_body" != *"insertvalue { ptr, ptr }"* ]] \
    || [[ "$interface_body" == *"__Pool__get__"* ]] \
    || ! grep -q '^@"valk\.interface\.vtable\..*" = linkonce_odr constant \[1 x ptr\]' "$interface_ir"; then
    echo "# Interface conversion did not use a non-allocating fat value and static vtable"
    echo "$interface_body"
    exit 1
fi

echo "> Emit Windows interface vtables in COMDAT sections"

interface_win_ir="$workdir/interface-values-win.ll"
out=$(ir_result "$interface_win_ir")
status=$?
if [ "$status" -ne 0 ]; then
    echo "# Failed to build Windows interface value IR fixture"
    echo "$out"
    exit 1
fi

if ! grep -q '^$"valk\.interface\.vtable\..*" = comdat any$' "$interface_win_ir" \
    || ! grep -q 'comdat($"valk\.interface\.vtable\..*")' "$interface_win_ir"; then
    echo "# Windows interface vtable did not use a COMDAT section"
    grep 'valk.interface.vtable' "$interface_win_ir"
    exit 1
fi

echo "> Failed await skips unpublished result storage"
await_ir="$workdir/await-error.ll"
if ! ir_result "$await_ir"; then
    exit 1
fi
body=$(sed -n '/^define .*__await_failed_result__/,/^}/p' "$await_ir")
error_body=$(sed -n '/^await.error\./,/^await.success\./p' <<< "$body")
success_body=$(sed -n '/^await.success\./,/^await.after\./p' <<< "$body")
if [[ "$error_body" != *"br label %await.after."* ]] \
    || [[ "$error_body" == *"load ptr"* ]] \
    || [[ "$success_body" != *"load ptr"* ]]; then
    echo "# Await must load managed results only on success"
    echo "$body"
    exit 1
fi

echo "> Array conversions read the source layout without heap allocation"
for target in linux-x64 macos-x64 macos-arm64 win-x64; do
    array_ir="$workdir/array-conversions-$target.ll"
    if ! ir_result "$array_ir"; then
        exit 1
    fi
    widened=$(sed -n '/^define .*__array_widen_elements__/,/^}/p' "$array_ir")
    first_load=$(grep -m 1 '= load \[' <<< "$widened")
    direct=$(sed -n '/^define .*__array_same_layout__/,/^}/p' "$array_ir")
    if [[ "$first_load" != *'load [2 x i64]'* ]] || [[ "$widened" == *'call '* ]]; then
        echo "# Widening must read the source layout without allocating on $target"
        echo "$widened"
        exit 1
    fi
    if [[ "$direct" != *'load [2 x i64]'* ]] || [[ "$direct" == *'insertvalue'* ]] \
        || [[ "$direct" == *'alloca ['* ]] || [[ "$direct" == *'call '* ]]; then
        echo "# Matching array layouts should use a direct copy on $target"
        echo "$direct"
        exit 1
    fi
    presence=$(sed -n '/^define .*__array_add_presence__/,/^}/p' "$array_ir")
    if [[ "$presence" != *'i1 true, 0'* ]] || [[ "$presence" == *'extractvalue [2 x i64]'* ]] \
        || [[ "$presence" == *'call '* ]]; then
        echo "# Adding presence should preserve the existing array on $target"
        echo "$presence"
        exit 1
    fi
done

echo "> Borrowed receivers use their existing storage without heap allocation"
for target in linux-x64 macos-x64 macos-arm64 win-x64; do
    borrow_ir="$workdir/borrow-methods-$target.ll"
    if ! ir_result "$borrow_ir"; then
        exit 1
    fi
    read_body=$(sed -n '/^define .*__borrow_receiver_read__/,/^}/p' "$borrow_ir")
    write_body=$(sed -n '/^define .*__borrow_receiver_write__/,/^}/p' "$borrow_ir")
    increment_body=$(sed -n '/^define .*__Cell__increment__/,/^}/p' "$borrow_ir")
    if [[ "$read_body" != *'load i64'* ]] || [[ "$write_body" != *'__Cell__increment__'* ]] \
        || [[ "$increment_body" != *'store i64'* ]] \
        || [[ "$read_body$write_body$increment_body" == *'__Pool__get__'* ]]; then
        echo "# Borrowed receiver access must preserve storage without allocating on $target"
        echo "$read_body$write_body$increment_body"
        exit 1
    fi
done

echo "> Shared operator hooks use atomic accesses without heap allocation"
for target in linux-x64 macos-x64 macos-arm64 win-x64; do
    operator_ir="$workdir/operator-hooks-$target.ll"
    if ! ir_result "$operator_ir"; then
        exit 1
    fi
    caller=$(sed -n '/^define .*__shared_operator_add__/,/^}/p' "$operator_ir")
    hook=$(sed -n '/^define .*__HookCounter__add__shared__/,/^}/p' "$operator_ir")
    if [[ "$caller" != *'__HookCounter__add__shared__'* ]] \
        || [[ "$hook" != *'atomicrmw add'* ]] || [[ "$hook" != *'load atomic i64'* ]] \
        || [[ "$caller$hook" == *'__Pool__get__'* ]]; then
        echo "# Shared operator calls must select atomic access without allocating on $target"
        echo "$caller$hook"
        exit 1
    fi
    group_call=$(sed -n '/^define .*__shared_group_increment__/,/^}/p' "$operator_ir")
    increment=$(sed -n '/^define .*__HookCounter__increment__shared__/,/^}/p' "$operator_ir")
    group_read=$(sed -n '/^define .*__shared_group_read__/,/^}/p' "$operator_ir")
    read=$(sed -n '/^define .*__HookCounter__read__shared__/,/^}/p' "$operator_ir")
    getter=$(sed -n '/^define .*__HookCounter__total__shared__/,/^}/p' "$operator_ir")
    if [[ "$group_call" != *'__HookCounter__increment__shared__'* ]] \
        || [[ "$increment" != *'atomicrmw add'* ]] \
        || [[ "$group_read" != *'__HookCounter__read__shared__'* ]] \
        || [[ "$read" != *'__HookCounter__total__shared__'* ]] \
        || [[ "$getter" != *'load atomic i64'* ]] \
        || [[ "$group_call$increment$group_read$read$getter" == *'__Pool__get__'* ]]; then
        echo "# Shared group methods and getters must preserve atomic access on $target"
        echo "$group_call$increment$group_read$read$getter"
        exit 1
    fi
done

echo "> Borrowed inline clones guard null without heap allocation"
for target in linux-x64 macos-x64 macos-arm64 win-x64; do
    clone_ir="$workdir/clone-borrows-$target.ll"
    if ! ir_result "$clone_ir"; then
        exit 1
    fi
    direct=$(sed -n '/^define .*__clone_borrow_inline__/,/^}/p' "$clone_ir")
    nullable=$(sed -n '/^define .*__clone_nullable_borrow_inline__/,/^}/p' "$clone_ir")
    payload=$(sed -n '/^define .*__clone_nullable_inline__/,/^}/p' "$clone_ir")
    hooks=$(sed -n '/^define .*__CloneCell__clone__/,/^}/p' "$clone_ir")
    before_guard=$(sed '/^this_or_that.then\./,$d' <<< "$nullable")
    present=$(sed -n '/^this_or_that.then\./,/^this_or_that.else\./p' <<< "$nullable")
    absent=$(sed -n '/^this_or_that.else\./,/^this_or_that.after\./p' <<< "$nullable")
    if [[ "$direct" != *'__CloneCell__clone__'* ]] || [[ "$present" != *'__CloneCell__clone__'* ]] \
        || [[ "$before_guard$absent" == *'__CloneCell__clone__'* ]] \
        || [[ "$before_guard" != *'icmp ne ptr'* ]] \
        || [[ "$payload" != *'getelementptr inbounds { i1, [7 x i8], [1 x i64] }'* ]] \
        || [[ "$direct$nullable$payload$hooks" == *'__Pool__get__'* ]]; then
        echo "# Borrowed clone hooks must run only for present values without heap allocation on $target"
        echo "$direct$nullable$payload$hooks"
        exit 1
    fi
done

echo "> Same-offset closures in separate files keep distinct allocators"
for target in linux-x64 macos-x64 macos-arm64 win-x64; do
    closure_ir="$workdir/closure-layouts-$target.ll"
    if ! ir_result "$closure_ir"; then
        exit 1
    fi
    first=$(sed -n '/^define .*__closure_layout_first__/,/^}/p' "$closure_ir" | grep -o 'ptr @"[^"]*ALC_[^"]*closure_env[^"]*"')
    other=$(sed -n '/^define .*__closure_layout_other__/,/^}/p' "$closure_ir" | grep -o 'ptr @"[^"]*ALC_[^"]*closure_env[^"]*"')
    if [[ -z "$first" || -z "$other" || "$first" == "$other" ]]; then
        echo "# Different capture layouts must not share an allocator on $target"
        echo "$first"
        echo "$other"
        exit 1
    fi
done

echo "> Inlining controls survive specialization and receiver variants"
for target in linux-x64 macos-x64 macos-arm64 win-x64; do
    flags_ir="$workdir/optimization-flags-$target.ll"
    if ! ir_result "$flags_ir"; then
        exit 1
    fi
    definitions=$(grep -E '^define .*__(noinline_frame|noinline_generic|NoinlineCounter__(increment|clone))__' "$flags_ir")
    count=$(grep -c '^define ' <<< "$definitions")
    inline_definition=$(grep '^define .*__inline_increment__' "$flags_ir")
    if [ "$count" -lt 7 ] || grep -qv ' noinline' <<< "$definitions" \
        || [[ "$inline_definition" != *' alwaysinline'* ]]; then
        echo "# Inlining controls were lost on $target"
        echo "$definitions"
        echo "$inline_definition"
        exit 1
    fi
done

echo "> Compatible callable views do not allocate adapter environments"
for target in linux-x64 macos-x64 macos-arm64 win-x64; do
    callable_ir="$workdir/callable-compatibility-$target.ll"
    if ! ir_result "$callable_ir"; then
        exit 1
    fi
    for view in argument result pointer; do
        body=$(sed -n "/^define .*__callable_${view}_view__/,/^}/p" "$callable_ir")
        if [[ -z "$body" || "$body" == *'__ALC_'* || "$body" == *'valk.alloc.'* || "$body" == *'call ptr '* ]]; then
            echo "# Compatible callable view allocated an adapter on $target: $view"
            echo "$body"
            exit 1
        fi
    done
done

echo "> Conditional extraction of inline values does not allocate"
for target in linux-x64 macos-x64 macos-arm64 win-x64; do
    conditional_ir="$workdir/conditional-values-$target.ll"
    if ! ir_result "$conditional_ir"; then
        exit 1
    fi
    for kind in scalar aggregate; do
        body=$(sed -n "/^define .*__conditional_${kind}__/,/^}/p" "$conditional_ir")
        if [[ -z "$body" || "$body" != *'br i1 '* || "$body" != *'__panic__'* \
            || "$body" == *'__ALC_'* || "$body" == *'valk.alloc.'* || "$body" == *'__Pool__get__'* || "$body" == *'call ptr '* ]]; then
            echo "# Conditional inline extraction allocated or lost its guard on $target: $kind"
            echo "$body"
            exit 1
        fi
    done
done

echo "> Nonreturning operands terminate their block without new allocations"
for target in linux-x64 macos-x64 macos-arm64 win-x64; do
    termination_ir="$workdir/nonreturning-expressions-$target.ll"
    if ! ir_result "$termination_ir"; then
        exit 1
    fi
    for kind in call array; do
        body=$(sed -n "/^define .*__interrupted_${kind}__/,/^}/p" "$termination_ir")
        if [[ -z "$body" || "$body" != *'__exit_number__'* \
            || ( "$kind" == call && "$body" != *'__combine__'* ) \
            || "$body" == *'__ALC_'* || "$body" == *'valk.alloc.'* || "$body" == *'__Pool__get__'* ]]; then
            echo "# Nonreturning operand lost a reachable call or allocated storage on $target: $kind"
            echo "$body"
            exit 1
        fi
        if ! awk '
            /^  unreachable$/ { ended = 1; next }
            /^[^ ;]/ { ended = 0 }
            /^  [^;]/ && ended { exit 1 }
        ' <<< "$body"; then
            echo "# Instructions emitted after unreachable on $target: $kind"
            echo "$body"
            exit 1
        fi
    done
done

echo "> Function pointer calls and coroutines do not allocate closure adapters"
for target in linux-x64 macos-x64 macos-arm64 win-x64; do
    call_ir="$workdir/call-evaluation-$target.ll"
    if ! ir_result "$call_ir"; then
        exit 1
    fi
    direct=$(sed -n '/^define .*__pointer_call__/,/^}/p' "$call_ir")
    task=$(sed -n '/^define .*__pointer_task__/,/^}/p' "$call_ir")
    if [[ -z "$direct" || "$task" != *'__Coro__new__'* \
        || "$direct$task" == *'__ALC_'* || "$direct$task" == *'valk.alloc.'* \
        || "$direct$task" == *'__Pool__get__'* || "$direct$task" == *'closure_env'* ]]; then
        echo "# Function pointer call added closure storage or lost coroutine creation on $target"
        echo "$direct$task"
        exit 1
    fi
done

echo "> Adapt function pointers without allocating for known targets"
for target in linux-x64 macos-x64 macos-arm64 win-x64; do
    ir="$workdir/fnptr-closures-$target.ll"
    if ! out=$(ir_result "$ir"); then
        echo "# Failed to build function pointer closure fixture for $target"
        echo "$out"
        exit 1
    fi
    for name in known_pointer_closure known_literal_closure; do
        body=$(sed -n "/^define .*__${name}__/,/^}/p" "$ir")
        if [[ -z "$body" || "$body" != *'ptr null, 1'* \
            || "$body" == *'__ALC_'* || "$body" == *'valk.alloc.'* \
            || "$body" == *'closure_env'* || "$body" == *'<fnptr.closure.'* ]]; then
            echo "# Known function pointer acquired a closure environment on $target"
            echo "$body"
            exit 1
        fi
    done
    invoke=$(sed -n '/^define .*__<fnptr.invoke\./,/^}/p' "$ir")
    if ! grep -Eq '\(ptr %closure\.data, i64 (noundef )?%arg\.0\)' <<< "$invoke" \
        || ! grep -Eq 'call i64 %[^ ]+\(i64 %[^)]+\)' <<< "$invoke"; then
        echo "# Dynamic closure adapter did not forward the raw pointer signature on $target"
        echo "$invoke"
        exit 1
    fi
done

echo "> Keep bound and unbound method adapters distinct"
for target in linux-x64 macos-x64 macos-arm64 win-x64; do
    ir="$workdir/bound-callables-$target.ll"
    if ! out=$(ir_result "$ir"); then
        echo "# Failed to build method adapter fixture for $target"
        echo "$out"
        exit 1
    fi
    for name in unbound_class unbound_struct bound_class; do
        body=$(sed -n "/^define .*__${name}__/,/^}/p" "$ir")
        if [[ -z "$body" || "$body" == *'call '* || "$body" == *'closure_env'* ]]; then
            echo "# Method reference unexpectedly allocated or called a helper on $target"
            echo "$body"
            exit 1
        fi
        if [[ "$name" == unbound_* && "$body" != *'ptr null, 1'* ]]; then
            echo "# Unbound method retained an environment on $target"
            echo "$body"
            exit 1
        fi
    done
    class_adapter=$(sed -n '/^define internal .*valk.closure.adapter.*Counter__read__.*\.unbound"/,/^}/p' "$ir")
    struct_adapter=$(sed -n '/^define internal .*valk.closure.adapter.*Accumulator__add__.*\.unbound"/,/^}/p' "$ir")
    bound_adapter=$(sed -n '/^define internal .*valk.closure.adapter.*Accumulator__add__[0-9]*"/,/^}/p' "$ir")
    if [[ "$class_adapter" != *'(ptr %closure.data, ptr %arg.0, i64 %arg.1)'* \
        || "$struct_adapter" != *'(ptr %closure.data, { ptr, ptr } %arg.0, i64 %arg.1)'* \
        || "$bound_adapter" != *'(ptr %closure.data, i64 %arg.1)'* ]]; then
        echo "# Bound and unbound receiver signatures disagree on $target"
        echo "$class_adapter$struct_adapter$bound_adapter"
        exit 1
    fi
done

echo "> Check cleared references without allocating or checking plain numbers"
for target in linux-x64 macos-x64 macos-arm64 win-x64; do
    ir="$workdir/cleared-views-$target.ll"
    if ! out=$(ir_result "$ir"); then
        echo "# Failed to build cleared-view fixture for $target"
        echo "$out"
        exit 1
    fi
    for name in read_number read_callback read_pair read_borrowed_pair read_stable_cell; do
        body=$(sed -n "/^define .*__${name}__/,/^}/p" "$ir")
        if [[ -z "$body" || "$body" == *'__ALC_'* || "$body" == *'__Pool__get__'* || "$body" == *'valk.alloc.'* ]]; then
            echo "# Checked view read acquired an allocation on $target"
            echo "$body"
            exit 1
        fi
        presence_count=$(grep -c 'icmp ne ptr' <<< "$body")
        expected=1
        if [ "$name" = read_number ] || [ "$name" = read_stable_cell ]; then expected=0; fi
        if [ "$name" = read_pair ]; then expected=2; fi
        if [ "$presence_count" -ne "$expected" ]; then
            echo "# Unexpected presence checks for $name on $target: $presence_count"
            echo "$body"
            exit 1
        fi
    done
done

echo "> Sort with default and explicit comparators without allocating a comparator"
for target in linux-x64 macos-x64 macos-arm64 win-x64; do
    ir="$workdir/array-sorting-$target.ll"
    if ! out=$(ir_result "$ir"); then
        echo "# Failed to build array-sorting fixture for $target"
        echo "$out"
        exit 1
    fi
    # The merge itself takes spare storage, in array_sort_plain / array_stable_order
    for name in sort_numbers sort_slices sort sort_with sort_after; do
        body=$(sed -n "/^define .*__${name}__/,/^}/p" "$ir")
        if [[ -z "$body" || "$body" == *'__ALC_'* || "$body" == *'__Pool__get__'* || "$body" == *'valk.alloc.'* ]]; then
            echo "# Array sorting acquired an allocation on $target: $name"
            echo "$body"
            exit 1
        fi
    done
done

echo "> Check enum storage and exhaustive matches without allocating"
for target in linux-x64 macos-x64 macos-arm64 win-x64; do
    ir="$workdir/enum-safety-$target.ll"
    if ! out=$(ir_result "$ir"); then
        echo "# Failed to build enum-safety fixture for $target"
        echo "$out"
        exit 1
    fi
    for name in read_enum read_zero_enum choose default_enum arithmetic; do
        body=$(sed -n "/^define .*__${name}__/,/^}/p" "$ir")
        if [[ -z "$body" || "$body" == *'__ALC_'* || "$body" == *'__Pool__get__'* || "$body" == *'valk.alloc.'* ]]; then
            echo "# Enum safety acquired an allocation on $target: $name"
            echo "$body"
            exit 1
        fi
        presence_count=$(grep -c 'icmp ne i64' <<< "$body")
        expected=0
        if [ "$name" = read_enum ] || [ "$name" = arithmetic ]; then expected=1; fi
        if [ "$presence_count" -ne "$expected" ]; then
            echo "# Unexpected enum presence checks for $name on $target: $presence_count"
            echo "$body"
            exit 1
        fi
        if [ "$name" = choose ] && [ "$(grep -c 'icmp eq i64' <<< "$body")" -ne 2 ]; then
            echo "# Exhaustive enum match skipped a case check on $target"
            echo "$body"
            exit 1
        fi
        if [ "$name" = arithmetic ] && [ "$(grep -c 'call .*__index__' <<< "$body")" -ne 1 ]; then
            echo "# Enum arithmetic evaluated its index more than once on $target"
            echo "$body"
            exit 1
        fi
    done
done

echo "> Preserve enum borrows without allocating conversion storage"
for target in linux-x64 macos-x64 macos-arm64 win-x64; do
    ir="$workdir/enum-representations-$target.ll"
    if ! out=$(ir_result "$ir"); then
        echo "# Failed to build enum representation fixture for $target"
        echo "$out"
        exit 1
    fi
    for name in read_optional replace_row read_row; do
        body=$(sed -n "/^define .*__${name}__/,/^}/p" "$ir")
        if [[ -z "$body" || "$body" == *'__ALC_'* || "$body" == *'__Pool__get__'* || "$body" == *'valk.alloc.'* ]]; then
            echo "# Enum borrow acquired an allocation on $target: $name"
            echo "$body"
            exit 1
        fi
    done
done

echo "> Read enum storage and mutate independent copies without allocating"
for target in linux-x64 macos-x64 macos-arm64 win-x64; do
    ir="$workdir/enum-storage-$target.ll"
    if ! out=$(ir_result "$ir"); then
        echo "# Failed to build enum storage fixture for $target"
        echo "$out"
        exit 1
    fi
    for name in read_enum read_bound read_generic modify_copy; do
        body=$(sed -n "/^define .*__${name}__/,/^}/p" "$ir")
        if [[ -z "$body" || "$body" == *'__ALC_'* || "$body" == *'__Pool__get__'* || "$body" == *'valk.alloc.'* ]]; then
            echo "# Enum storage access acquired an allocation on $target: $name"
            echo "$body"
            exit 1
        fi
    done
done

echo "> Elide closure environments for local bound-method calls, including loops"
for target in linux-x64 macos-x64 macos-arm64 win-x64; do
    ir="$workdir/bound-locals-$target.ll"
    if ! out=$(ir_result "$ir"); then
        echo "# Failed to build local bound-method fixture for $target"
        echo "$out"
        exit 1
    fi
    for name in local_binding loop_binding from_factory; do
        body=$(sed -n "/^define .*__${name}__/,/^}/p" "$ir")
        if [[ -z "$body" || "$body" == *'__ALC_'* || "$body" == *'__Pool__get__'* || "$body" == *'valk.alloc.'* || "$body" != *'__Counter__add__'* ]]; then
            echo "# Local binding did not become a direct call on $target: $name"
            echo "$body"
            exit 1
        fi
        if [ "$name" = from_factory ] && [ "$(grep -c 'call .*__Factory__make__' <<< "$body")" -ne 1 ]; then
            echo "# Bound receiver expression did not execute once on $target"
            echo "$body"
            exit 1
        fi
    done
done

echo "> Evaluate temporary array borrows once without allocating helper storage"
for target in linux-x64 macos-x64 macos-arm64 win-x64; do
    ir="$workdir/borrow-evaluation-$target.ll"
    if ! out=$(ir_result "$ir"); then
        echo "# Failed to build borrow evaluation fixture for $target"
        echo "$out"
        exit 1
    fi
    for name in borrow_temporary borrow_nested; do
        body=$(sed -n "/^define .*__${name}__/,/^}/p" "$ir")
        indexes=1
        if [ "$name" = borrow_nested ]; then indexes=2; fi
        if [[ -z "$body" || "$body" == *'__ALC_'* || "$body" == *'__Pool__get__'* || "$body" == *'valk.alloc.'* ]] \
            || [ "$(grep -c 'call .*__Factory__arrays*__' <<< "$body")" -ne 1 ] \
            || [ "$(grep -c 'call .*__Factory__index__' <<< "$body")" -ne "$indexes" ]; then
            echo "# Borrow source or index was repeated, or helper storage allocated, on $target: $name"
            echo "$body"
            exit 1
        fi
    done
done

echo "> Keep slice access bounds and storage together without allocating"
for target in linux-x64 macos-x64 macos-arm64 win-x64; do
    ir="$workdir/index-storage-$target.ll"
    if ! out=$(ir_result "$ir"); then
        echo "# Failed to build slice selection fixture for $target"
        echo "$out"
        exit 1
    fi
    for name in read_selected write_selected borrow_selected range_selected; do
        body=$(sed -n "/^define .*__${name}__/,/^}/p" "$ir")
        if [[ -z "$body" || "$body" == *'__ALC_'* || "$body" == *'__Pool__get__'* || "$body" == *'valk.alloc.'* ]] \
            || [ "$(grep -c 'call .*__Holder__shrink__' <<< "$body")" -ne 1 ]; then
            echo "# Slice selection repeated its index or allocated helper storage on $target: $name"
            echo "$body"
            exit 1
        fi
    done
done

echo "> Evaluate managed-store owners once without allocating helper storage"
for target in linux-x64 macos-x64 macos-arm64 win-x64; do
    ir="$workdir/owner-stores-$target.ll"
    if ! out=$(ir_result "$ir"); then
        echo "# Failed to build managed-store fixture for $target"
        echo "$out"
        exit 1
    fi
    for name in store_inline store_element store_borrowed_part store_borrowed_item; do
        body=$(sed -n "/^define .*__${name}__/,/^}/p" "$ir")
        if [[ -z "$body" || "$body" == *'__ALC_'* || "$body" == *'__Pool__get__'* || "$body" == *'valk.alloc.'* ]] \
            || [ "$(grep -c 'call .*__Factory__' <<< "$body")" -ne 1 ]; then
            echo "# Store repeated its owner or allocated helper storage on $target: $name"
            echo "$body"
            exit 1
        fi
    done
done

echo "> Borrow managed fixed-array slots without copying their values"
for target in linux-x64 macos-x64 macos-arm64 win-x64; do
    ir="$workdir/fixed-element-borrows-$target.ll"
    if ! out=$(ir_result "$ir"); then
        echo "# Failed to build fixed-element borrow fixture for $target"
        echo "$out"
        exit 1
    fi
    for name in borrow_nullable borrow_required; do
        body=$(sed -n "/^define .*__${name}__/,/^}/p" "$ir")
        if [[ -z "$body" || "$body" == *'__ALC_'* || "$body" == *'__Pool__get__'* || "$body" == *'valk.alloc.'* || "$body" == *'__property_get__'* ]]; then
            echo "# Fixed-element borrow copied its value or allocated on $target: $name"
            echo "$body"
            exit 1
        fi
    done
done

echo "> Evaluate fixed-range sources and bounds once without helper allocation"
for target in linux-x64 macos-x64 macos-arm64 win-x64; do
    ir="$workdir/fixed-range-evaluation-$target.ll"
    if ! out=$(ir_result "$ir"); then
        echo "# Failed to build fixed-range fixture for $target"
        echo "$out"
        exit 1
    fi
    for name in copy_property copy_borrowed; do
        body=$(sed -n "/^define .*__${name}__/,/^}/p" "$ir")
        if [[ -z "$body" || "$body" == *'__ALC_'* || "$body" == *'__Pool__get__'* || "$body" == *'valk.alloc.'* ]] \
            || [ "$(grep -c 'call .*__Factory__' <<< "$body")" -ne 2 ] \
            || [ "$(grep -c 'call .*__Factory__start__' <<< "$body")" -ne 1 ]; then
            echo "# Fixed range repeated its source or start, or allocated, on $target: $name"
            echo "$body"
            exit 1
        fi
    done
done

echo "> Preserve matrix row strides without allocating borrow adapters"
for target in linux-x64 macos-x64 macos-arm64 win-x64; do
    ir="$workdir/matrix-borrows-$target.ll"
    if ! out=$(ir_result "$ir"); then
        echo "# Failed to build matrix borrow fixture for $target"
        echo "$out"
        exit 1
    fi
    for name in borrow_rows row_view read_row; do
        body=$(sed -n "/^define .*__${name}__/,/^}/p" "$ir")
        if [[ -z "$body" || "$body" == *'__ALC_'* || "$body" == *'__Pool__get__'* || "$body" == *'valk.alloc.'* ]]; then
            echo "# Matrix borrow or row access allocated on $target: $name"
            echo "$body"
            exit 1
        fi
        if [ "$name" = read_row ] && [[ "$body" != *'getelementptr inbounds [2 x i64]'* ]]; then
            echo "# Matrix access lost its row stride on $target"
            echo "$body"
            exit 1
        fi
    done
done

echo "> Copy bounded matrix pointers with the full row layout and no heap adapter"
for target in linux-x64 macos-x64 macos-arm64 win-x64; do
    ir="$workdir/pointer-array-copies-$target.ll"
    if ! out=$(ir_result "$ir"); then
        echo "# Failed to build pointer array-copy fixture for $target"
        echo "$out"
        exit 1
    fi
    for name in copy_rows widen_rows; do
        body=$(sed -n "/^define .*__${name}__/,/^}/p" "$ir")
        if [[ -z "$body" || "$body" == *'__ALC_'* || "$body" == *'__Pool__get__'* || "$body" == *'valk.alloc.'* || "$body" != *'load [3 x [2 x i64]]'* ]]; then
            echo "# Pointer copy lost its row layout or allocated on $target: $name"
            echo "$body"
            exit 1
        fi
    done
done

echo "> Call custom iterators with defaults and no heap adapter"
for target in linux-x64 macos-x64 macos-arm64 win-x64; do
    ir="$workdir/iterator-contracts-$target.ll"
    if ! out=$(ir_result "$ir"); then
        echo "# Failed to build iterator contract fixture for $target"
        echo "$out"
        exit 1
    fi
    for name in default_sum infallible_sum; do
        body=$(sed -n "/^define .*__${name}__/,/^}/p" "$ir")
        if [[ -z "$body" || "$body" == *'__ALC_'* || "$body" == *'__Pool__get__'* || "$body" == *'valk.alloc.'* ]]; then
            echo "# Custom iterator allocated helper storage on $target: $name"
            echo "$body"
            exit 1
        fi
        default=73
        if [ "$name" = infallible_sum ]; then default=19; fi
        if ! grep -q "call .*___next__.*i64 $default)" <<< "$body"; then
            echo "# Custom iterator did not pass its default argument on $target: $name"
            echo "$body"
            exit 1
        fi
    done
done

echo "> Infer custom iterator calls without allocating an adapter"
for target in linux-x64 macos-x64 macos-arm64 win-x64; do
    ir="$workdir/generic-iterators-$target.ll"
    if ! out=$(ir_result "$ir"); then
        echo "# Failed to build iterator contract fixture for $target"
        echo "$out"
        exit 1
    fi
    for name in generic_sum generic_tuple_sum; do
        body=$(sed -n "/^define .*__${name}__/,/^}/p" "$ir")
        if [[ -z "$body" || "$body" == *'__ALC_'* || "$body" == *'__Pool__get__'* || "$body" == *'valk.alloc.'* ]]; then
            echo "# Custom iterator allocated helper storage on $target: $name"
            echo "$body"
            exit 1
        fi
        default=73
        if [ "$name" = generic_tuple_sum ]; then default=19; fi
        if ! grep -q "call .*___next__.*i64 $default)" <<< "$body"; then
            echo "# Custom iterator did not pass its default argument on $target: $name"
            echo "$body"
            exit 1
        fi
    done
done

echo "> Lower extern struct arguments and results for the C ABI of each target"
check_c_abi() {
    local target="$1"
    shift
    local ir="$workdir/c-abi-$target.ll" line
    if ! out=$(ir_result "$ir"); then
        echo "# Failed to build the C ABI fixture for $target"
        echo "$out"
        exit 1
    fi
    for line in "$@"; do
        if ! grep -qxF "$line" "$ir"; then
            echo "# Missing C ABI declaration on $target: $line"
            grep '^declare' "$ir" | grep -v 'valk\|pthread'
            exit 1
        fi
    done
}
check_c_abi linux-x64 \
    'declare { <2 x float>, float } @"v3_make"(float)' \
    'declare i32 @"col_sum"(i32)' \
    'declare i32 @"s3_sum"(i48)' \
    'declare double @"df_sum"(double, float)' \
    'declare void @"cam_make"(ptr sret([44 x i8]) align 4, float)' \
    'declare float @"v3_many"(<2 x float>, float, <2 x float>, float, <2 x float>, float, <2 x float>, float, ptr byval([12 x i8]) align 8)' \
    'declare void @"ints_then_pair"(ptr sret([20 x i8]) align 4, i64, i64, i64, i64, i64, ptr byval([16 x i8]) align 8)' \
    'declare double @"doubles_then_v2"(double, double, double, double, double, double, double, double, ptr byval([8 x i8]) align 8)' \
    'declare i32 @"small"(i8 zeroext, i8 signext, i16 zeroext, i16 signext)'
check_c_abi macos-arm64 \
    'declare { float, float, float } @"v3_make"(float)' \
    'declare float @"v3_sum"([3 x float])' \
    'declare double @"df_sum"([2 x i64])' \
    'declare i32 @"col_sum"(i64)' \
    'declare float @"mat_sum"(ptr)' \
    'declare void @"mat_make"(ptr sret([64 x i8]) align 4, float)'
# AAPCS64 as on macOS, but the callee extends small integers
check_c_abi linux-arm64 \
    'declare { float, float, float } @"v3_make"(float)' \
    'declare double @"doubles_then_v2"(double, double, double, double, double, double, double, double, [2 x float])' \
    'declare void @"mat_make"(ptr sret([64 x i8]) align 4, float)' \
    'declare i32 @"small"(i8, i8, i16, i16)' \
    'declare i1 @"b_not"(i1)'
check_c_abi win-x64 \
    'declare void @"v3_make"(ptr sret([12 x i8]) align 4, float)' \
    'declare float @"v2_sum"(i64)' \
    'declare i64 @"v2_make"(float)' \
    'declare i32 @"s3_sum"(ptr)' \
    'declare i32 @"tex_sum"(ptr, i64, i32)'

echo "> Tag Array fields and element slots for alias analysis, never raw pointer access"
alias_ir="$workdir/alias-tags.ll"
if ! out=$(ir_result "$alias_ir"); then
    echo "# Failed to build alias tag fixture"
    echo "$out"
    exit 1
fi
set_body=$(sed -n '/^define .*sequence\.set/,/^}/p' "$alias_ir")
raw_body=$(sed -n '/^define .*__raw_store__/,/^}/p' "$alias_ir")
if ! grep -q 'store double .*, !tbaa !7$' <<< "$set_body" \
    || ! grep -q 'load i64, ptr .*, !tbaa !6$' <<< "$set_body" \
    || grep -q 'tbaa' <<< "$raw_body" \
    || ! grep -q '^!7 = !{!5, !5, i64 0}$' "$alias_ir" \
    || ! grep -q '^define .*__get_typed_pool__.* noinline ' "$alias_ir"; then
    echo "# Alias tags are missing or on raw pointer access, or get_typed_pool can be inlined"
    echo "$set_body"
    echo "$raw_body"
    exit 1
fi

echo "> Build a returned structure in the region of the caller that keeps it to itself"
region_ir="$workdir/regions.ll"
if ! out=$("$VALK" build "$DIR/regions.valk" --release --ir --no-warn -o "$region_ir" 2>&1); then
    echo "# Failed to build the regions fixture"
    echo "$out"
    exit 1
fi
copy_body=$(sed -n '/^define .*__Node__tree__[0-9]*\.rg"(ptr %rg\.in\.0, /,/^}/p' "$region_ir")
host_body=$(sed -n '/^define .*__in_region__[0-9]*"(/,/^}/p' "$region_ir")
# Dead region/heap branches are pruned at patch time, leaving direct region_alloc calls
# The region is a record of the thread's region stack, not memory of the frame
if [[ -z "$copy_body" || "$copy_body" == *'__Pool__get__'* || "$copy_body" == *'br i1 false, label %rg.object'* ]] \
    || [ "$(grep -c '__region_alloc__.*(ptr %rg\.in\.0, ' <<< "$copy_body")" -ne 2 ] \
    || [ "$(grep -c 'call .*__Node__tree__[0-9]*\.rg"(ptr %rg\.in\.0, ' <<< "$copy_body")" -ne 2 ] \
    || [[ "$host_body" == *' = alloca [32 x i64]'* || "$host_body" != *'%"rg.0" = call '*'ptr @'*'__region_init__'* || "$host_body" != *'__region_exit__'* ]] \
    || [ "$(grep -c 'call .*__Node__tree__[0-9]*\.rg"(ptr %"rg\.0", ' <<< "$host_body")" -ne 1 ] \
    || grep -q 'call .*__Node__tree__[0-9]*"(' <<< "$host_body"; then
    echo "# The tree is not built in a region of in_region, or its copy still asks the collector"
    echo "$host_body"
    echo "$copy_body"
    exit 1
fi

echo "> Emit nounwind on Valk functions, cold noreturn on panic, and inbounds on bounds-checked GEPs"
if ! grep -q '^define .*__panic__.* nounwind cold noreturn' "$region_ir" \
    || ! grep -q '^define .*__in_region__.* nounwind ' "$region_ir" \
    || ! grep -q 'getelementptr inbounds ' "$alias_ir"; then
    echo "# Missing nounwind, cold noreturn on panic, or inbounds GEP"
    grep '^define .*__panic__' "$region_ir"
    exit 1
fi

echo "> Version counted slice loops with pre-loop bounds guards while preserving out-of-bounds panics"
loop_src="$workdir/loop-bounds.valk"
loop_ir="$workdir/loop-bounds.ll"
loop_bin="$workdir/loop-bounds"
cat > "$loop_src" << 'EOF'
fn merge_step(dst: local mut &[i32], src: local &[i32], left: uint, mid: uint, right: uint) {
    let i = left
    let j = mid + 1
    let k = left
    while i <= mid && j <= right {
        if src[i] <= src[j] {
            dst[k] = src[i]
            i++
        } else {
            dst[k] = src[j]
            j++
        }
        k++
    }
    while i <= mid {
        dst[k] = src[i]
        i++
        k++
    }
}

fn fill_stride(buf: local mut &[u8], limit: uint, step: uint) {
    let m: uint = 0
    while m <= limit {
        buf[m] = 7
        m += step
    }
}

fn pre_inc_read(buf: local &[u8], limit: uint) uint {
    let i: uint = 0
    let sum: uint = 0
    while i <= limit {
        i++
        sum += buf[i].to(uint)
    }
    return sum
}

fn cast_same(buf: local &[u8], limit: uint) uint $noinline {
    let i: uint = 0
    let sum: uint = 0
    while i < limit {
        sum += buf[i.to(int).to(uint)].to(uint)
        i++
    }
    return sum
}

fn cast_index(buf: local &[u8], limit: uint) uint $noinline {
    let i: uint = 0
    let sum: uint = 0
    while i < limit {
        sum += buf[i.to(i8).to(uint)].to(uint)
        i++
    }
    return sum
}

fn cast_local(buf: local mut &[u8], limit: uint) $noinline {
    let i: uint = 0
    while i < limit {
        let at = i.to(i8).to(uint)
        buf[at] = 1
        i++
    }
}

fn cast_counter(buf: local &[u8], limit: uint, start: uint) uint $noinline {
    let i: uint = 0
    let k = start
    let sum: uint = 0
    while i < limit {
        sum += buf[k.to(i8).to(uint)].to(uint)
        i++
        k++
    }
    return sum
}

fn main(args: Array[String]) i32 {
    let mode = args.length > 1 ? args[1] : "ok"
    if mode == "ok" {
        let src = [i32]{ 1, 5, 2, 4 }
        let dst = [i32]{ 0 x 4 }
        merge_step(dst, src, 0, 1, 3)
        let buf = [u8]{ 0 x 6 }
        fill_stride(buf, 5, 2)
        if dst[0] != 1 || dst[1] != 2 || dst[2] != 4 || dst[3] != 5 : return 1
        if buf[0] != 7 || buf[2] != 7 || buf[4] != 7 : return 2
        if pre_inc_read(buf, 3) != 14 : return 3
        let ones = [u8]{ 1 x 200 }
        if cast_same(ones, 200) != 200 : return 4
        if cast_index(ones, 128) != 128 : return 5
        cast_local(ones, 128)
        if cast_counter(ones, 28, 100) != 28 : return 6
        return 0
    }
    if mode == "oob-direct" {
        let buf = [u8]{ 0 x 4 }
        fill_stride(buf, 4, 2)
        return 0
    }
    if mode == "oob-counter" {
        let src = [i32]{ 1, 5, 2, 4 }
        let dst = [i32]{ 0 x 2 }
        merge_step(dst, src, 0, 1, 3)
        return 0
    }
    if mode == "oob-preinc" {
        let buf = [u8]{ 1 x 4 }
        let _ = pre_inc_read(buf, 3)
        return 0
    }
    if mode == "oob-max" {
        let buf = [u8]{ 0 x 4 }
        fill_stride(buf, uint.$max, 1)
        return 0
    }
    // 128.to(i8) is negative, so the index is far past the end
    let wide = [u8]{ 1 x 200 }
    if mode == "oob-cast" {
        let _ = cast_index(wide, 200)
        return 0
    }
    if mode == "oob-cast-local" {
        cast_local(wide, 200)
        return 0
    }
    if mode == "oob-cast-counter" {
        let _ = cast_counter(wide, 20, 150)
        return 0
    }
    return 9
}
EOF
if ! out=$("$VALK" build "$loop_src" --opt --ir --no-warn -o "$loop_ir" 2>&1); then
    echo "# Failed to emit IR for loop bounds fixture"
    echo "$out"
    exit 1
fi
merge_body=$(sed -n '/^define .*__merge_step__/,/^}/p' "$loop_ir")
stride_body=$(sed -n '/^define .*__fill_stride__/,/^}/p' "$loop_ir")
if [[ "$merge_body" != *'while.fast'* || "$merge_body" != *'while.slow'* || "$merge_body" != *'getelementptr inbounds'* ]] \
    || [[ "$stride_body" != *'while.fast'* || "$stride_body" != *'while.slow'* ]]; then
    echo "# Counted slice loops did not emit versioned fast/slow loops with inbounds GEP"
    echo "$merge_body"
    exit 1
fi
same_body=$(sed -n '/^define .*__cast_same__/,/^}/p' "$loop_ir")
if [[ "$same_body" != *'while.fast'* ]]; then
    echo "# A same-size cast of the index should keep the versioned loop"
    echo "$same_body"
    exit 1
fi
if ! out=$("$VALK" build "$loop_src" --opt --no-warn -o "$loop_bin" 2>&1); then
    echo "# Failed to compile loop bounds fixture"
    echo "$out"
    exit 1
fi
if ! "$loop_bin" ok; then
    echo "# Loop bounds fixture failed valid case"
    exit 1
fi
for mode in oob-direct oob-counter oob-preinc oob-max oob-cast oob-cast-local oob-cast-counter; do
    if out=$("$loop_bin" "$mode" 2>&1); then
        echo "# Loop bounds fixture did NOT panic on $mode"
        exit 1
    fi
    if [[ "$out" != *'Index out of bounds'* ]]; then
        echo "# Unexpected failure output on $mode: $out"
        exit 1
    fi
done

echo "> Loops that read blocks test their bounds once and still panic out of bounds"
block_src="$workdir/loop-blocks.valk"
block_ir="$workdir/loop-blocks.ll"
block_bin="$workdir/loop-blocks"
cat > "$block_src" << 'EOF'
fn sum_sub(v: local &[u8], start: uint) uint $noinline {
    let t: uint = 0
    let i = start
    while v.length - i >= 4 {
        t += v[i].to(uint) + v[i + 1].to(uint) * 2 + v[i + 2].to(uint) * 3 + v[i + 3].to(uint) * 4
        i += 4
    }
    return t
}

fn sum_add(v: local &[u8], start: uint) uint $noinline {
    let t: uint = 0
    let i = start
    while i + 3 < v.length {
        t += v[i].to(uint) + v[1 + i].to(uint) * 2 + v[i + 2].to(uint) * 3 + v[i + 3].to(uint) * 4
        i = i + 4
    }
    return t
}

fn sum_slow(v: local &[u8], start: uint) uint {
    let t: uint = 0
    let at = start
    while at + 4 <= v.length {
        each 0 .. 4 as k : t += v[at + k].to(uint) * (k + 1)
        at += 4
    }
    return t
}

fn find(v: local &[u8], ch: u8) uint $noinline {
    let i: uint = 0
    while v.length - i >= 16 {
        let hits = $mask_bits($eq($load[u8x16](v, i), $splat[u8x16](ch)))
        if hits != 0 : return i + hits.trailing_zeros()
        i += 16
    }
    while i < v.length {
        if v[i] == ch : return i
        i++
    }
    return v.length
}

fn copy(from: local &[u8], to: local mut &[u8]) $noinline {
    let i: uint = 0
    while from.length - i >= 4 {
        to[i] = from[i]
        to[i + 3] = from[i + 3]
        i += 4
    }
}

fn past_block(v: local &[u8]) uint $noinline {
    let t: uint = 0
    let i: uint = 0
    while v.length - i >= 4 {
        t += v[i + 4].to(uint)
        i += 4
    }
    return t
}

fn grows_first(v: local &[u8]) uint $noinline {
    let t: uint = 0
    let i: uint = 0
    while v.length - i >= 4 {
        i += 2
        t += v[i + 2].to(uint)
        i += 2
    }
    return t
}

fn big_step(v: local &[u8]) uint $noinline {
    let t: uint = 0
    let i: uint = 0
    while v.length - i >= 2 {
        t += v[i].to(uint) + v[i + 1].to(uint)
        i += 3
    }
    return t
}

fn branch_step(v: local &[u8]) uint $noinline {
    let t: uint = 0
    let i: uint = 0
    while v.length - i >= 2 {
        t += v[i + 1].to(uint)
        if v[i] == 'x' {
            i += 2
            continue
        }
        i++
    }
    return t
}

fn swapped(v: local &[u8], w: local &[u8]) uint $noinline {
    let t: uint = 0
    let i: uint = 0
    let now = w
    while v.length - i >= 4 {
        t += now[i + 3].to(uint)
        now = v
        i += 4
    }
    return t
}

fn jump(i: uint) (uint, uint) $noinline {
    return (i + 9, 1)
}

fn unpacked(v: local &[u8]) uint $noinline {
    let t: uint = 0
    let i: uint = 0
    while v.length - i >= 4 {
        t += v[i + 3].to(uint)
        let next, n = jump(i)
        i = next
        t += n
    }
    return t
}

fn goes_back(v: local &[u8]) uint $noinline {
    let t: uint = 0
    let i: uint = 2
    while v.length - i >= 4 {
        i -= 3
        t += v[i].to(uint)
        i += 4
    }
    return t
}

fn atomic_store_step(v: local &[u8]) uint $noinline {
    let t: uint = 0
    let i: uint = 0
    while v.length - i >= 4 {
        atomic_store(i, 999999)
        t += v[i].to(uint)
        i += 4
    }
    return t
}

fn atomic_op_step(v: local &[u8]) uint $noinline {
    let t: uint = 0
    let i: uint = 0
    while v.length - i >= 4 {
        let _ = atomic(i + 999999)
        t += v[i].to(uint)
        i += 4
    }
    return t
}

fn main(args: Array[String]) i32 {
    let text = "xbcdxfghijxlmnopqrstuvwxyzabcdexghijklmnxp"
    let short: local &[u8] = "abc"
    let mode = args.length > 1 ? args[1] : "ok"
    if mode == "ok" {
        each 0 .. text.length + 1 as length {
            let v = text.view(0, length)
            if sum_sub(v, 0) != sum_slow(v, 0) || sum_add(v, 0) != sum_slow(v, 0) : return 1
            if sum_add(v, length + 5) != 0 : return 2
            if find(v, '!') != length : return 3
            each 0 .. length as at {
                if v[find(v, v[at])] != v[at] : return 4
            }
            let out = [u8]{ 0 x length }
            copy(v, out)
            if length >= 4 && (out[0] != v[0] || out[3] != v[3]) : return 5
            if branch_step(v) == 0 && length > 1 : return 6
        }
        return 0
    }
    let v = text.view(0, 8)
    // The length minus a start past it wraps, so the loop is entered
    if mode == "oob-start" : sum_sub(v, 9)
    // The start plus the block wraps
    if mode == "oob-wrap" : sum_add(v, uint.$max - 2)
    if mode == "oob-past" : past_block(v)
    if mode == "oob-grown" : grows_first(v)
    if mode == "oob-step" : big_step(v)
    if mode == "oob-other" : copy(v, [u8]{ 0 x 7 })
    if mode == "oob-swapped" : swapped(v, short)
    if mode == "oob-unpacked" : unpacked(v)
    if mode == "oob-back" : goes_back(v)
    if mode == "oob-atomic-store" : atomic_store_step(v)
    if mode == "oob-atomic-op" : atomic_op_step(v)
    return 9
}
EOF
if ! out=$("$VALK" build "$block_src" --opt --ir --no-warn -o "$block_ir" 2>&1) || ! out=$("$VALK" build "$block_src" --opt --no-warn -o "$block_bin" 2>&1); then
    echo "# Failed to compile loop blocks fixture"
    echo "$out"
    exit 1
fi
for name in sum_sub sum_add find copy branch_step; do
    body=$(sed -n "/^define .*__${name}__/,/^}/p" "$block_ir")
    fast=$(sed -n '/^while.fast/,/^while.slow/p' <<< "$body")
    if [[ -z "$fast" || "$fast" == *panic* ]]; then
        echo "# The fast loop of $name is missing or checks its bounds"
        echo "$body"
        exit 1
    fi
done
for name in past_block grows_first big_step swapped unpacked goes_back atomic_store_step atomic_op_step; do
    if sed -n "/^define .*__${name}__/,/^}/p" "$block_ir" | grep -q '^while.fast'; then
        echo "# $name can leave its slice, so its checks must stay"
        exit 1
    fi
done
if ! "$block_bin" ok; then
    echo "# Loop blocks fixture failed valid case"
    exit 1
fi
for mode in oob-start oob-wrap oob-past oob-grown oob-step oob-other oob-swapped oob-unpacked oob-back oob-atomic-store oob-atomic-op; do
    if out=$("$block_bin" "$mode" 2>&1) || [[ "$out" != *'Index out of bounds'* ]]; then
        echo "# Loop blocks fixture did not panic on $mode: $out"
        exit 1
    fi
done

echo "> Loops over atomic views and number ranges test their bounds once and still panic out of bounds"
view_src="$workdir/loop-views.valk"
view_ir="$workdir/loop-views.ll"
view_bin="$workdir/loop-views"
cat > "$view_src" << 'EOF'
fn dot_while(a: atomic Array[int], b: atomic Array[int], n: uint) int $noinline {
    let x = a.view()
    let y = b.view()
    let t: int = 0
    let k: uint = 0
    while k < n {
        t += x[k] * y[k]
        k++
    }
    return t
}

fn dot_each(a: atomic Array[int], b: atomic Array[int], n: uint) int $noinline {
    let x = a.view()
    let y = b.view()
    let t: int = 0
    each 0 .. n as k : t += x[k] * y[k]
    return t
}

fn sum_from(v: local &[int], start: uint, count: uint) int $noinline {
    let t: int = 0
    each start .. count as k, position : t += v[k] * (position.to(int) + 1)
    return t
}

// Another thread can shorten the array itself, so its length is read every round
fn sum_array(a: atomic Array[int], n: uint) int $noinline {
    let t: int = 0
    each 0 .. n as k : t += a[k]
    return t
}

fn moved(v: local &[int], n: uint) int $noinline {
    let t: int = 0
    each 0 .. n as k {
        k = k * 2
        t += v[k]
    }
    return t
}

fn stale(v: local &[int], n: uint) int $noinline {
    let t: int = 0
    let k: uint = 100
    let at: uint = 0
    let start: uint = 0
    while at < n {
        t += v[k]
        k = start + at
        at++
    }
    return t
}

fn grows(v: local &[int], n: uint) int $noinline {
    let t: int = 0
    let at: uint = 0
    let start: uint = 0
    while at < n {
        let k = start + at
        t += v[k]
        start += 2
        at++
    }
    return t
}

fn main(args: Array[String]) i32 {
    let numbers = Array[int]{ 1, 2, 3, 4, 5, 6, 7, 8 }
    let a: atomic Array[int] = Array[int]{ 1, 2, 3, 4, 5, 6, 7, 8 }
    let b: atomic Array[int] = Array[int]{ 2, 2, 2, 2, 2, 2, 2 }
    let mode = args.length > 1 ? args[1] : "ok"
    if mode == "ok" {
        each 0 .. 8 as n {
            let size = n.to(uint)
            let want: int = n * (n + 1)
            if dot_while(a, b, size) != want || dot_each(a, b, size) != want : return 1
            if sum_array(a, size) * 2 != want : return 2
        }
        if sum_from(numbers, 5, 3) != 6 + 14 + 24 || sum_from(numbers, 8, 0) != 0 : return 3
        // Nothing is read, so a start past the end is fine
        if sum_from(numbers, uint.$max, 0) != 0 : return 4
        if moved(numbers, 4) != 1 + 3 + 5 + 7 || grows(numbers, 3) != 1 + 4 + 7 : return 5
        return 0
    }
    // The second view is one shorter
    if mode == "oob-while" : dot_while(a, b, 8)
    if mode == "oob-each" : dot_each(a, b, 8)
    if mode == "oob-array" : sum_array(a, 9)
    if mode == "oob-start" : sum_from(numbers, 6, 3)
    if mode == "oob-wrap" : sum_from(numbers, uint.$max, 2)
    if mode == "oob-moved" : moved(numbers, 5)
    if mode == "oob-stale" : stale(numbers, 2)
    if mode == "oob-grows" : grows(numbers, 4)
    return 9
}
EOF
if ! out=$("$VALK" build "$view_src" --opt --ir --no-warn -o "$view_ir" 2>&1) || ! out=$("$VALK" build "$view_src" --opt --no-warn -o "$view_bin" 2>&1); then
    echo "# Failed to compile loop views fixture"
    echo "$out"
    exit 1
fi
for name in dot_while dot_each sum_from; do
    fast=$(sed -n "/^define .*__${name}__/,/^}/p" "$view_ir" | sed -n '/^while.fast/,/^while.slow/p')
    if [[ -z "$fast" || "$fast" == *panic* ]]; then
        echo "# The fast loop of $name is missing or checks its bounds"
        exit 1
    fi
done
for name in sum_array moved stale grows; do
    if sed -n "/^define .*__${name}__/,/^}/p" "$view_ir" | grep -q '^while.fast'; then
        echo "# $name can leave its sequence, so its checks must stay"
        exit 1
    fi
done
if ! "$view_bin" ok; then
    echo "# Loop views fixture failed valid case"
    exit 1
fi
for mode in oob-while oob-each oob-array oob-start oob-wrap oob-moved oob-stale oob-grows; do
    if out=$("$view_bin" "$mode" 2>&1) || [[ "$out" != *'Index out of bounds'* ]]; then
        echo "# Loop views fixture did not panic on $mode: $out"
        exit 1
    fi
done

echo "> Exit loop regions on early return from a value scope in a suspending function"
vscope_src="$workdir/vscope-region-exit.valk"
vscope_ir="$workdir/vscope-region-exit.ll"
cat > "$vscope_src" << 'EOF'
class VsNode {
    v: int (1)
    l: ?VsNode (null)
    r: ?VsNode (null)
    static fn tree(d: int) VsNode {
        if d == 0 : return VsNode {}
        return VsNode { l: VsNode.tree(d - 1), r: VsNode.tree(d - 1) }
    }
    fn sum() int {
        let s = this.v
        let l = this.l
        if isset(l) : s += l.sum()
        let r = this.r
        if isset(r) : s += r.sum()
        return s
    }
}
fn susp_noop() $suspend {}
fn find_in_vscope(limit: uint) uint {
    let res = {
        let i: uint = 0
        while i < limit {
            let t = VsNode.tree(3)
            if t.sum() > 2 && i > 2 : <- i
            i++
        }
        <- 0
    }
    susp_noop()
    return res
}
fn main() {
    let _ = find_in_vscope(10)
}
EOF
if ! out=$("$VALK" build "$vscope_src" --release --ir --no-warn -o "$vscope_ir" 2>&1); then
    echo "# Failed to emit IR for vscope region exit fixture"
    echo "$out"
    exit 1
fi
vscope_body=$(sed -n '/^define .*__find_in_vscope__/,/^}/p' "$vscope_ir")
init_count=$(grep -c '__region_init__' <<< "$vscope_body" || true)
exit_count=$(grep -c '__region_exit__' <<< "$vscope_body" || true)
if [ "$init_count" -lt 1 ] || [ "$exit_count" -lt 2 ]; then
    echo "# Expected region_exit on both normal loop exit and value-scope early return (inits=$init_count, exits=$exit_count)"
    echo "$vscope_body"
    exit 1
fi

echo "> Emit explicit LLVM align N for \$align(N) structs and globals"
align_src="$workdir/explicit-align.valk"
align_ir="$workdir/explicit-align.ll"
cat > "$align_src" << 'EOF'
struct CacheLine $align(64) {
    counter: uint (0)
}
shared g_aligned: uint (0) $align(64)
fn use_aligned() uint {
    let local_line = CacheLine { counter: 5 }
    return local_line.counter + g_aligned
}
fn main() {
    let _ = use_aligned()
}
EOF
if ! out=$("$VALK" build "$align_src" --release --ir --no-warn -o "$align_ir" 2>&1); then
    echo "# Failed to emit IR for explicit align fixture"
    echo "$out"
    exit 1
fi
if ! grep -Eq 'g_aligned.*global i64 zeroinitializer, align 64' "$align_ir"; then
    echo "# Expected align 64 on g_aligned global"
    grep 'g_aligned' "$align_ir" || true
    exit 1
fi
if ! grep -Eq 'alloca \[8 x i64\], align 64' "$align_ir"; then
    echo "# Expected align 64 on CacheLine stack alloca"
    sed -n '/^define .*__use_aligned__/,/^}/p' "$align_ir" || true
    exit 1
fi

echo "> Eliminate compile-time false branches in const generic specializations"
cg_src="$workdir/const-generic-branch.valk"
cg_ir="$workdir/const-generic-branch.ll"
cat > "$cg_src" << 'EOF'
fn pretty_helper(x: int) int $noinline {
    return x * 100
}
fn compact_helper(x: int) int $noinline {
    return x + 1
}
fn emit_mode[const PRETTY: bool](x: int) int $noinline {
    #if PRETTY
    return pretty_helper(x)
    #else
    return compact_helper(x)
    #end
}
fn main() {
    let a = emit_mode[false](5)
    let b = emit_mode[true](5)
    let _ = a + b
}
EOF
if ! out=$("$VALK" build "$cg_src" --release --ir --no-warn -o "$cg_ir" 2>&1); then
    echo "# Failed to emit IR for const generic fixture"
    echo "$out"
    exit 1
fi
compact_fn=$(grep -E '^define .*emit_mode__' "$cg_ir" | while read -r line; do
    sym=$(echo "$line" | sed -E 's/.*@"([^"]+)".*/\1/')
    body=$(sed -n "/^define .*@\"$sym\"/,/^}/p" "$cg_ir")
    if echo "$body" | grep -q 'compact_helper' && ! echo "$body" | grep -q 'pretty_helper'; then
        echo "$sym"
    fi
done)
pretty_fn=$(grep -E '^define .*emit_mode__' "$cg_ir" | while read -r line; do
    sym=$(echo "$line" | sed -E 's/.*@"([^"]+)".*/\1/')
    body=$(sed -n "/^define .*@\"$sym\"/,/^}/p" "$cg_ir")
    if echo "$body" | grep -q 'pretty_helper' && ! echo "$body" | grep -q 'compact_helper'; then
        echo "$sym"
    fi
done)
if [ -z "$compact_fn" ] || [ -z "$pretty_fn" ]; then
    echo "# Expected distinct const-generic specializations with dead branches eliminated"
    grep -n 'emit_mode__\|pretty_helper\|compact_helper' "$cg_ir" || true
    exit 1
fi

echo "> Borrow elements in each loops without copying large structs"
eb_src="$workdir/each-borrow.valk"
eb_ir="$workdir/each-borrow.ll"
cat > "$eb_src" << 'EOF'
struct BigItem {
    a: int (0)
    pad: [u64 x 16]
}
fn sum_array_borrow(arr: Array[BigItem]) int $noinline {
    let total = 0
    each arr as &item {
        total += item.a
    }
    return total
}
fn sum_slice_borrow(items: local &[BigItem]) int $noinline {
    let total = 0
    each items as &item {
        total += item.a
    }
    return total
}
fn main() {
    let arr = Array[BigItem]{ BigItem { a: 1 }, BigItem { a: 2 } }
    let _ = sum_array_borrow(arr) + sum_slice_borrow(arr)
}
EOF
if ! out=$("$VALK" build "$eb_src" --release --ir --no-warn -o "$eb_ir" 2>&1); then
    echo "# Failed to emit IR for each-borrow fixture"
    echo "$out"
    exit 1
fi
for fn_name in sum_array_borrow sum_slice_borrow; do
    body=$(sed -n "/^define .*__${fn_name}__/,/^}/p" "$eb_ir")
    if [ -z "$body" ]; then
        echo "# Missing $fn_name in IR"
        exit 1
    fi
    if echo "$body" | grep -Eq 'alloca \[17 x i64\]|llvm\.memcpy'; then
        echo "# Expected zero-copy element borrow in $fn_name, found struct copy"
        echo "$body"
        exit 1
    fi
done

echo "> Emit constant fixed-array initializers as private constant globals + memcpy"
ca_src="$workdir/const-array-init.valk"
ca_ir="$workdir/const-array-init.ll"
cat > "$ca_src" << 'EOF'
global LUT: [u8 x 16] (.{ 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15 })
fn read_lut(i: uint) u8 {
    return LUT[i & 15]
}
fn main() {
    let _ = read_lut(3)
}
EOF
if ! out=$("$VALK" build "$ca_src" --release --ir --no-warn -o "$ca_ir" 2>&1); then
    echo "# Failed to emit IR for constant array init fixture"
    echo "$out"
    exit 1
fi
if ! grep -Eq '@"valk\.const\.[0-9]+" = private unnamed_addr constant \[16 x i8\]' "$ca_ir" \
    || ! grep -Eq 'llvm\.memcpy\.p0\.p0\.i64\(ptr .*, ptr @"valk\.const\.[0-9]+", i64 16, i1 false\)' "$ca_ir"; then
    echo "# Constant fixed-array did not lower to a private constant global + memcpy"
    grep -E 'valk\.const|memcpy|__init_LUT' "$ca_ir" || true
    exit 1
fi

echo "> Emit LLVM param/return attrs, class-field TBAA, throw branch weights, release OOB helper, and fastcc"
opt6_src="$workdir/llvm-opt-hints.valk"
opt6_ir="$workdir/llvm-opt-hints.ll"
opt6_bin="$workdir/llvm-opt-hints"
cat > "$opt6_src" << 'EOF'
union OptErr { bad }

interface Getter {
    fn get_val() int;
}

class OptBox is Getter {
    v: int (0)
    f: f64 (1.5)
    p: ?ptr (null)

    fn get_val() int $noinline {
        return this.v
    }
}

fn opt_work(box: OptBox, buf: local &[u8], i: uint) int !OptErr $noinline {
    if i >= buf.length : throw .bad
    box.v = buf[i].to(int)
    box.f = 2.5
    box.p = null
    return box.v
}

fn opt_plain(x: int) int $noinline {
    return x + 1
}

fn main(args: Array[String]) {
    let b = OptBox { v: 7 }
    let data: [u8 x 2] = .{ 10, 20 }
    if args.length > 1 && args[1] == "oob" {
        let idx: uint = 5
        println(data[idx])
        return
    }
    let r = opt_work(b, &data, 1) ! 0
    let g: Getter = b
    let fp: fnptr(int)(int) = opt_plain
    let cl: fn(int)(int) = opt_plain
    let bm: fn()(int) = b.get_val
    if r != 20 || g.get_val() != 20 || fp(4) != 5 || cl(6) != 7 || bm() != 20 {
        panic("unexpected result")
    }
}
EOF
if ! "$VALK" build "$opt6_src" --release --ir --no-warn -o "$opt6_ir" >/dev/null 2>&1; then
    echo "# Failed to emit IR for llvm-opt-hints fixture"
    "$VALK" build "$opt6_src" --release --ir --no-warn -o "$opt6_ir" || true
    exit 1
fi
opt6_work=$(sed -n '/^define .*__opt_work__/,/^}/p' "$opt6_ir")
if ! grep -q 'fastcc ' <<< "$opt6_work"; then
    echo "# Expected fastcc on internal function opt_work"
    echo "$opt6_work"
    exit 1
fi
if ! grep -q 'noundef nonnull align 8 dereferenceable(' <<< "$opt6_work"; then
    echo "# Expected noundef nonnull align 8 dereferenceable(N) on class parameter"
    echo "$opt6_work"
    exit 1
fi
if ! grep -q '!tbaa !11' <<< "$opt6_work" || ! grep -q '!tbaa !12' <<< "$opt6_work" || ! grep -q '!tbaa !13' <<< "$opt6_work"; then
    echo "# Expected class-field TBAA tags !11, !12, !13 in opt_work"
    echo "$opt6_work"
    exit 1
fi
if ! grep -q '!prof !14' <<< "$opt6_work"; then
    echo "# Expected unlikely branch weight !prof !14 on throw branch in opt_work"
    echo "$opt6_work"
    exit 1
fi
if ! grep -q 'call fastcc void @.*__panic_index_oob__' <<< "$opt6_work"; then
    echo "# Expected 0-arg panic_index_oob helper in release IR"
    echo "$opt6_work"
    exit 1
fi
if ! grep -q '^define .*noalias noundef nonnull align 8 ptr @.*__alloc_typed' "$opt6_ir" \
    && ! grep -q '^define .*noalias ' "$opt6_ir"; then
    echo "# Expected noalias return attribute on allocator"
    exit 1
fi
if ! out=$("$VALK" build "$opt6_src" --release --no-warn -o "$opt6_bin" 2>&1); then
    echo "# Failed to compile llvm-opt-hints release binary"
    echo "$out"
    exit 1
fi
if ! "$opt6_bin"; then
    echo "# llvm-opt-hints release binary failed normal run"
    exit 1
fi
if out=$("$opt6_bin" oob 2>&1); then
    echo "# llvm-opt-hints release binary did not panic on OOB"
    exit 1
fi
if [[ "$out" != *'Index out of bounds'* ]]; then
    echo "# Unexpected OOB panic output in release binary: $out"
    exit 1
fi

echo "> Emit cold attribute and llvm.expect.i1 for \$cold, \$likely, and \$unlikely"
hint_src="$workdir/branch-hints.valk"
hint_ir="$workdir/branch-hints.ll"
cat > "$hint_src" <<'EOF'
fn slow_add(x: int) int $noinline $cold {
    return x + 1
}

fn check_hints(x: int) int $noinline {
    if $unlikely(x < 0) : return slow_add(x)
    if $likely(x > 0) : return x * 2
    return 0
}

fn main() {
    let a = check_hints(-2)
    let b = check_hints(3)
    if a + b != 5 : panic("bad")
}
EOF
if ! out=$("$VALK" build "$hint_src" --ir --no-warn -o "$hint_ir" 2>&1); then
    echo "# Failed to emit branch-hints IR"
    echo "$out"
    exit 1
fi
if ! grep -q '^define .*@.*__slow_add__.*) nounwind cold noinline' "$hint_ir"; then
    echo "# Expected cold noinline attributes on slow_add"
    grep 'slow_add' "$hint_ir" || true
    exit 1
fi
if ! grep -q 'call i1 @llvm.expect.i1(i1 .*, i1 false)' "$hint_ir"; then
    echo "# Expected @llvm.expect.i1(..., false) for \$unlikely"
    exit 1
fi
if ! grep -q 'call i1 @llvm.expect.i1(i1 .*, i1 true)' "$hint_ir"; then
    echo "# Expected @llvm.expect.i1(..., true) for \$likely"
    exit 1
fi

echo "> Stack-allocate local fn closure env without GC allocation"
lfn_src="$workdir/local-fn.valk"
lfn_ir="$workdir/local-fn.ll"
cat > "$lfn_src" <<'EOF'
fn run_local(x: int, cb: local fn(int)(int)) int $noinline {
    return cb(x)
}

fn call_local(a: int, b: int) int $noinline {
    return run_local(a, fn(v) => v + b)
}

fn main() {
    if call_local(10, 5) != 15 : panic("bad")
}
EOF
if ! out=$("$VALK" build "$lfn_src" --ir --no-warn -o "$lfn_ir" 2>&1); then
    echo "# Failed to emit local-fn IR"
    echo "$out"
    exit 1
fi
lfn_body=$(awk '/^define .*@.*__call_local__/,/^}/' "$lfn_ir")
if ! grep -q 'alloca \[[0-9]* x i8\]' <<< "$lfn_body"; then
    echo "# Expected stack alloca for local fn capture env in call_local"
    echo "$lfn_body"
    exit 1
fi
if grep -q 'alloc_typed\|gc_alloc\|__alloc' <<< "$lfn_body"; then
    echo "# Unexpected GC allocation for local fn capture env in call_local"
    echo "$lfn_body"
    exit 1
fi

echo "> Prefer _each_value over _each_next for single-variable each"
nv_src="$workdir/each-next-value.valk"
nv_ir="$workdir/each-next-value.ll"
cat > "$nv_src" <<'EOF'
class Seq {
    len: uint

    fn _each_next(i: uint) (uint, String) !IterError $noinline {
        if i >= this.len : throw .end
        return (i, "k")
    }

    fn _each_value(i: uint) uint !IterError $noinline {
        if i >= this.len : throw .end
        return i
    }
}

fn sum_values(s: Seq) uint $noinline {
    let total: uint = 0
    each s as v : total += v
    return total
}

fn main() {
    if sum_values(Seq { len: 4 }) != 6 : panic("bad")
}
EOF
if ! out=$("$VALK" build "$nv_src" --ir --no-warn -o "$nv_ir" 2>&1); then
    echo "# Failed to emit each-next-value IR"
    echo "$out"
    exit 1
fi
nv_body=$(awk '/^define .*@.*__sum_values__/,/^}/' "$nv_ir")
if ! grep -q '_each_value__' <<< "$nv_body"; then
    echo "# Expected sum_values to call _each_value"
    echo "$nv_body"
    exit 1
fi
if grep -q '_each_next__' <<< "$nv_body"; then
    echo "# Expected sum_values not to call _each_next"
    echo "$nv_body"
    exit 1
fi

echo "> Byte slice integer readers do not assume integer alignment"
slice_read_src="$workdir/slice-read-align.valk"
slice_read_ir="$workdir/slice-read-align.ll"
cat > "$slice_read_src" << 'EOF'
fn read_all(data: local &[u8], off: uint) u64 $noinline {
    return data.read_u16_le(off).to(u64) + data.read_u32_le(off).to(u64) + data.read_u64_le(off)
}
fn main() {
    let s: local &[u8] = "0123456789abcdef"
    println(read_all(s, 1))
}
EOF
if ! out=$("$VALK" build "$slice_read_src" --opt --ir --no-warn -o "$slice_read_ir" 2>&1); then
    echo "# Failed to emit IR for byte slice integer readers"
    echo "$out"
    exit 1
fi
for fn_name in read_u16_le read_u32_le read_u64_le; do
    fn_body=$(sed -n "/^define .*__${fn_name}__/,/^}/p" "$slice_read_ir")
    if [[ -z "$fn_body" ]] || ! grep -q "load_unaligned" <<< "$fn_body" || grep -q "getelementptr i\(16\|32\|64\)" <<< "$fn_body"; then
        echo "# $fn_name did not use an unaligned copy in IR"
        echo "$fn_body"
        exit 1
    fi
done
unaligned_bodies=$(sed -n '/^define .*__load_unaligned__/,/^}/p' "$slice_read_ir")
if [[ -z "$unaligned_bodies" ]] || ! grep -q "@llvm.memcpy" <<< "$unaligned_bodies"; then
    echo "# load_unaligned did not emit @llvm.memcpy in IR"
    echo "$unaligned_bodies"
    exit 1
fi

echo "# All generated-code optimization tests passed"
echo "# Test count: 65"
echo ""
