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

if ! command -v wasm-opt >/dev/null 2>&1; then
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

echo "> Building and running wasm suite (--release)"
if "$VALK" build "$DIR/suite.valk" --target wasm-wasm64 --release --no-warn -o "$workdir/suite-release.wasm" > "$workdir/release.log" 2>&1; then
    run_wasm "suite (--release)" "$workdir/suite-release.wasm" "WASM_SUITE_OK"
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
