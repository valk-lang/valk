#!/bin/bash

set -u

VALK="${VALK:-./valk}"
DIR="$(cd "$(dirname "$0")" && pwd)"
case "$(uname -s)" in
    MINGW*|MSYS*) DIR="$(cd "$(dirname "$0")" && pwd -W)" ;;
esac

archive_ext=".a"
shared_ext=".so"
exe_ext=""
case "$(uname -s)" in
    Darwin*) shared_ext=".dylib" ;;
    MINGW*|MSYS*) archive_ext=".lib"; shared_ext=".dll"; exe_ext=".exe" ;;
esac

if [ ! -x "$VALK" ] && [ ! -f "$VALK" ]; then
    echo "Error: compiler not found: $VALK"
    exit 1
fi

workdir=$(mktemp -d)
case "$(uname -s)" in
    MINGW*|MSYS*) workdir=$(cygpath -m "$workdir") ;;
esac
trap 'rm -rf "$workdir"' EXIT

cc="${CC:-cc}"
shared="$workdir/libanswer$shared_ext"
static_shared="$workdir/libanswer-static$shared_ext"
archive="$workdir/libanswer-static$archive_ext"
static_archive="$workdir/libanswer-static-deps$archive_ext"
plain_archive="$workdir/libplain$archive_ext"

check_build() {
    local out="$1"
    local label="$2"
    if [ "$status" -ne 0 ]; then
        echo "# Failed to build $label"
        echo "$out"
        exit 1
    fi
}

check_no_effect_artifact() {
    if [ -e "$1.effects" ]; then
        echo "# Library build unexpectedly created effect metadata: $1.effects"
        exit 1
    fi
}

run_dynamic() {
    case "$(uname -s)" in
        Darwin*) DYLD_LIBRARY_PATH="$workdir${DYLD_LIBRARY_PATH:+:$DYLD_LIBRARY_PATH}" "$1" ;;
        *) LD_LIBRARY_PATH="$workdir${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}" "$1" ;;
    esac
}

echo ""
echo "# Test library output modes"

echo "> Reject removed --full-static"
out=$("$VALK" build "$DIR/library.valk" --lib --full-static --no-warn -o "$workdir/invalid" 2>&1)
status=$?
if [ "$status" -eq 0 ] || [[ "$out" != *"Unknown build argument: --full-static"* ]]; then
    echo "# Expected --full-static to be rejected"
    echo "$out"
    exit 1
fi

echo "> Reject static archive output without a library"
out=$("$VALK" build "$DIR/library.valk" --static-lib --no-warn -o "$workdir/invalid" 2>&1)
status=$?
if [ "$status" -eq 0 ] || [[ "$out" != *"'--static-lib' requires '--lib'"* ]]; then
    echo "# Expected --static-lib validation error"
    echo "$out"
    exit 1
fi

if [[ "$(uname -s)" == MINGW* || "$(uname -s)" == MSYS* ]]; then
    echo "> Build dynamic library without main"
    out=$("$VALK" build "$DIR/library.valk" --lib --no-warn -o "$shared" 2>&1)
    status=$?
    check_build "$out" "dynamic library"
    if [ ! -f "$shared" ]; then
        echo "# Dynamic library was not created: $shared"
        exit 1
    fi
    check_no_effect_artifact "$shared"

    echo "> Build dynamic library with static dependencies"
    out=$("$VALK" build "$DIR/library.valk" --lib --static --no-warn -o "$static_shared" 2>&1)
    status=$?
    check_build "$out" "dynamic library with static dependencies"
    [ -f "$static_shared" ] || exit 1

    echo "> Build static library without main"
    out=$("$VALK" build "$DIR/library.valk" --lib --static-lib --no-warn -o "$archive" 2>&1)
    status=$?
    check_build "$out" "static library"
    "$cc" "$DIR/consumer.c" "$archive" -o "$workdir/consumer-static$exe_ext" || exit $?
    "$workdir/consumer-static$exe_ext" || exit $?

    echo "> Build static library with static dependencies"
    out=$("$VALK" build "$DIR/library.valk" --lib --static-lib --static --no-warn -o "$static_archive" 2>&1)
    status=$?
    check_build "$out" "static library with static dependencies"
    "$cc" "$DIR/consumer.c" "$static_archive" -o "$workdir/consumer-static-deps$exe_ext" || exit $?
    "$workdir/consumer-static-deps$exe_ext" || exit $?

    echo "> Build static library without an FFI export"
    out=$("$VALK" build "$DIR/no-export.valk" --lib --static-lib --no-warn -o "$plain_archive" 2>&1)
    status=$?
    check_build "$out" "ordinary static library"
    [ -f "$plain_archive" ] || exit 1

    echo "# Library tests passed"
    echo "# Test count: 7"
    exit 0
