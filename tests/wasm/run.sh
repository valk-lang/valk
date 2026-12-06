#!/bin/bash

set -u

VALK="${VALK:-./valk}"
DIR="$(cd "$(dirname "$0")" && pwd)"

echo ""
echo "# Test wasm-wasm64 target (shadow stack + asyncify)"

if [ ! -x "$VALK" ] && [ ! -f "$VALK" ]; then
    echo "Error: compiler not found: $VALK"
    exit 1
fi

workdir=$(mktemp -d)
trap 'rm -rf "$workdir"' EXIT

failed=0

# 1. Non-wasm IR must NOT contain shadow stack or wasm asyncify instrumentation
echo "> Checking IR isolation (linux-x64 vs wasm-wasm64)"
if ! "$VALK" build "$DIR/suite.valk" --target linux-x64 --ir --no-warn -o "$workdir/native.ll" > "$workdir/native-ir.log" 2>&1; then
    echo "FAIL: linux-x64 IR build failed"
    cat "$workdir/native-ir.log"
    failed=1
elif grep -qE "shadow_stack_top|valk_wasm_asyncify|valk_wasm_get_sp" "$workdir/native.ll"; then
    echo "FAIL: linux-x64 IR unexpectedly contains wasm shadow stack or asyncify symbols"
    failed=1
fi

if ! "$VALK" build "$DIR/suite.valk" --target wasm-wasm64 --ir --no-warn -o "$workdir/wasm.ll" > "$workdir/wasm-ir.log" 2>&1; then
    echo "FAIL: wasm-wasm64 IR build failed"
    cat "$workdir/wasm-ir.log"
    failed=1
elif ! grep -q "shadow_stack_top" "$workdir/wasm.ll" || ! grep -q "valk_wasm_asyncify_start_unwind" "$workdir/wasm.ll"; then
    echo "FAIL: wasm-wasm64 IR missing shadow_stack_top or asyncify intrinsics"
    failed=1
fi

echo "> Checking unsupported-target errors on wasm-wasm64"
check_wasm_err() {
    local name="$1"
    local code="$2"
    local expect="$3"
    printf '%s\n' "$code" > "$workdir/err-$name.valk"
    if "$VALK" build "$workdir/err-$name.valk" --target wasm-wasm64 --ir --no-warn -o "$workdir/err-$name.ll" > "$workdir/err-$name.log" 2>&1; then
        echo "FAIL: $name unexpectedly succeeded on wasm-wasm64"
        failed=1
    elif ! grep -qF "$expect" "$workdir/err-$name.log"; then
        echo "FAIL: $name gave wrong error (expected '$expect')"
        cat "$workdir/err-$name.log"
        failed=1
    else
        echo "  OK: unsupported error ($name)"
    fi
}

check_wasm_err fs 'use valk.fs
fn main() {}' 'valk.fs is not supported on wasm'
check_wasm_err net 'use valk.net
fn main() {}' 'valk.net is not supported on wasm'
check_wasm_err http 'use valk.http
fn main() {}' 'valk.http is not supported on wasm'
check_wasm_err signal 'use valk.signal
fn main() {}' 'valk.signal is not supported on wasm'
check_wasm_err thread 'use valk.thread
fn main() {}' 'valk.thread is not supported on wasm'
check_wasm_err log-file 'use valk.log
fn main() { log.to_file("a.log") ! return }' 'log.to_file is not supported on wasm'
check_wasm_err crypto-enc 'use valk.crypto
fn main() { let _ = crypto.encrypt("hi", crypto.Cipher.aes_256_gcm, "k".repeat(32), "n".repeat(12)) ! return }' 'not supported on wasm'
check_wasm_err core-exec 'use valk.core
fn main() { let _, _ = core.exec("echo hi") }' 'core.exec is not supported on wasm'

echo "> Checking missing wasm-opt produces a clear error"
mkdir -p "$workdir/empty-home"
printf 'fn main() { println("hi") }\n' > "$workdir/no-opt.valk"
if env PATH=/nonexistent VALK_WASM_OPT="" HOME="$workdir/empty-home" "$VALK" build "$workdir/no-opt.valk" --target wasm-wasm64 --no-warn -o "$workdir/no-opt.wasm" > "$workdir/no-opt.log" 2>&1; then
    echo "FAIL: build succeeded without wasm-opt"
    failed=1
elif ! grep -q "Could not find 'wasm-opt'" "$workdir/no-opt.log"; then
    echo "FAIL: missing wasm-opt gave wrong error"
    cat "$workdir/no-opt.log"
    failed=1
else
    echo "  OK: missing wasm-opt error"
fi

if ! command -v wasm-opt >/dev/null 2>&1 && [ ! -x "${VALK_WASM_OPT:-}" ]; then
    echo "SKIP: wasm-opt not found on PATH; skipping wasm link + runtime tests"
    exit "$failed"
fi

if ! command -v node >/dev/null 2>&1; then
    echo "SKIP: node not found on PATH; skipping wasm runtime tests"
    exit "$failed"
fi

run_wasm() {
    local label="$1"
    local wasm="$2"
    local expect="$3"
    local out
    out=$(node "$DIR/runner.mjs" "$wasm" 2>&1)
    local rc=$?
    if [ "$rc" -ne 0 ] || ! echo "$out" | grep -q "$expect"; then
        echo "FAIL: $label (exit=$rc)"
        echo "$out"
        failed=1
    else
        echo "  OK: $label"
    fi
}

echo "> Building and running wasm suite (GC_DEBUG=1 + GC_STRESS=1)"
if "$VALK" build "$DIR/suite.valk" --target wasm-wasm64 --def "GC_DEBUG=1" --def "GC_STRESS=1" --no-warn -o "$workdir/suite-debug.wasm" > "$workdir/debug.log" 2>&1; then
    run_wasm "suite (GC_DEBUG + GC_STRESS)" "$workdir/suite-debug.wasm" "WASM_SUITE_OK"
else
    echo "FAIL: wasm debug/stress build failed"
    cat "$workdir/debug.log"
    failed=1
fi

echo "> Checking --sandbox blocks #embed, #embed_dir, and link"
printf 'fn main() { let s = #embed("/etc/hostname"); println(s) }\n' > "$workdir/bad-embed.valk"
if "$VALK" build "$workdir/bad-embed.valk" --target wasm-wasm64 --sandbox --ir -o "$workdir/bad-embed.ll" > "$workdir/bad-embed.log" 2>&1; then
    echo "FAIL: --sandbox allowed #embed"
    failed=1
elif ! grep -q "#embed is disabled in --sandbox mode" "$workdir/bad-embed.log"; then
    echo "FAIL: --sandbox gave wrong error for #embed"
    cat "$workdir/bad-embed.log"
    failed=1
fi

printf 'fn main() { let m = #embed_dir("."); println(m.length) }\n' > "$workdir/bad-embed-dir.valk"
if "$VALK" build "$workdir/bad-embed-dir.valk" --target wasm-wasm64 --sandbox --ir -o "$workdir/bad-embed-dir.ll" > "$workdir/bad-embed-dir.log" 2>&1; then
    echo "FAIL: --sandbox allowed #embed_dir"
    failed=1
elif ! grep -q "#embed_dir is disabled in --sandbox mode" "$workdir/bad-embed-dir.log"; then
    echo "FAIL: --sandbox gave wrong error for #embed_dir"
    cat "$workdir/bad-embed-dir.log"
    failed=1
fi

printf 'link "c"\nfn main() {}\n' > "$workdir/bad-link.valk"
if "$VALK" build "$workdir/bad-link.valk" --target wasm-wasm64 --sandbox --ir -o "$workdir/bad-link.ll" > "$workdir/bad-link.log" 2>&1; then
    echo "FAIL: --sandbox allowed link"
    failed=1
elif ! grep -q "'link' is disabled in --sandbox mode" "$workdir/bad-link.log"; then
    echo "FAIL: --sandbox gave wrong error for link"
    cat "$workdir/bad-link.log"
    failed=1
fi

echo "> Building and running wasm suite (--release --sandbox)"
if "$VALK" build "$DIR/suite.valk" --target wasm-wasm64 --release --sandbox --no-warn -o "$workdir/suite-release.wasm" > "$workdir/release.log" 2>&1; then
    run_wasm "suite (--release --sandbox)" "$workdir/suite-release.wasm" "WASM_SUITE_OK"
else
    echo "FAIL: wasm release build failed"
    cat "$workdir/release.log"
    failed=1
fi

echo "> Building and running wasm --test mode"
if "$VALK" build "$DIR/unit-tests.valk" --test --target wasm-wasm64 --def "GC_DEBUG=1" --no-warn -o "$workdir/unit-tests.wasm" > "$workdir/test.log" 2>&1; then
    run_wasm "unit-tests (--test)" "$workdir/unit-tests.wasm" "Failed: 0"
else
    echo "FAIL: wasm --test build failed"
    cat "$workdir/test.log"
    failed=1
fi

exit "$failed"