fi

dependency_object="$workdir/answerdep.o"
dependency_static="$workdir/libanswerdep.a"
dependency_shared="$workdir/libanswerdep$shared_ext"
"$cc" -fPIC -c "$DIR/dependency.c" -o "$dependency_object" || exit $?
ar rcs "$dependency_static" "$dependency_object" || exit $?
if [[ "$(uname -s)" == Darwin* ]]; then
    "$cc" -dynamiclib "$dependency_object" -o "$dependency_shared" || exit $?
else
    "$cc" -shared "$dependency_object" -o "$dependency_shared" || exit $?
fi

echo "> Build dynamic library with dynamic dependencies"
out=$("$VALK" build "$DIR/dependency.valk" --lib --no-warn -L "$workdir" -o "$shared" 2>&1)
status=$?
check_build "$out" "dynamic library"
[ -f "$shared" ] || exit 1
check_no_effect_artifact "$shared"
"$cc" "$DIR/consumer.c" "$shared" -L "$workdir" -lanswerdep -Wl,-rpath,"$workdir" -o "$workdir/consumer-dynamic" || exit $?
run_dynamic "$workdir/consumer-dynamic" || exit $?

echo "> Build dynamic library with static dependencies"
out=$("$VALK" build "$DIR/dependency.valk" --lib --static --no-warn -L "$workdir" -o "$static_shared" 2>&1)
status=$?
check_build "$out" "dynamic library with static dependencies"
[ -f "$static_shared" ] || exit 1
mv "$dependency_shared" "$dependency_shared.hidden" || exit $?
"$cc" "$DIR/consumer.c" "$static_shared" -o "$workdir/consumer-dynamic-static" || exit $?
run_dynamic "$workdir/consumer-dynamic-static" || exit $?
mv "$dependency_shared.hidden" "$dependency_shared" || exit $?

echo "> Build static library with dynamic dependencies"
out=$("$VALK" build "$DIR/dependency.valk" --lib --static-lib --no-warn -L "$workdir" -o "$archive" 2>&1)
status=$?
check_build "$out" "static library"
[ -f "$archive" ] || exit 1
"$cc" "$DIR/consumer.c" "$archive" -L "$workdir" -lanswerdep -Wl,-rpath,"$workdir" -o "$workdir/consumer-static" || exit $?
run_dynamic "$workdir/consumer-static" || exit $?

echo "> Build static library with static dependencies"
out=$("$VALK" build "$DIR/dependency.valk" --lib --static-lib --static --no-warn -L "$workdir" -o "$static_archive" 2>&1)
status=$?
check_build "$out" "static library with static dependencies"
[ -f "$static_archive" ] || exit 1
"$cc" "$DIR/consumer.c" "$static_archive" -o "$workdir/consumer-static-deps" || exit $?
"$workdir/consumer-static-deps" || exit $?

echo "> Build static library without an FFI export"
out=$("$VALK" build "$DIR/no-export.valk" --lib --static-lib --no-warn -o "$plain_archive" 2>&1)
status=$?
check_build "$out" "ordinary static library"
if [ ! -f "$plain_archive" ]; then
    echo "# Static library was not created: $plain_archive"
    exit 1
fi
if [ "$archive_ext" = ".a" ] && [ -z "$(ar t "$plain_archive")" ]; then
    echo "# Ordinary static library has no object files"
    exit 1
fi

echo "> Pass structs by value to and from C"
"$cc" -c "$DIR/c-abi.c" -o "$workdir/cabi.o" || exit $?
ar rcs "$workdir/libcabi.a" "$workdir/cabi.o" || exit $?
out=$("$VALK" build "$DIR/c-abi.valk" --no-warn -L "$workdir" -o "$workdir/c-abi" 2>&1)
status=$?
check_build "$out" "C ABI test"
"$workdir/c-abi" || exit $?

echo "> Load dynamic library with TLS via dlopen"
cat << 'EOF' > "$workdir/tls_lib.valk"
global tls_counter: int (10)
export fn tls_bump(delta: int) int {
    tls_counter += delta
    return tls_counter
}
EOF
tls_shared="$workdir/libtls$shared_ext"
out=$("$VALK" build "$workdir/tls_lib.valk" --lib --no-warn -o "$tls_shared" 2>&1)
status=$?
check_build "$out" "TLS dynamic library"
cat << 'EOF' > "$workdir/dlopen_tls.c"
#include <dlfcn.h>
#include <stdint.h>
#include <stdio.h>
int main(int argc, char **argv) {
    void *h = dlopen(argv[1], RTLD_NOW);
    if (!h) { fprintf(stderr, "dlopen failed: %s\n", dlerror()); return 1; }
    int64_t (*bump)(int64_t) = (int64_t(*)(int64_t))dlsym(h, "tls_bump");
    if (!bump) { fprintf(stderr, "dlsym failed: %s\n", dlerror()); return 2; }
    int64_t a = bump(5);
    int64_t b = bump(7);
    dlclose(h);
    return (a == 5 && b == 12) ? 0 : 3;
}
EOF
dl_flags=""
if [[ "$(uname -s)" != Darwin* ]]; then dl_flags="-ldl"; fi
"$cc" "$workdir/dlopen_tls.c" $dl_flags -o "$workdir/dlopen_tls" || exit $?
"$workdir/dlopen_tls" "$tls_shared" || exit $?

echo "> Deduplicate identical extern shared globals across namespaces"
mkdir -p "$workdir/dup_ext/src" "$workdir/dup_ext/other"
cat << 'EOF' > "$workdir/dup_ext/valk.json"
{ "name": "dupext", "namespaces": { "main": "src", "other": "other" } }
EOF
cat << 'EOF' > "$workdir/dup_ext/dup.c"
int dup_ext_val = 42;
EOF
"$cc" -c "$workdir/dup_ext/dup.c" -o "$workdir/dup.o" || exit $?
ar rcs "$workdir/libdupext.a" "$workdir/dup.o" || exit $?
cat << 'EOF' > "$workdir/dup_ext/other/other.valk"
link "dupext"
extern shared dup_ext_val: i32
+ fn read_other() i32 { return dup_ext_val }
EOF
cat << 'EOF' > "$workdir/dup_ext/src/main.valk"
use other
link "dupext"
extern shared dup_ext_val: i32
fn main() i32 {
    return (dup_ext_val == 42 && other.read_other() == 42) ? 0 : 1
}
EOF
out=$("$VALK" build "$workdir/dup_ext" --no-warn -L "$workdir" -o "$workdir/dup_ext_bin" 2>&1)
status=$?
check_build "$out" "duplicate extern shared global"
"$workdir/dup_ext_bin" || exit $?

echo "> Keep leaf function frame on shift panic under --stack-traces"
cat << 'EOF' > "$workdir/leaf_shift.valk"
fn leaf_shift_boom(n: int) int $noinline {
    return 1 << n
}
fn main() {
    println(leaf_shift_boom(70))
}
EOF
out=$("$VALK" build "$workdir/leaf_shift.valk" --no-warn --stack-traces -o "$workdir/leaf_shift" 2>&1)
status=$?
check_build "$out" "leaf shift stack trace"
trace_out=$("$workdir/leaf_shift" 2>&1)
trace_status=$?
if [ "$trace_status" -eq 0 ] || [[ "$trace_out" != *"leaf_shift_boom"* ]]; then
    echo "# Expected --stack-traces output to include leaf_shift_boom (exit $trace_status)"
    echo "$trace_out"
    exit 1
fi

echo "> Build static archive and executable into path with spaces and shell chars"
space_dir="$workdir/dir with spaces \$HOME"
mkdir -p "$space_dir"
space_archive="$space_dir/libanswer$archive_ext"
out=$("$VALK" build "$DIR/library.valk" --lib --static-lib --no-warn -o "$space_archive" 2>&1)
status=$?
check_build "$out" "static library in path with spaces"
if [ ! -f "$space_archive" ]; then
    echo "# Static library was not created in path with spaces: $space_archive"
    exit 1
fi
if command -v clang >/dev/null 2>&1; then
    cat << 'EOF' > "$space_dir/hello.valk"
fn main() i32 {
    return 0
}
EOF
    space_bin="$space_dir/clang_app"
    out=$("$VALK" build "$space_dir/hello.valk" --clang --no-warn -o "$space_bin" 2>&1)
    status=$?
    check_build "$out" "clang build in path with spaces"
    "$space_bin" || exit $?
fi

echo "# Library tests passed"
echo "# Test count: 12"
