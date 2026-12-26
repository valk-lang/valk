#!/bin/bash

set -u

VALK="${VALK:-./valk}"
DIR="$(cd "$(dirname "$0")" && pwd)"
EXE_SUFFIX=""
case "$(uname -s)" in
    MINGW*|MSYS*) EXE_SUFFIX=".exe" ;;
esac

if command -v timeout >/dev/null 2>&1; then
    TIMEOUT="timeout 120"
elif command -v gtimeout >/dev/null 2>&1; then
    TIMEOUT="gtimeout 120"
else
    TIMEOUT=""
fi

workdir=$(mktemp -d)
case "$(uname -s)" in
    MINGW*|MSYS*) workdir=$(cygpath -m "$workdir") ;;
esac
trap 'rm -rf "$workdir"' EXIT

input="$DIR/../exit-code/void-main.valk"
output="$workdir/cli-test$EXE_SUFFIX"

cache_dir() {
    printf "%s\n" "$1" | sed -n 's/^.*Cache directory: //p' | tail -n 1
}

build() {
    "$VALK" build "$input" --no-warn -v -c -o "$output" "$@" 2>&1
}

check_stat() {
    local text="$1" label="$2" suffix="$3" line value
    local pattern="^[0-9]+\.[0-9]{2}${suffix}$"
    local found=0
    while IFS= read -r line; do
        if [[ "$line" != *"$label"* ]]; then continue; fi
        found=1
        value=${line#*"$label"}
        value=${value%$'\r'}
        if [[ ! "$value" =~ $pattern ]]; then
            echo "# Expected exactly two decimals: $line"
            exit 1
        fi
    done <<< "$text"
    if [ "$found" -eq 0 ]; then
        echo "# Missing statistic: $label"
        echo "$text"
        exit 1
    fi
}

check_stats() {
    local file_loc parse_loc
    file_loc=$(loc_value "$1" File)
    parse_loc=$(loc_value "$1" Parse)
    if [[ ! "$file_loc" =~ ^[0-9]+$ || ! "$parse_loc" =~ ^[0-9]+$ ]] \
        || [ "$file_loc" -eq 0 ] || [ "$parse_loc" -lt "$file_loc" ]; then
        echo "# Invalid File LOC / Parse LOC statistics"
        echo "$1"
        exit 1
    fi
    check_stat "$1" "Function AST + IR: " "s"
    check_stat "$1" "Object generation: " "s"
    check_stat "$1" "Linking: " "s"
    check_stat "$1" "Compiler memory usage: " " mb"
}

loc_value() {
    printf '%s\n' "$1" | sed -n "s/^.*$2 LOC: \([0-9][0-9]*\).*$/\1/p"
}

echo ""
echo "# Test build optimization flags"

default_out=$(build) || { echo "$default_out"; exit 1; }
opt_out=$(build --opt) || { echo "$opt_out"; exit 1; }
release_fast_out=$(build --release-fast) || { echo "$release_fast_out"; exit 1; }
release_out=$(build --release) || { echo "$release_out"; exit 1; }

for stats_out in "$default_out" "$opt_out" "$release_fast_out" "$release_out"; do
    check_stats "$stats_out"
    check_stat "$stats_out" "Compiled in " "s"
done

object_out=$("$VALK" build "$input" --no-warn -vvv --clean -o "$output" 2>&1) || {
    echo "$object_out"
    exit 1
}
check_stats "$object_out"
check_stat "$object_out" "Object task: " "ms: .+"
check_stat "$object_out" "Compiled in " "s"

default_cache=$(cache_dir "$default_out")
opt_cache=$(cache_dir "$opt_out")
release_fast_cache=$(cache_dir "$release_fast_out")
release_cache=$(cache_dir "$release_out")
if [ -z "$default_cache" ] || [ -z "$opt_cache" ] || [ -z "$release_fast_cache" ] || [ -z "$release_cache" ]; then
    echo "# Missing cache directory output"
    exit 1
fi
if [ "$default_cache" = "$opt_cache" ]; then
    echo "# Default builds unexpectedly enable optimization"
    exit 1
fi
if [ "$opt_cache" != "$release_fast_cache" ]; then
    echo "# --release-fast did not enable optimization"
    exit 1
fi
if [ "$release_cache" = "$default_cache" ] || [ "$release_cache" = "$opt_cache" ]; then
    echo "# --release should have its own LTO cache directory"
    exit 1
fi

echo "> A release build emitted in parts runs like a default build"
parts_input="$DIR/../regions/fixture.valk"
parts_out=$("$VALK" build "$parts_input" --no-warn -vvv -c --release -o "$output" 2>&1) || { echo "$parts_out"; exit 1; }
release_says=$($TIMEOUT "$output")
"$VALK" build "$parts_input" --no-warn -c -o "$output" >/dev/null 2>&1 || exit 1
default_says=$($TIMEOUT "$output")
if [ -z "$release_says" ] || [ "$release_says" != "$default_says" ]; then
    echo "# Release output '$release_says', default output '$default_says'"
    exit 1
fi
# One core emits the unit whole
if [ "$(getconf _NPROCESSORS_ONLN 2>/dev/null || echo 1)" -gt 1 ] && ! printf '%s\n' "$parts_out" | grep -Eq "emitted as [0-9]+ objects"; then
    echo "# The release build was not emitted in parts"
    exit 1
fi

echo "> An optimized build of several units emitted in parts links"
units="$workdir/units"
mkdir -p "$units"
for unit in one two; do
    for i in $(seq 1 80); do
        echo "fn ${unit}_$i(n: int) String { if n > $i : return \"$unit $i\" return \"$unit\" }"
    done > "$units/$unit.valk"
done
{
    echo "fn main() {"
    echo "    let total : uint = 0"
    for i in $(seq 1 80); do echo "    total += one_$i($i).bytes + two_$i(100).bytes"; done
    echo "    println(total)"
    echo "}"
} > "$units/main.valk"
units_out=$("$VALK" build "$units" --no-warn -c --opt -o "$output" 2>&1) || { echo "$units_out"; exit 1; }
units_says=$($TIMEOUT "$output")
if [ "$units_says" != "711" ]; then
    echo "# Optimized build of several units printed '$units_says'"
    exit 1
fi

if [ "$(uname -s)" = Linux ] && command -v readelf >/dev/null 2>&1; then
    echo "> Release builds leave out the symbol table and unused libraries"
    build --release >/dev/null || exit 1
    if readelf -S "$output" | grep -q '\.symtab'; then
        echo "# --release kept the symbol table"
        exit 1
    fi
    if readelf -d "$output" | grep -q 'libm\.so'; then
        echo "# A program without math still loads libm"
        exit 1
    fi
    build >/dev/null || exit 1
    if ! readelf -S "$output" | grep -q '\.symtab'; then
        echo "# A default build lost its symbol table"
        exit 1
    fi
fi

if "$VALK" build "$input" --no-warn -vv -o "$output" 2>&1 | grep -q "ld.lld (built in)"; then
    echo "> The built-in linker needs no linker on the PATH"
    VALK_BIN=$(cd "$(dirname "$VALK")" && pwd)/$(basename "$VALK")
    if ! env PATH=/nonexistent "$VALK_BIN" build "$input" --no-warn -c -o "$output" >/dev/null 2>&1 || ! "$output"; then
        echo "# Linking failed without a linker on the PATH"
        exit 1
    fi
    # Every target links in process, and lld-link also makes Windows archives.
    # The output may get an extension (.exe), so it is found by its prefix.
    cross_magic() {
        env PATH=/nonexistent "$VALK_BIN" build "$1" --no-warn --target "$2" ${4:-} -o "$workdir/cross" >/dev/null 2>&1 \
            && [[ "$(od -An -tx1 -N4 "$workdir"/cross* | tr -d ' \n')" == "$3"* ]] && rm -f "$workdir"/cross*
    }
    if ! cross_magic "$input" macos-x64 cffaedfe || ! cross_magic "$input" macos-arm64 cffaedfe \
        || ! cross_magic "$input" win-x64 4d5a \
        || ! cross_magic "$DIR/../library/library.valk" win-x64 213c6172 "--lib --static-lib"; then
        echo "# A macOS or Windows target did not link without a linker on the PATH"
        exit 1
    fi
fi

if [[ "$(uname -s)" == Darwin* ]] && "$VALK" build "$input" --no-warn -vv --target linux-x64 -o "$workdir/cross" 2>&1 | grep -q "(built in)"; then
    echo "> Native macOS builds keep Apple's linker"
    if "$VALK" build "$input" --no-warn -vv -o "$output" 2>&1 | grep -q "(built in)"; then
        echo "# A native macOS build used the built-in lld"
        exit 1
    fi
fi

echo "> Reopening the object-cache lock preserves its contents"
lock_file="$default_cache/cache.lock"
if [ ! -f "$lock_file" ]; then
    echo "# Build did not create its cache lock"
    exit 1
fi
printf '%s' 'preserve-cache-lock' > "$lock_file"
lock_out=$(build) || { echo "$lock_out"; exit 1; }
if [ "$(cat "$lock_file")" != 'preserve-cache-lock' ]; then
    echo "# Reopening the cache lock truncated its contents"
    exit 1
fi

echo "> The object cache keeps only the files of the units a build has"
printf 'x' > "$default_cache/removed_unit_abc.o"
printf 'x' > "$default_cache/removed_unit_abc.ir-prev"
prune_out=$(build) || { echo "$prune_out"; exit 1; }
if [ -e "$default_cache/removed_unit_abc.o" ] || [ -e "$default_cache/removed_unit_abc.ir-prev" ]; then
    echo "# Files of a unit the build no longer has were kept"
    exit 1
fi
if ls "$default_cache"/*.ir > /dev/null 2>&1; then
    echo "# The LLVM backend kept a copy of the IR next to its .ir-prev"
    exit 1
fi
if [ ! -f "$default_cache/last-used" ]; then
    echo "# The build did not stamp its cache directory"
    exit 1
fi

echo "> Cache directories no build used for days are removed"
cache_home="$workdir/cache-home"
cache_root="$cache_home/.valk/cache"
mkdir -p "$cache_root/old-dir/sub" "$cache_root/recent-dir" "$cache_root/stampless-dir" "$cache_root/locked-dir"
printf 'x' > "$cache_root/old-dir/unit.o"
printf 'x' > "$cache_root/old-dir/sub/unit.o"
for dir in old-dir recent-dir locked-dir; do printf 'x' > "$cache_root/$dir/last-used"; done
# The age is the stamp's modification time, or the directory's when there is no stamp
touch -t 200001010000 "$cache_root/old-dir/last-used" "$cache_root/stampless-dir" "$cache_root/locked-dir/last-used"
lock_pid=""
if command -v flock > /dev/null; then
    flock "$cache_root/locked-dir/cache.lock" sleep 30 &
    lock_pid=$!
    sleep 0.2
else
    rm -rf "$cache_root/locked-dir"
fi
trim_out=$(HOME="$cache_home" USERPROFILE="$cache_home" build) || { echo "$trim_out"; exit 1; }
if [ -e "$cache_root/old-dir" ] || [ -e "$cache_root/stampless-dir" ] || [ ! -d "$cache_root/recent-dir" ] || [ ! -f "$cache_root/last-trim" ]; then
    echo "# The cache trim removed the wrong directories"
    ls -la "$cache_root"
    exit 1
fi
if [ -n "$lock_pid" ]; then
    kill "$lock_pid" 2> /dev/null
    wait "$lock_pid" 2> /dev/null
    if [ ! -f "$cache_root/locked-dir/last-used" ]; then
        echo "# The cache trim removed a directory a build holds the lock of"
        exit 1
    fi
fi
mkdir -p "$cache_root/old-dir"
printf 'x' > "$cache_root/old-dir/last-used"
touch -t 200001010000 "$cache_root/old-dir/last-used"
trim_out=$(HOME="$cache_home" USERPROFILE="$cache_home" build) || { echo "$trim_out"; exit 1; }
if [ ! -d "$cache_root/old-dir" ]; then
    echo "# The cache was trimmed again within the hour"
    exit 1
fi

echo "> Shared object cache reuses objects across output paths and trims old entries"
shared_home="$workdir/shared-cache-home"
mkdir -p "$shared_home"
shared_root="$shared_home/.valk/cache"
shared_out_a="$workdir/shared-a"
shared_out_b="$workdir/shared-b"
shared_src="$workdir/shared-prog.valk"
cat > "$shared_src" << 'EOF'
class Box[T] {
    v: T
    fn get() T { return this.v }
}
fn main() {
    let a = Box[int]{ v: 1 }
    let b = Box[i32]{ v: 2 }
    let c = Box[i16]{ v: 3 }
    let d = Box[i8]{ v: 4 }
    let e = Box[u64]{ v: 5 }
    let f = Box[u32]{ v: 6 }
    let g = Box[u16]{ v: 7 }
    let h = Box[u8]{ v: 8 }
    let s = Box[String]{ v: "ok" }
    println(a.get() + b.get().to(int) + c.get().to(int) + d.get().to(int) + e.get().to(int) + f.get().to(int) + g.get().to(int) + h.get().to(int))
    println(s.get())
}
EOF
shared_first=$(HOME="$shared_home" USERPROFILE="$shared_home" "$VALK" build "$shared_src" --no-warn -vvv -o "$shared_out_a" 2>&1) || { echo "$shared_first"; exit 1; }
shared_cache_a=$(cache_dir "$shared_first")
if ! ls "$shared_root/objects"/*.o > /dev/null 2>&1; then
    echo "# First build did not populate the shared object cache"
    exit 1
fi
if ! ls "$shared_cache_a"/*_g[1-9]*.o > /dev/null 2>&1; then
    echo "# Generic instantiations were not sharded into separate units"
    ls -la "$shared_cache_a"
    exit 1
fi
shared_second=$(HOME="$shared_home" USERPROFILE="$shared_home" "$VALK" build "$shared_src" --no-warn -vvv -o "$shared_out_b" 2>&1) || { echo "$shared_second"; exit 1; }
if ! printf '%s\n' "$shared_second" | grep -q "Shared object cache hit:"; then
    echo "# Fresh build at a new output path did not reuse the shared object cache"
    echo "$shared_second"
    exit 1
fi
shared_clean=$(HOME="$shared_home" USERPROFILE="$shared_home" "$VALK" build "$shared_src" --no-warn -c -vvv -o "$shared_out_b" 2>&1) || { echo "$shared_clean"; exit 1; }
if printf '%s\n' "$shared_clean" | grep -q "Shared object cache hit:"; then
    echo "# Clean build reused the shared object cache"
    exit 1
fi
shared_runs=$("$shared_out_b")
if [ "$shared_runs" != "$(printf '36\nok')" ]; then
    echo "# Binary linked from shared object cache printed unexpected output: $shared_runs"
    exit 1
fi
printf 'x' > "$shared_root/objects/stale-test.o"
printf 'x' > "$shared_root/objects/fresh-test.o"
touch -t 200001010000 "$shared_root/objects/stale-test.o"
rm -f "$shared_root/last-trim"
shared_trim=$(HOME="$shared_home" USERPROFILE="$shared_home" "$VALK" build "$shared_src" --no-warn -o "$shared_out_b" 2>&1) || { echo "$shared_trim"; exit 1; }
if [ -e "$shared_root/objects/stale-test.o" ] || [ ! -f "$shared_root/objects/fresh-test.o" ] || [ ! -d "$shared_root/objects" ]; then
    echo "# Shared object cache trim removed the wrong files"
    ls -la "$shared_root/objects"
    exit 1
fi

no_opt_out=$(build --no-opt)
status=$?
if [ "$status" -eq 0 ] || [[ "$no_opt_out" != *"Unknown build argument: --no-opt"* ]]; then
    echo "# Expected --no-opt to be rejected"
    echo "$no_opt_out"
    exit 1
fi

debug_out=$(build --debug)
status=$?
if [ "$status" -ne 0 ]; then
    echo "# Expected --debug to build"
    echo "$debug_out"
    exit 1
fi

debug_short_out=$(build -d)
status=$?
if [ "$status" -ne 0 ]; then
    echo "# Expected -d to build"
    echo "$debug_short_out"
    exit 1
fi

backend_out=$(build --valkir)
status=$?
if [ "$status" -eq 0 ] || [[ "$backend_out" != *"Unknown build argument: --valkir"* ]]; then
    echo "# Expected the removed valkir backend to be rejected"
    echo "$backend_out"
    exit 1
fi

unsafe_input="$DIR/../compile-errors/ce-unsafe-void-pointer-call.valk"
unsafe_out=$("$VALK" build "$unsafe_input" --ignore-unsafe --no-warn -c -o "$output" 2>&1) || {
    echo "# --ignore-unsafe did not allow an unsafe source"
    echo "$unsafe_out"
    exit 1
}

help_out=$("$VALK" build --help 2>&1) || {
    echo "# Build help failed"
    echo "$help_out"
    exit 1
}
if [[ "$help_out" != *"--ignore-unsafe"* ]]; then
    echo "# Build help does not list --ignore-unsafe"
    echo "$help_out"
    exit 1
fi
if [[ "$help_out" != *"--lint"* ]]; then
    echo "# Build help does not list --lint"
    echo "$help_out"
    exit 1
fi

validate_out=$("$VALK" build "$input" --no-warn -v -c 2>&1) || {
    echo "$validate_out"
    exit 1
}
if [[ "$validate_out" == *"Cache directory:"* ]]; then
    echo "# A build without an output path generated an object or executable"
    echo "$validate_out"
    exit 1
fi

lint_input="$DIR/lint-no-main.valk"
lint_out=$("$VALK" build "$lint_input" --lint -v 2>&1) || {
    echo "# --lint did not accept a source without main"
    echo "$lint_out"
    exit 1
}
check_stats "$lint_out"
if [[ "$lint_out" != *"Object generation: 0.00s"* ]] || [[ "$lint_out" != *"Linking: 0.00s"* ]]; then
    echo "# Zero-duration statistics must retain two decimals"
    echo "$lint_out"
    exit 1
fi
if [[ "$lint_out" != *"Unnecessary '@unsafe'"* ]] || [[ "$lint_out" != *"Lint passed"* ]]; then
    echo "# --lint did not report lint warnings and success"
    echo "$lint_out"
    exit 1
fi
if [[ "$lint_out" == *"Cache directory:"* ]] || [[ "$lint_out" == *"Compiled in"* ]]; then
    echo "# --lint generated build output"
    echo "$lint_out"
    exit 1
fi

lint_package_out=$("$VALK" build "$DIR/lint-package" --lint 2>&1) || {
    echo "# --lint did not accept a package without main"
    echo "$lint_package_out"
    exit 1
}
if [[ "$lint_package_out" != *"lint-package"* ]] || [[ "$lint_package_out" != *"hidden"* ]] || [[ "$lint_package_out" != *"check.valk"* ]] || [[ "$lint_package_out" != *"Unnecessary '@unsafe'"* ]]; then
    echo "# --lint did not check every package namespace"
    echo "$lint_package_out"
    exit 1
fi

lint_vendor_out=$("$VALK" build "$DIR/lint-vendor" --lint 2>&1) || {
    echo "# --lint checked a package vendored inside the source directory"
    echo "$lint_vendor_out"
    exit 1
}
if [[ "$lint_vendor_out" != *"Lint passed"* ]]; then
    echo "# --lint did not pass for a package with a vendor directory in its source directory"
    echo "$lint_vendor_out"
    exit 1
fi

lint_output_out=$("$VALK" build "$lint_input" --lint -o "$output" 2>&1)
status=$?
if [ "$status" -eq 0 ] || [[ "$lint_output_out" != *"'--lint' cannot produce or run an output"* ]]; then
    echo "# --lint accepted an output path"
    echo "$lint_output_out"
    exit 1
fi

for target in linux-x64 linux-arm64 macos-x64 macos-arm64 win-x64; do
    lint_target_out=$("$VALK" build "$lint_input" --lint --target "$target" 2>&1) || {
        echo "# --lint failed for $target"
        echo "$lint_target_out"
        exit 1
    }
    if [[ "$lint_target_out" != *"Unnecessary '@unsafe'"* ]] || [[ "$lint_target_out" != *"Lint passed"* ]]; then
        echo "# --lint did not analyze $target"
        echo "$lint_target_out"
        exit 1
    fi
done

conditional_unsafe_input="$DIR/lint-conditional-unsafe.valk"
for target in linux-x64 linux-arm64 macos-x64 macos-arm64 win-x64; do
    conditional_unsafe_out=$("$VALK" build "$conditional_unsafe_input" --lint --target "$target" 2>&1) || {
        echo "# --lint failed for a target-specific unsafe scope on $target"
        echo "$conditional_unsafe_out"
        exit 1
    }
    if [[ "$conditional_unsafe_out" == *"Unnecessary '@unsafe'"* ]] || [[ "$conditional_unsafe_out" != *"Lint passed"* ]]; then
        echo "# --lint mishandled a target-specific unsafe scope on $target"
        echo "$conditional_unsafe_out"
        exit 1
    fi
done

echo "> The compiler and standard library lint without warnings"
repo_root="$(cd "$DIR/../.." && pwd)"
for target in linux-x64 linux-arm64 macos-x64 macos-arm64 win-x64; do
    for mode in default lld stdlib; do
        case "$mode" in
            default) clean_lint=$("$VALK" build "$repo_root" --lint --no-warn-deprecated --target "$target" 2>&1) ;;
            lld) clean_lint=$("$VALK" build "$repo_root" --lint --no-warn-deprecated --def "LLD=1" --target "$target" 2>&1) ;;
            stdlib) clean_lint=$("$VALK" build "$repo_root/lib" --lint --no-warn-deprecated --target "$target" 2>&1) ;;
        esac
        status=$?
        clean_lint=$(printf '%s' "$clean_lint" | tr -d '\r')
        if [ "$status" -ne 0 ] || [ "$clean_lint" != "> Lint passed" ]; then
            echo "# Unexpected lint output ($mode, $target):"
            echo "$clean_lint"
            exit 1
        fi
    done
done

def_out=$("$VALK" build "$DIR/def-override" --def "OVERRIDE=cli" --no-warn -c -o "$output" 2>&1) || {
    echo "$def_out"
    exit 1
}

# --io: both Linux backends build and run; another name is refused
if [[ "$(uname -s)" == "Linux" ]]; then
    for backend in uring epoll; do
        io_out=$("$VALK" build "$input" --no-warn -c --io "$backend" -o "$output" 2>&1) || {
            echo "# --io $backend failed to build"
            echo "$io_out"
            exit 1
        }
        "$output" || exit 1
    done
fi
io_out=$("$VALK" build "$input" --no-warn -c --io select -o "$output" 2>&1) && {
    echo "# --io accepted an unknown name"
    exit 1
}
if [[ "$io_out" != *"'--io' expects uring or epoll"* ]]; then
    echo "# Unexpected --io error"
    echo "$io_out"
    exit 1
fi

# --cpu: this machine's CPU builds and runs; native refuses a cross target; an unknown
# name is reported once, before any unit is compiled
cpu_out=$("$VALK" build "$input" --no-warn -c --release --cpu native -o "$output" 2>&1) || {
    echo "# --cpu native failed to build"
    echo "$cpu_out"
    exit 1
}
"$output" || exit 1
case "$(uname -m)" in
    x86_64|amd64) cross_target=linux-arm64 ;;
    *) cross_target=linux-x64 ;;
esac
cpu_out=$("$VALK" build "$input" --no-warn -c --cpu native --target "$cross_target" -o "$output" 2>&1) && {
    echo "# --cpu native accepted a cross target"
    exit 1
}
if [[ "$cpu_out" != *"'--cpu native' only applies to this machine's target"* ]]; then
    echo "# Unexpected --cpu native cross target error"
    echo "$cpu_out"
    exit 1
fi
case "$(uname -m)" in
    x86_64|amd64)
        cpu_out=$("$VALK" build "$input" --no-warn -c --cpu no-such-cpu -o "$output" 2>&1) && {
            echo "# --cpu accepted an unknown CPU name"
            exit 1
        }
        if [[ "$cpu_out" != *"LLVM cannot compile for CPU 'no-such-cpu'"* ]]; then
            echo "# Unexpected unknown CPU error"
            echo "$cpu_out"
            exit 1
        fi
        ;;
esac

for filter in clone other; do
    clone_out=$("$VALK" build "$DIR/clone-summary.valk" --test --filter "$filter" --no-warn -o "$output" 2>&1) || {
        echo "# Clone freshness changed with test selection: $filter"
        echo "$clone_out"
        exit 1
    }
    "$output" || exit 1
done

first_offset=$(grep -bo 'return fn' "$DIR/closure-layouts/first.valk")
other_offset=$(grep -bo 'return fn' "$DIR/closure-layouts/other.valk")
if [[ -z "$first_offset" || "$first_offset" != "$other_offset" ]]; then
    echo "# Closure layout regression must use matching source offsets"
    exit 1
fi
for mode in debug release; do
    flags=()
    if [ "$mode" = release ]; then flags+=(--release); fi
    closure_out=$("$VALK" build "$DIR"/closure-layouts/*.valk ${flags[@]+"${flags[@]}"} --def GC_DEBUG=1 --no-warn -o "$output" 2>&1) || {
        echo "# Failed to build closures with colliding source offsets: $mode"
        echo "$closure_out"
        exit 1
    }
    closure_out=$("$output" 2>&1) || {
        echo "# Closure capture layouts were not independent: $mode"
        echo "$closure_out"
        exit 1
    }
    if [[ "$closure_out" != *"closure layouts OK"* ]]; then
        echo "# Closure layout regression did not finish: $mode"
        echo "$closure_out"
        exit 1
    fi
done

for mode in debug release; do
    flags=()
    if [ "$mode" = release ]; then flags+=(--release); fi
    flags_out=$("$VALK" build "$DIR/optimization-flags.valk" ${flags[@]+"${flags[@]}"} --def GC_DEBUG=1 --no-warn -o "$output" 2>&1) || {
        echo "# Failed to build optimization flags: $mode"
        echo "$flags_out"
        exit 1
    }
    flags_out=$("$output" 2>&1) || {
        echo "# Optimization flags did not preserve behavior: $mode"
        echo "$flags_out"
        exit 1
    }
    if [[ "$flags_out" != *"optimization flags OK"* ]]; then
        echo "# Optimization flag regression did not finish: $mode"
        echo "$flags_out"
        exit 1
    fi
done

echo "> Nonreturning operands stop compound expression evaluation"
for mode in default release; do
    termination_flags=()
    if [ "$mode" = release ]; then termination_flags+=(--release); fi
    termination_exe="$workdir/nonreturning-expressions$EXE_SUFFIX"
    if ! "$VALK" build "$DIR/nonreturning-expressions.valk" --no-warn ${termination_flags[@]+"${termination_flags[@]}"} -o "$termination_exe"; then
        exit 1
    fi
    for case in argument conditional-argument closure-argument fnptr-argument binary-left binary-right unary cast field inline array slice if while property index store receiver inline-receiver interface-receiver interface-wrap bound-method multi partial-multi discarded-multi closure fnptr fnptr-wrap isset match match-condition error co co-body await vscope void-argument void-closure-argument void-fnptr-argument void-let void-assign void-return void-vscope void-error-fallback fnptr-callee-argument co-callee-argument; do
        termination_out=$("$termination_exe" "$case" 2>&1)
        termination_status=$?
        if [ "$termination_status" -ne 1 ] || [[ "$termination_out" != *"Nonreturning operand reached"* || "$termination_out" == *"Later operand ran"* ]]; then
            echo "# Nonreturning operand failed: $mode $case (exit $termination_status)"
            echo "$termination_out"
            exit 1
        fi
        case "$case" in
            co-body)
                if [[ "$termination_out" != *"caller continued"* ]]; then
                    echo "# Coroutine body exit suppressed its caller: $mode"
                    echo "$termination_out"
                    exit 1
                fi
                ;;
            argument|conditional-argument|closure-argument|fnptr-argument|binary-right|inline|array|multi|partial-multi|discarded-multi|co|void-argument|void-closure-argument|void-fnptr-argument)
                if [ "$(grep -c '^before operand' <<< "$termination_out")" -ne 1 ]; then
                    echo "# Earlier operand did not run exactly once: $mode $case"
                    echo "$termination_out"
                    exit 1
                fi
                ;;
        esac
    done
done

echo "> Reject cleared callback and inline slots through every read API"
for mode in default release; do
    cleared_flags=()
    if [ "$mode" = release ]; then cleared_flags+=(--release); fi
    cleared_exe="$workdir/cleared-views$EXE_SUFFIX"
    if ! "$VALK" build "$DIR/cleared-views.valk" --no-warn ${cleared_flags[@]+"${cleared_flags[@]}"} -o "$cleared_exe"; then
        exit 1
    fi
    for case in callback callback-get callback-each pointer inline inline-get inline-each nested mode fixed union interface borrow slice string borrowed-field borrowed-method borrowed-bound borrowed-nested borrowed-callback borrowed-interface borrowed-fixed borrowed-union partial-struct partial-nested-field partial-fixed enum enum-get enum-each enum-borrowed; do
        cleared_out=$("$cleared_exe" "$case" 2>&1)
        cleared_status=$?
        if [ "$cleared_status" -ne 1 ] || [[ "$cleared_out" != *"Empty element: the storage holds no value"* ]]; then
            echo "# Cleared view read failed: $mode $case (exit $cleared_status)"
            echo "$cleared_out"
            exit 1
        fi
    done
done

echo "> Reject invalid values in exhaustive enum matches"
for mode in default release; do
    enum_flags=()
    if [ "$mode" = release ]; then enum_flags+=(--release); fi
    enum_exe="$workdir/enum-matches$EXE_SUFFIX"
    if ! "$VALK" build "$DIR/enum-matches.valk" --no-warn ${enum_flags[@]+"${enum_flags[@]}"} -o "$enum_exe"; then
        exit 1
    fi
    for case in statement value; do
        enum_out=$("$enum_exe" "$case" 2>&1)
        enum_status=$?
        if [ "$enum_status" -ne 1 ] || [[ "$enum_out" != *"Invalid enum value in exhaustive match"* || "$enum_out" == *"invalid arm ran"* ]]; then
            echo "# Invalid enum match failed: $mode $case (exit $enum_status)"
            echo "$enum_out"
            exit 1
        fi
    done
done

echo "> Report a missing or invalid main before lowering the entry template"
no_main_out=$("$VALK" build "$lint_input" --no-warn -o "$output" 2>&1)
if [ $? -eq 0 ] || [[ "$no_main_out" != *"No 'main' function found in: "*"lint-no-main.valk"* ]] || [[ "$no_main_out" == *"templates"* ]]; then
    echo "# Missing main was not reported on the input"
    echo "$no_main_out"
    exit 1
fi
printf 'class main {}\n' > "$workdir/class-main.valk"
class_main_out=$("$VALK" build "$workdir/class-main.valk" --no-warn -o "$output" 2>&1)
if [ $? -eq 0 ] || [[ "$class_main_out" != *"'main' must be a function"* ]]; then
    echo "# A non-function main was not reported"
    echo "$class_main_out"
    exit 1
fi

echo "> Options that take a value reject a missing value"
for option in -o --target --filter -L --def; do
    missing_out=$("$VALK" build "$input" --no-warn "$option" 2>&1)
    if [ $? -eq 0 ] || [[ "$missing_out" != *"Option '$option' expects a value"* ]]; then
        echo "# Missing value for $option was accepted"
        echo "$missing_out"
        exit 1
    fi
done
missing_out=$("$VALK" build "$input" --no-warn -o --run 2>&1)
if [ $? -eq 0 ] || [[ "$missing_out" != *"Option '-o' expects a value"* ]]; then
    echo "# A flag was taken as the value of -o"
    echo "$missing_out"
    exit 1
fi

echo "> A repeated option keeps its last value"
out=$("$VALK" build "$input" --no-warn -o "$workdir/first$EXE_SUFFIX" -o "$workdir/last$EXE_SUFFIX" 2>&1)
if [ ! -f "$workdir/last$EXE_SUFFIX" ] || [ -f "$workdir/first$EXE_SUFFIX" ]; then
    echo "# The last -o should win"
    echo "$out"
    exit 1
fi

echo "> -o creates missing directories"
out=$("$VALK" build "$input" --no-warn -o "$workdir/new/sub/app$EXE_SUFFIX" 2>&1)
if [ ! -f "$workdir/new/sub/app$EXE_SUFFIX" ]; then
    echo "# The output directory was not created"
    echo "$out"
    exit 1
fi

echo "> A panic writes to stderr"
"$VALK" build "$DIR/../exit-code/panic-line.valk" --no-warn -o "$workdir/panic-line$EXE_SUFFIX" >/dev/null 2>&1
panic_stdout=$("$workdir/panic-line$EXE_SUFFIX" 2>/dev/null)
panic_stderr=$("$workdir/panic-line$EXE_SUFFIX" 2>&1 >/dev/null)
if [ -n "$panic_stdout" ] || [[ "$panic_stderr" != *"Explicit panic at"* ]]; then
    echo "# The panic message belongs on stderr: stdout '$panic_stdout', stderr '$panic_stderr'"
    exit 1
fi

echo "> Compile errors write to stderr"
error_stdout=$("$VALK" build "$DIR/../compile-errors/ce-default-uses-param.valk" --no-warn 2>/dev/null)
error_stderr=$("$VALK" build "$DIR/../compile-errors/ce-default-uses-param.valk" --no-warn 2>&1 >/dev/null)
if [ -n "$error_stdout" ] || [[ "$error_stderr" != *"# Error: "* ]]; then
    echo "# The compile error belongs on stderr: stdout '$error_stdout', stderr '$error_stderr'"
    exit 1
fi

echo "> ansi.supported needs a terminal unless forced, and respects NO_COLOR"
"$VALK" build "$DIR/no-color.valk" --no-warn -o "$workdir/no-color$EXE_SUFFIX" >/dev/null 2>&1
piped=$(TERM=xterm NO_COLOR= FORCE_COLOR= CLICOLOR_FORCE= "$workdir/no-color$EXE_SUFFIX" 2>&1 | tr -d '\r')
forced=$(TERM=xterm NO_COLOR= FORCE_COLOR=1 "$workdir/no-color$EXE_SUFFIX" 2>&1 | tr -d '\r')
plain=$(TERM=xterm NO_COLOR=1 FORCE_COLOR=1 "$workdir/no-color$EXE_SUFFIX" 2>&1 | tr -d '\r')
if [ "$piped" != "false" ] || [ "$forced" != "true" ] || [ "$plain" != "false" ]; then
    echo "# Color detection is wrong: piped '$piped', forced '$forced', NO_COLOR '$plain'"
    exit 1
fi

echo "> The target list in --help matches the invalid target message"
help_targets=$("$VALK" build --help | grep -A1 -- '--target' | tail -n 1 | sed 's/^ *//')
invalid_targets=$("$VALK" build "$input" --target nope 2>&1 | sed -n 's/^Supported: //p')
if [ -z "$help_targets" ] || [ "$help_targets" != "$invalid_targets" ]; then
    echo "# Target lists differ: help '$help_targets' vs error '$invalid_targets'"
    exit 1
fi

echo "> valk completion prints a script for bash, zsh and fish"
for shell in bash zsh fish; do
    script=$("$VALK" completion $shell) || { echo "# valk completion $shell failed"; exit 1; }
    if [[ "$script" != *"make ls doc fmt"* ]] || [[ "$script" != *"ls --names"* ]]; then
        echo "# valk completion $shell must complete the commands and the make names"
        exit 1
    fi
done
if command -v bash >/dev/null && ! "$VALK" completion bash | bash -n; then
    echo "# The bash completion script has a syntax error"
    exit 1
fi
# Every option of 'valk build -h' is completed
build_script=$("$VALK" completion bash)
for option in $("$VALK" build --help | grep -oE '^  (-[a-zA-Z-]+( -[a-zA-Z-]+)*)' ); do
    if [[ " $build_script " != *" $option "* ]] && [[ "$build_script" != *" $option\""* ]]; then
        echo "# The completion scripts miss the build option $option"
        exit 1
    fi
done
if "$VALK" completion nope >/dev/null 2>&1; then
    echo "# valk completion with an unknown shell must fail"
    exit 1
fi

echo "> valk fmt formats files in place"
printf 'fn main() {\n  let  x = 1\n}\n' > "$workdir/fmt.valk"
fmt_out=$("$VALK" fmt "$workdir/fmt.valk" 2>&1) || {
    echo "# valk fmt failed"
    echo "$fmt_out"
    exit 1
}
if ! grep -q '^    let x = 1$' "$workdir/fmt.valk"; then
    echo "# valk fmt did not format the file"
    cat "$workdir/fmt.valk"
    exit 1
fi
if [[ "$fmt_out" != *"fmt.valk"* ]] || [[ "$fmt_out" != *"Formatted 1 file"* ]] || [[ "$fmt_out" == *"Compiled in"* ]]; then
    echo "# valk fmt should list the changed file"
    echo "$fmt_out"
    exit 1
fi
fmt_again=$("$VALK" fmt "$workdir/fmt.valk" 2>&1)
if [[ "$fmt_again" != *"Already formatted"* ]]; then
    echo "# A formatted file should be reported as such"
    echo "$fmt_again"
    exit 1
fi

echo "> A --filter that matches no test fails"
filter_out=$("$VALK" build "$DIR/../diagnostics/assert.valk" --test --filter nomatch -o "$workdir/nomatch$EXE_SUFFIX" 2>&1)
filter_code=$?
if [ "$filter_code" -eq 0 ] || [[ "$filter_out" != *"No test name contains 'nomatch'"* ]]; then
    echo "# --filter without a match must fail"
    echo "$filter_out"
    exit 1
fi

echo "> valk run hints at -- for program arguments"
run_out=$("$VALK" run "$input" alice 2>&1)
if [[ "$run_out" != *"Arguments for the program go after '--'"* ]]; then
    echo "# valk run with a stray argument should point at '--'"
    echo "$run_out"
    exit 1
fi

echo "> valk run passes compiler flags after -- to the program"
printf 'fn main(args: Array[String]) {\n    args.remove(0)\n    println("args:" + args.join(","))\n}\n' > "$workdir/pass-args.valk"
pass_out=$("$VALK" run "$workdir/pass-args.valk" -- -r --ir --docs --fmt --leak-check 2>&1)
if [[ "$pass_out" != *"args:-r,--ir,--docs,--fmt,--leak-check"* ]]; then
    echo "# Flags after '--' belong to the program"
    echo "$pass_out"
    exit 1
fi

echo "> valk fmt --check lists unformatted files and writes nothing"
printf 'fn main() {\n  let  y = 2\n}\n' > "$workdir/check.valk"
cp "$workdir/check.valk" "$workdir/check.orig"
check_out=$("$VALK" fmt "$workdir/check.valk" --check 2>&1)
check_code=$?
if [ "$check_code" -ne 1 ] || [[ "$check_out" != *"check.valk"* ]] || ! cmp -s "$workdir/check.valk" "$workdir/check.orig"; then
    echo "# valk fmt --check must fail without writing (exit $check_code)"
    echo "$check_out"
    exit 1
fi
"$VALK" fmt "$workdir/check.valk" >/dev/null 2>&1
if ! "$VALK" fmt "$workdir/check.valk" --check >/dev/null 2>&1; then
    echo "# valk fmt --check must pass on a formatted file"
    exit 1
fi

echo "> valk fmt normalizes 0.8.10 syntax (tags, const generics, is constraints, named unions)"
cat > "$workdir/fmt-0810.valk" <<'EOF'
class   Foo[ T  is  Bar + $eq , const  N : uint ]  is  Baz {
    id : int   `  json : "user_id" ,  omitempty  `
    name : String ( "hi" )   $tag( json : "full_name" ,  omitempty )
}

union   Res[ T , E ] {
    ok ( T )
    err ( E )
    empty
}
EOF
"$VALK" fmt "$workdir/fmt-0810.valk" >/dev/null 2>&1 || {
    echo "# valk fmt failed on 0.8.10 syntax"
    exit 1
}
for want in \
    'class Foo[T is Bar + $eq, const N: uint] is Baz {' \
    '    id: int `json: "user_id", omitempty`' \
    '    name: String ("hi") $tag(json: "full_name", omitempty)' \
    '    ok(T)' \
    '    err(E)'; do
    if ! grep -Fq "$want" "$workdir/fmt-0810.valk"; then
        echo "# valk fmt output missing expected line: $want"
        cat "$workdir/fmt-0810.valk"
        exit 1
    fi
done
if ! "$VALK" fmt "$workdir/fmt-0810.valk" --check >/dev/null 2>&1; then
    echo "# valk fmt was not idempotent on 0.8.10 syntax"
    exit 1
fi

echo "> valk --version"
if [[ "$("$VALK" --version 2>&1)" != "valk-"* ]]; then
    echo "# valk --version must print the version"
    exit 1
fi

echo "> Command help and unknown commands"
if [[ "$("$VALK" fmt -h 2>&1)" != *"Usage: valk fmt"* ]] || [[ "$("$VALK" make -h 2>&1)" != *"Usage: valk make"* ]]; then
    echo "# valk fmt -h and valk make -h need their own help"
    exit 1
fi
unknown_out=$("$VALK" nope 2>&1)
unknown_code=$?
if [ "$unknown_code" -ne 1 ] || [[ "$unknown_out" != *"Unknown command 'nope'"* ]] || [[ "$("$VALK" -h)" != *"valk lsp"* ]]; then
    echo "# An unknown command must say so"
    echo "$unknown_out"
    exit 1
fi

echo "> Concurrent builds never fail on the IR cache"
concurrent_pids=()
for i in 1 2 3 4 5 6; do
    printf 'fn main() {\n    println("build %s")\n}\n' "$i" > "$workdir/concurrent-$i.valk"
    "$VALK" build "$workdir/concurrent-$i.valk" --no-warn -c -o "$workdir/concurrent-$i$EXE_SUFFIX" > "$workdir/concurrent-$i.log" 2>&1 &
    concurrent_pids+=($!)
done
concurrent_failed=0
for pid in "${concurrent_pids[@]}"; do
    wait "$pid" || concurrent_failed=1
done
if [ "$concurrent_failed" -ne 0 ]; then
    echo "# A concurrent build failed"
    cat "$workdir"/concurrent-*.log
    exit 1
fi
for i in 1 2 3 4 5 6; do
    if [ "$("$workdir/concurrent-$i$EXE_SUFFIX")" != "build $i" ]; then
        echo "# Concurrent build produced a wrong program: $i"
        exit 1
    fi
done

echo "> Compile generated deep and long inputs"
repeat() { printf "%.0s$1" $(seq 1 "$2"); }
deep_src="$workdir/deep.valk"
deep_exe="$workdir/deep$EXE_SUFFIX"
build_deep() {
    local expected="$1"
    if ! $TIMEOUT "$VALK" build "$deep_src" --no-warn -o "$deep_exe"; then
        echo "# Generated input failed to compile: $deep_src"
        exit 1
    fi
    deep_out=$("$deep_exe" 2>&1)
    if [ "$deep_out" != "$expected" ]; then
        echo "# Generated input printed '$deep_out', expected '$expected'"
        exit 1
    fi
}
echo "fn main() { let a = 1$(repeat ' + 1' 5000) println(a) }" > "$deep_src"
build_deep 5001
echo "fn main() { let a = 1$(repeat ' + 2 * 3 - 4 / 2' 2000) println(a) }" > "$deep_src"
build_deep 8001
echo "fn main() { let a = \"x\"$(repeat ' + "y"' 5000) println(a.length) }" > "$deep_src"
build_deep 5001
echo "fn main() { let a = $(repeat '(' 500)1$(repeat ')' 500) println(a) }" > "$deep_src"
build_deep 1
echo "fn main() { $(repeat '{ ' 500)println(1)$(repeat ' }' 500) }" > "$deep_src"
build_deep 1
echo "struct Big { data: [u8 x 100000] } fn main() { let b = Big{} let a: [u8 x 100000] = .{ 7... } println(b.data[5] + a[99999]) }" > "$deep_src"
build_deep 7
cat > "$deep_src" <<'EOF'
class FlagTest {
    value: int (0)
}
fn flag_inline(value: int) int $inline { return value + 1 }
fn flag_plain(value: int) int { return value + 2 }
fn main() {
    let item = FlagTest { value: 12 }
    println(flag_inline(flag_plain(item.value)))
}
EOF
build_deep 15
for form in paren block call index ternary; do
    case "$form" in
        paren) echo "fn main() { let a = $(repeat '(' 3000)1$(repeat ')' 3000) println(a) }" > "$deep_src" ;;
        block) echo "fn main() { $(repeat '{ ' 3000)println(1)$(repeat ' }' 3000) }" > "$deep_src" ;;
        call) echo "fn f(x: int) int { return x } fn main() { let a = $(repeat 'f(' 3000)1$(repeat ')' 3000) println(a) }" > "$deep_src" ;;
        index) echo "fn main() { let s = [int x 2]{ 0, 1 } let a = $(repeat 's[' 3000)0$(repeat ']' 3000) println(a) }" > "$deep_src" ;;
        ternary) echo "fn main() { let a = $(repeat 'true ? 1 : ' 3000)2 println(a) }" > "$deep_src" ;;
    esac
    deep_out=$($TIMEOUT "$VALK" build "$deep_src" --no-warn -o "$deep_exe" 2>&1)
    deep_status=$?
    if [ "$deep_status" -ne 1 ] || [[ "$deep_out" != *"nesting too deep"* ]]; then
        echo "# Deep $form input did not report its nesting (exit $deep_status)"
        echo "$deep_out" | cut -c1-200
        exit 1
    fi
done

echo "> File LOC and Parse LOC count generic function instances"
loc_dir="$workdir/loc"
mkdir -p "$loc_dir"
loc_base=$("$VALK" build "$DIR/loc-generics.valk" --lint --no-warn -v 2>&1) || { echo "$loc_base"; exit 1; }
check_stats "$loc_base"
for ending in crlf no-final-newline; do
    case "$ending" in
        crlf) awk '{ printf "%s\r\n", $0 }' "$DIR/loc-generics.valk" > "$loc_dir/$ending.valk" ;;
        no-final-newline) printf '%s' "$(cat "$DIR/loc-generics.valk")" > "$loc_dir/$ending.valk" ;;
    esac
    loc_out=$("$VALK" build "$loc_dir/$ending.valk" --lint --no-warn -v 2>&1) || { echo "$loc_out"; exit 1; }
    check_stats "$loc_out"
    if [ "$(loc_value "$loc_out" File)" -ne "$(loc_value "$loc_base" File)" ] \
        || [ "$(loc_value "$loc_out" Parse)" -ne "$(loc_value "$loc_base" Parse)" ]; then
        echo "# Line endings changed LOC counts: $ending"
        echo "$loc_base"
        echo "$loc_out"
        exit 1
    fi
done
for kind in class function ordinary; do
    case "$kind" in
        # A class instantiation reads only the declarations; its methods count when specialized
        class) pattern='    value: T'; extra=1 ;;
        function) pattern='    return value'; extra=3 ;;
        ordinary) pattern='    let a'; extra=1 ;;
    esac
    awk -v pattern="$pattern" 'index($0, pattern) == 1 { print "" } { print }' "$DIR/loc-generics.valk" > "$loc_dir/$kind.valk"
    loc_out=$("$VALK" build "$loc_dir/$kind.valk" --lint --no-warn -v 2>&1) || { echo "$loc_out"; exit 1; }
    check_stats "$loc_out"
    if [ "$(loc_value "$loc_out" File)" -ne "$(( $(loc_value "$loc_base" File) + 1 ))" ] \
        || [ "$(loc_value "$loc_out" Parse)" -ne "$(( $(loc_value "$loc_base" Parse) + extra ))" ]; then
        echo "# Incorrect LOC delta for $kind"
        echo "$loc_base"
        echo "$loc_out"
        exit 1
    fi
done

depr_dir="$workdir/depr-check"
mkdir -p "$depr_dir/dep/src" "$depr_dir/app/src"
cat > "$depr_dir/dep/valk.json" <<'EOF'
{}
EOF
cat > "$depr_dir/dep/src/dep.valk" <<'EOF'
/// Deprecated: use `new_helper` instead.
+ fn old_helper() uint $deprecated { return 1 }
EOF
cat > "$depr_dir/app/valk.json" <<'EOF'
{ "dependencies": { "dep": { "src": "../dep" } } }
EOF
cat > "$depr_dir/app/src/main.valk" <<'EOF'
use dep

/// Deprecated: use `fresh`.
fn stale() uint $deprecated { return 1 }
fn fresh() uint { return 2 }

fn main() {
    println(stale() + fresh() + dep.old_helper())
    let unused = 5
}
EOF

deprecated_out=$("$VALK" build "$depr_dir/app" --lint 2>&1) || {
    echo "# --lint rejected a call to a deprecated function"
    echo "$deprecated_out"
    exit 1
}
if [[ "$deprecated_out" != *"'old_helper' is deprecated: use \`new_helper\` instead."* ]] \
    || [[ "$deprecated_out" == *"'stale' is deprecated"* ]]; then
    echo "# A deprecated function must warn from another package and stay quiet in its own"
    echo "$deprecated_out"
    exit 1
fi

quiet_deprecated_out=$("$VALK" build "$depr_dir/app" --lint --no-warn-deprecated 2>&1) || {
    echo "# --no-warn-deprecated rejected the build"
    echo "$quiet_deprecated_out"
    exit 1
}
if [[ "$quiet_deprecated_out" == *"is deprecated"* ]] || [[ "$quiet_deprecated_out" != *"Variable 'unused' was declared but never used"* ]] || [[ "$quiet_deprecated_out" != *"Lint passed"* ]]; then
    echo "# --no-warn-deprecated must drop only the deprecation warnings"
    echo "$quiet_deprecated_out"
    exit 1
fi

# A borrow parameter the body never keeps is reported with its `local` spelling
hint_out=$("$VALK" build "$DIR/local-hint.valk" -o "$output" --run 2>&1) || {
    echo "# The local-hint program failed to build or run"
    echo "$hint_out"
    exit 1
}
hint_lines=$(printf '%s' "$hint_out" | grep "is never kept" | sed 's/.*local-hint.valk://' | cut -d: -f1 | sort -n | tr '\n' ' ')
if [ "$hint_lines" != "13 18 19 20 21 " ] || [[ "$hint_out" != *"write 'local mut &[u8]'"* ]] || [[ "$hint_out" != *"write '?local &[u8]'"* ]]; then
    echo "# Expected local hints for hint_sum, hint_maybe, hint_pt, hint_lend and hint_mut only"
    echo "$hint_out"
    exit 1
fi
hint_error_out=$("$VALK" build "$DIR/local-hint-error.valk" -o "$output" 2>&1) && {
    echo "# Frame storage into an owned borrow parameter must fail"
    echo "$hint_error_out"
    exit 1
}
if [[ "$hint_error_out" != *"parameter 'p' of 'hint_pt' may keep it"* ]] || [[ "$hint_error_out" != *"'p' is never kept: write 'local &HintPt'"* ]]; then
    echo "# The frame-storage error must say that 'local' would do"
    echo "$hint_error_out"
    exit 1
fi

# `shared T` was removed in 0.9.0: it must fail with a migration message
spelling_out=$("$VALK" build "$DIR/shared-spelling.valk" -o "$output" 2>&1) && {
    echo "# The removed 'shared T' spelling must fail to build"
    echo "$spelling_out"
    exit 1
}
if [[ "$spelling_out" != *"'shared T' was removed: write 'atomic T'"* ]]; then
    echo "# 'shared T' must explain to write 'atomic T'"
    echo "$spelling_out"
    exit 1
fi

# An unreachable break or continue is reported, and must not change the divergence analysis
divergence_out=$("$VALK" build "$DIR/divergence.valk" -o "$output" --run 2>&1) || {
    echo "# The divergence program failed to build or run"
    echo "$divergence_out"
    exit 1
}
if [ "$(printf '%s' "$divergence_out" | grep -c "Unreachable code")" -ne 2 ] || [[ "$divergence_out" != *"divergence ok"* ]]; then
    echo "# Expected two unreachable-code warnings and a successful run"
    echo "$divergence_out"
    exit 1
fi

# Array[shared T] of a struct with references builds without -o
shared_struct_valk="$VALK"
if [ -e "$VALK" ]; then
    shared_struct_valk="$(cd "$(dirname "$VALK")" && pwd)/$(basename "$VALK")"
fi
cp "$DIR/shared-struct-array.valk" "$workdir/"
shared_struct_out=$(cd "$workdir" && "$shared_struct_valk" build shared-struct-array.valk --no-warn --run 2>&1)
if [[ "$shared_struct_out" != *"shared structs ok"* ]]; then
    echo "# The Array[shared T] struct program failed to build or run without -o"
    echo "$shared_struct_out"
    exit 1
fi

echo ""
echo "# Test the make commands a project declares"

# The project is built from another directory, so the compiler needs its full path
VALK_BIN="$VALK"
if [ -e "$VALK" ]; then
    VALK_BIN="$(cd "$(dirname "$VALK")" && pwd)/$(basename "$VALK")"
fi

host_os=linux
other_os=macos
case "$(uname -s)" in
    Darwin) host_os=macos; other_os=linux ;;
    MINGW*|MSYS*|CYGWIN*) host_os=win; other_os=linux ;;
esac

project="$workdir/declared"
mkdir -p "$project/src"
cat > "$project/valk.json" <<'JSON'
{
    "make": {
        "hello": { "dir": "src", "global": true },
        "dev": { "dir": "src", "args": "--def \"DEV=1\"" },
        "greet": "echo greeting",
        "broken": ["echo first", "exit 3", "echo never"]
    }
}
JSON
cat > "$project/src/main.valk" <<'VALK'
fn main(args: Array[String]) {
    #if is_defined(DEV)
    print("dev: ")
    #end
    println("hello " + (args.get(1) !? "world"))
}
VALK

ls_out=$(cd "$project" && TERM=xterm "$VALK_BIN" ls 2>&1)
if [[ "$ls_out" == *$'\e'* ]]; then
    echo "# 'valk ls' must not write colors into a pipe"
    exit 1
fi
if [[ "$ls_out" != *"Make commands:"* ]] || [[ "$ls_out" != *"global"* ]] || [[ "$ls_out" != *"default"* ]] \
    || [[ "$ls_out" != *"greet"* ]] || [[ "$ls_out" != *"build src"* ]]; then
    echo "# 'valk ls' must list the make commands, and mark the global and default ones"
    echo "$ls_out"
    exit 1
fi

# One make command shows what it does
one_out=$(cd "$project" && "$VALK_BIN" ls dev 2>&1)
if [[ "$one_out" != *"valk build src"* ]] || [[ "$one_out" != *'--def "DEV=1"'* ]]; then
    echo "# 'valk ls {name}' must show what the make command does"
    echo "$one_out"
    exit 1
fi
names_out=$(cd "$project" && "$VALK_BIN" ls --names 2>&1 | tr -d '\r' | tr '\n' ' ')
if [[ "$names_out" != *"dev greet broken"* ]]; then
    echo "# 'valk ls --names' must print one make command per line, for shell completion"
    echo "$names_out"
    exit 1
fi
unknown_ls=$(cd "$project" && "$VALK_BIN" ls nope 2>&1)
if [[ "$unknown_ls" != *"no make command named 'nope'"* ]]; then
    echo "# 'valk ls {name}' must report a name that is not there"
    echo "$unknown_ls"
    exit 1
fi

# A target with a directory is built, with its own arguments
named_out=$(cd "$project" && "$VALK_BIN" make dev --run -- Ada 2>&1)
if [[ "$named_out" != *"dev: hello Ada"* ]]; then
    echo "# 'valk make dev --run -- Ada' must build with the declared arguments and pass Ada on"
    echo "$named_out"
    exit 1
fi

# Without a name the first make command is run
default_out=$(cd "$project" && "$VALK_BIN" make --run 2>&1)
if [[ "$default_out" != *"hello world"* ]] || [[ "$default_out" == *"dev: "* ]]; then
    echo "# 'valk make' must run the first make command"
    echo "$default_out"
    exit 1
fi

# A make command that is a line is run, with what follows '--' appended as one argument.
# `echo` keeps the quotes on Windows and drops them in a shell, so both spellings pass.
command_out=$(cd "$project" && "$VALK_BIN" make greet -- "two words" 2>&1)
if [[ "$command_out" != *"greeting two words"* ]] && [[ "$command_out" != *'greeting "two words"'* ]]; then
    echo "# 'valk make greet -- \"two words\"' must run the command with its argument"
    echo "$command_out"
    exit 1
fi

# A failing line stops the command and is named
broken_out=$(cd "$project" && "$VALK_BIN" make broken 2>&1)
broken_code=$?
if [ "$broken_code" -ne 3 ] || [[ "$broken_out" == *"never"* ]] || { [ "$host_os" != "win" ] && [[ "$broken_out" != *"failed with exit code 3 at: exit 3"* ]]; }; then
    echo "# A failing make line must stop the command and be reported (exit $broken_code)"
    echo "$broken_out"
    exit 1
fi

# build and run take paths, and point at make for a target
target_build_out=$(cd "$project" && "$VALK_BIN" build greet 2>&1)
if [[ "$target_build_out" != *"is a make command of this project, run it with: valk make greet"* ]]; then
    echo "# Building a make command must point at 'valk make'"
    echo "$target_build_out"
    exit 1
fi
path_run_out=$(cd "$project" && "$VALK_BIN" run ./src -- Ada 2>&1)
if [[ "$path_run_out" != *"hello Ada"* ]]; then
    echo "# 'valk run ./src' must still build and run a path"
    echo "$path_run_out"
    exit 1
fi

# An unknown make command says what to look at
unknown_out=$(cd "$project" && "$VALK_BIN" make nope 2>&1)
if [[ "$unknown_out" != *"no make command named 'nope'"* ]]; then
    echo "# An unknown make command must be reported"
    echo "$unknown_out"
    exit 1
fi

# What `define` says is filled in, and the rest is left for the shell
cat > "$project/valk.json" <<'JSON'
{
    "define": { "VERSION": "1.2.3" },
    "make": {
        "show": "echo version=$VERSION braced=${VERSION} missing=[$NOPE] shell=$(echo sub)",
        "app": { "dir": "src", "args": "-o ./app-$VERSION" }
    }
}
JSON
defines_out=$(cd "$project" && "$VALK_BIN" make show 2>&1)
if [[ "$defines_out" != *"version=1.2.3 braced=1.2.3"* ]]; then
    echo "# A make command must use what 'define' says"
    echo "$defines_out"
    exit 1
fi
# What the project does not declare is left for the shell, which only expands it where
# there is one: cmd prints \$NOPE and \$(echo sub) as they are written
if [ "$host_os" != win ] && [[ "$defines_out" != *"missing=[] shell=sub"* ]]; then
    echo "# A make command must leave what it does not declare to the shell"
    echo "$defines_out"
    exit 1
fi
build_defines_out=$(cd "$project" && "$VALK_BIN" make app 2>&1 && ls "$project")
if [[ "$build_defines_out" != *"app-1.2.3"* ]]; then
    echo "# The arguments of a build must use what 'define' says"
    echo "$build_defines_out"
    exit 1
fi

# Vars, lists, needs and lines that run in order
cat > "$project/valk.json" <<'JSON'
{
    "define": { "VERSION": "1.2.3" },
    "vars": {
        "FLAGS": "-o ./app-$VERSION",
        "TARGETS": ["one", "two"]
    },
    "make": {
        "steps": ["echo first", "echo second"],
        "app": { "dir": "src", "args": "$FLAGS" },
        "list": "echo items $TARGETS",
        "all": { "needs": ["steps", "app"], "cmd": "echo done" },
        "loop": { "needs": ["loop"], "cmd": "echo never" }
    }
}
JSON
steps_out=$(cd "$project" && "$VALK_BIN" make steps 2>&1)
if [[ "$steps_out" != *"first"* ]] || [[ "$steps_out" != *"second"* ]]; then
    echo "# The lines of a make command must run in order"
    echo "$steps_out"
    exit 1
fi
list_out=$(cd "$project" && "$VALK_BIN" make list 2>&1)
if [[ "$list_out" != *"items one two"* ]]; then
    echo "# A list var must join with spaces"
    echo "$list_out"
    exit 1
fi
needs_out=$(cd "$project" && "$VALK_BIN" make all 2>&1 && ls "$project")
if [[ "$needs_out" != *"first"* ]] || [[ "$needs_out" != *"done"* ]] || [[ "$needs_out" != *"app-1.2.3"* ]]; then
    echo "# A make command must run what it needs first"
    echo "$needs_out"
    exit 1
fi
loop_out=$(cd "$project" && "$VALK_BIN" make loop 2>&1)
if [[ "$loop_out" != *"needs itself"* ]]; then
    echo "# A make command that needs itself must be reported"
    echo "$loop_out"
    exit 1
fi

# A package inside a project is its own project, so its config is where the make commands come from
mkdir -p "$project/inner"
cat > "$project/inner/valk.json" <<'JSON'
{
    "define": { "INNER": "yes" }
}
JSON
inner_out=$(cd "$project/inner" && "$VALK_BIN" make steps 2>&1)
if [[ "$inner_out" != *"declares no make commands"* ]]; then
    echo "# A package with a config of its own must not run the make commands of a parent"
    echo "$inner_out"
    exit 1
fi

# A line may be written per platform
cat > "$project/valk.json" <<JSON
{
    "make": {
        "platform": [
            { "$host_os": "echo for this system", "default": "echo for another" },
            { "$other_os": "echo never" },
            "echo always"
        ]
    }
}
JSON
platform_out=$(cd "$project" && "$VALK_BIN" make platform 2>&1)
if [[ "$platform_out" != *"for this system"* ]] || [[ "$platform_out" == *"for another"* ]] \
    || [[ "$platform_out" != *"always"* ]]; then
    echo "# A line written per platform must pick the one for this system"
    echo "$platform_out"
    exit 1
fi

# A platform that is not known is a mistake worth reporting
cat > "$project/valk.json" <<'JSON'
{
    "make": { "x": { "cmd": [{ "windows": "echo hi" }] } }
}
JSON
platform_bad=$(cd "$project" && "$VALK_BIN" ls 2>&1)
if [[ "$platform_bad" != *"no platform 'windows'"* ]]; then
    echo "# An unknown platform must be reported"
    echo "$platform_bad"
    exit 1
fi

# A make command is built or run, not both, and never neither
cat > "$project/valk.json" <<'JSON'
{
    "make": { "both": { "dir": "src", "cmd": "echo greeting" } }
}
JSON
both_out=$(cd "$project" && "$VALK_BIN" ls 2>&1)
if [[ "$both_out" != *"it is built or run, not both"* ]]; then
    echo "# A make command with a dir and a cmd must be rejected"
    echo "$both_out"
    exit 1
fi
cat > "$project/valk.json" <<'JSON'
{
    "make": { "empty": { "global": true } }
}
JSON
neither_out=$(cd "$project" && "$VALK_BIN" ls 2>&1)
if [[ "$neither_out" != *"has neither a 'dir' to build nor a 'cmd' to run"* ]]; then
    echo "# A make command with neither must be rejected"
    echo "$neither_out"
    exit 1
fi

echo ""
echo "# Test require.valk.min: a warning, also shown with an error"
min_project="$workdir/valk-min"
mkdir -p "$min_project/src" "$min_project/dep/src"
cat > "$min_project/valk.json" <<'JSON'
{
    "dependencies": { "dep": { "src": "./dep" } }
}
JSON
cat > "$min_project/dep/valk.json" <<'JSON'
{
    "name": "dep",
    "require": { "valk": { "min": "99.0.0" } }
}
JSON
printf '+ fn hello() String { return "hi" }\n' > "$min_project/dep/src/dep.valk"
printf 'use dep\nfn main() { println(dep.hello()) }\n' > "$min_project/src/main.valk"
min_out=$("$VALK" build "$min_project/src" -o "$workdir/valk-min-app$EXE_SUFFIX" 2>&1)
if [ $? -ne 0 ] || [[ "$min_out" != *"Package 'dep' requires valk 99.0.0 or newer"* ]]; then
    echo "# A package that needs a newer valk must build with a warning"
    echo "$min_out"
    exit 1
fi
printf 'use dep\nfn main() { println(dep.hello_new()) }\n' > "$min_project/src/main.valk"
min_out=$("$VALK" build "$min_project/src" --no-warn -o "$workdir/valk-min-app$EXE_SUFFIX" 2>&1)
if [ $? -eq 0 ] || [[ "$min_out" != *"requires valk 99.0.0 or newer"* ]] || [[ "$min_out" != *"hello_new"* ]]; then
    echo "# A failed build must show the valk requirement next to the error"
    echo "$min_out"
    exit 1
fi
printf 'use dep\nfn main() { println(dep.hello()) }\n' > "$min_project/src/main.valk"
sed -i.bak 's/"99.0.0"/"0.1.0"/' "$min_project/dep/valk.json"
min_out=$("$VALK" build "$min_project/src" -o "$workdir/valk-min-app$EXE_SUFFIX" 2>&1)
if [ $? -ne 0 ] || [[ "$min_out" == *"requires valk"* ]]; then
    echo "# A requirement that is met must stay quiet"
    echo "$min_out"
    exit 1
fi

echo ""
echo "# Test --debug: stack traces and debug info"
trace_out=$($TIMEOUT "$VALK" build "$DIR/debug-trace.valk" --no-warn -d -o "$workdir/debug-trace$EXE_SUFFIX" 2>&1 && $TIMEOUT "$workdir/debug-trace$EXE_SUFFIX" 2>&1)
trace_code=$?
# Paths are shown relative to where the build ran
trace_out=$(printf '%s' "$trace_out" | tr -d '\r' | sed 's#[^ (]*/debug-trace\.valk#debug-trace.valk#g')
expected_trace="Unhandled error 'LookupError.missing' at debug-trace.valk:5
Stack trace:
  at Box.pick (debug-trace.valk:5)
  at closure in main.deeper[int] (debug-trace.valk:12)
  at main.deeper[int] (debug-trace.valk:14)
  at main.main (debug-trace.valk:20)"
if [ "$trace_code" -ne 1 ] || [[ "$trace_out" != *"$expected_trace"* ]]; then
    echo "# A panic in a --debug build must print the stack trace (exit code $trace_code)"
    echo "$trace_out"
    exit 1
fi
plain_out=$($TIMEOUT "$VALK" build "$DIR/debug-trace.valk" --no-warn -o "$workdir/plain-trace$EXE_SUFFIX" 2>&1 && $TIMEOUT "$workdir/plain-trace$EXE_SUFFIX" 2>&1)
plain_out=$(printf '%s' "$plain_out" | tr -d '\r' | sed 's#[^ (]*/debug-trace\.valk#debug-trace.valk#g')
if [[ "$plain_out" == *"Stack trace"* ]] || [[ "$plain_out" != *"Unhandled error 'LookupError.missing' at debug-trace.valk:5"* ]]; then
    echo "# Without --debug a panic prints no stack trace"
    echo "$plain_out"
    exit 1
fi
debug_ir=$("$VALK" build "$DIR/debug-trace.valk" --no-warn -d --ir -o "$workdir/debug-trace.ir" 2>&1 && cat "$workdir/debug-trace.ir")
for needle in "!DICompileUnit(" "name: \"Box.pick\"" "!DILocalVariable(name: \"box\", arg: 1" "!DILocation(line: 12"; do
    if [[ "$debug_ir" != *"$needle"* ]]; then
        echo "# The --debug IR is missing: $needle"
        exit 1
    fi
done
if [ -z "$EXE_SUFFIX" ]; then
    fault_out=$($TIMEOUT "$VALK" build "$DIR/debug-fault.valk" --no-warn -d -o "$workdir/debug-fault" 2>&1 && $TIMEOUT "$workdir/debug-fault" 2>&1)
    fault_out=$(printf '%s' "$fault_out" | sed 's#[^ (]*/debug-fault\.valk#debug-fault.valk#g')
    expected_fault="Segmentation fault
Stack trace:
  at main.poke (debug-fault.valk:4)
  at main.main (debug-fault.valk:9)"
    if [[ "$fault_out" != *"$expected_fault"* ]]; then
        echo "# A crash in a --debug build must print the stack trace"
        echo "$fault_out"
        exit 1
    fi
fi

echo ""
echo "# Test --stack-traces: production traces and line tables without full --debug"
rel_trace_out=$($TIMEOUT "$VALK" build "$DIR/debug-trace.valk" --no-warn --release --stack-traces -o "$workdir/rel-trace$EXE_SUFFIX" 2>&1 && $TIMEOUT "$workdir/rel-trace$EXE_SUFFIX" 2>&1)
rel_trace_code=$?
rel_trace_out=$(printf '%s' "$rel_trace_out" | tr -d '\r' | sed 's#[^ (]*/debug-trace\.valk#debug-trace.valk#g')
if [ "$rel_trace_code" -ne 1 ] || [[ "$rel_trace_out" != *"$expected_trace"* ]]; then
    echo "# A panic in a --release --stack-traces build must print the stack trace (exit code $rel_trace_code)"
    echo "$rel_trace_out"
    exit 1
fi
opt_trace_out=$($TIMEOUT "$VALK" build "$DIR/debug-trace.valk" --no-warn --opt --stack-traces -o "$workdir/opt-trace$EXE_SUFFIX" 2>&1 && $TIMEOUT "$workdir/opt-trace$EXE_SUFFIX" 2>&1)
opt_trace_code=$?
opt_trace_out=$(printf '%s' "$opt_trace_out" | tr -d '\r' | sed 's#[^ (]*/debug-trace\.valk#debug-trace.valk#g')
if [ "$opt_trace_code" -ne 1 ] || [[ "$opt_trace_out" != *"$expected_trace"* ]]; then
    echo "# A panic in an --opt --stack-traces build must print the stack trace (exit code $opt_trace_code)"
    echo "$opt_trace_out"
    exit 1
fi
st_ir=$("$VALK" build "$DIR/stack-traces-prod.valk" --no-warn --release --stack-traces --ir -o "$workdir/st-prod.ir" 2>&1 && cat "$workdir/st-prod.ir")
for needle in "emissionKind: LineTablesOnly" 'name: "main.leaf_add"' 'name: "main.worker_boom"' "!DILocation("; do
    if [[ "$st_ir" != *"$needle"* ]]; then
        echo "# The --stack-traces IR is missing: $needle"
        exit 1
    fi
done
for forbidden in "emissionKind: FullDebug" "@llvm.dbg.declare" "!DILocalVariable(" 'valk.dbg.main__leaf_add'; do
    if [[ "$st_ir" == *"$forbidden"* ]]; then
        echo "# The --stack-traces IR must not contain: $forbidden"
        exit 1
    fi
done
prod_out=$($TIMEOUT "$VALK" build "$DIR/stack-traces-prod.valk" --no-warn --release --stack-traces -o "$workdir/st-prod$EXE_SUFFIX" 2>&1 && $TIMEOUT "$workdir/st-prod$EXE_SUFFIX" 2>&1)
prod_code=$?
prod_out=$(printf '%s' "$prod_out" | tr -d '\r' | sed 's#[^ (]*/stack-traces-prod\.valk#stack-traces-prod.valk#g')
for needle in "DEBUG=false" "STACK_TRACES=true" "STACK_SIZE=1048576" "SUM=42" "coro trace at stack-traces-prod.valk:19" "at main.worker_boom (stack-traces-prod.valk:19)"; do
    if [ "$prod_code" -ne 1 ] || [[ "$prod_out" != *"$needle"* ]]; then
        echo "# The --release --stack-traces run is missing '$needle' (exit code $prod_code)"
        echo "$prod_out"
        exit 1
    fi
done
st_regions=$("$VALK" build "$DIR/stack-traces-prod.valk" --no-warn --release --stack-traces --region-report -o "$workdir/st-prod-reg$EXE_SUFFIX" 2>&1)
if [[ "$st_regions" != *"TempBox"* ]] || [[ "$st_regions" != *"region"* && "$st_regions" != *"frame"* ]]; then
    echo "# --stack-traces must keep region escape analysis enabled"
    echo "$st_regions"
    exit 1
fi

echo ""
echo "# Test library names with dots link by name"
link_args() {
    "$VALK" build "$DIR/link-names.valk" --no-warn -vvv --target "$1" -o "$workdir/link-names" 2>&1 | grep "Full link command" | tr -d '\r'
}
linux_link=$(link_args linux-x64)
for needle in " -lgobject-2.0 " " -lpython3.12 " " -l:libexact.so " " -l:libother.so.3 "; do
    if [[ "$linux_link" != *"$needle"* ]]; then
        echo "# The linux link command is missing:$needle"
        echo "$linux_link"
        exit 1
    fi
done
win_link=$(link_args win-x64)
for needle in '"gobject-2.0.lib"' '"python3.12.lib"' '"libexact.so"'; do
    if [[ "$win_link" != *"$needle"* ]]; then
        echo "# The windows link command is missing: $needle"
        echo "$win_link"
        exit 1
    fi
done

if [[ "$(uname -s)" == "Linux" ]]; then
    echo ""
    echo "# Test file reads and writes without an io_uring ring"
    "$VALK" build "$DIR/no-ring-files.valk" --no-warn -o "$workdir/no-ring-files" > /dev/null || exit 1
    # Rings count against the locked-memory limit; with none left a file access blocks instead
    no_ring_out=$(ulimit -l 0 && "$workdir/no-ring-files" "$workdir/no-ring.txt" 2>&1)
    if [[ "$no_ring_out" != "hello" ]]; then
        echo "# File access failed without a ring:"
        echo "$no_ring_out"
        exit 1
    fi
fi

# OpenSSL for another target comes from a dependency package; without one the error names it
case "$(uname -s)-$(uname -m)" in
    Linux-x86_64) ossl_target=win-x64; ossl_ext=lib ;;
    *) ossl_target=linux-x64; ossl_ext=a ;;
esac
ossl_dir="$workdir/openssl"
mkdir -p "$ossl_dir/app/src" "$ossl_dir/stdlib" "$ossl_dir/pkg/libs/$ossl_target"
cp -r "$DIR/../../lib/." "$ossl_dir/stdlib/"
rm -f "$ossl_dir/stdlib/libs/$ossl_target/libcrypto."* "$ossl_dir/stdlib/libs/$ossl_target/libssl."*
printf 'use valk.crypto\n\nfn main() {\n    println(crypto.sha256_hex("x"))\n}\n' > "$ossl_dir/app/src/main.valk"
ossl_out=$("$VALK" build "$ossl_dir/app/src" --stdlib "$ossl_dir/stdlib" --target "$ossl_target" --no-warn -o "$ossl_dir/app/out" 2>&1) && {
    echo "# A cross build using crypto must fail without the target's OpenSSL"
    echo "$ossl_out"
    exit 1
}
if [[ "$ossl_out" != *"vman install github.com/valk-lang/openssl-$ossl_target"* ]]; then
    echo "# The missing OpenSSL error must name the package"
    echo "$ossl_out"
    exit 1
fi
if [[ "$ossl_out" != *"--libs"* ]]; then
    echo "# The missing OpenSSL error must say how to allow the package's libraries"
    echo "$ossl_out"
    exit 1
fi
cp "$DIR/../../lib/libs/$ossl_target/libcrypto.$ossl_ext" "$DIR/../../lib/libs/$ossl_target/libssl.$ossl_ext" "$ossl_dir/pkg/libs/$ossl_target/"
echo '{ "name": "openssl" }' > "$ossl_dir/pkg/valk.json"
# A dependency that ships libraries needs "libs": true on its entry
echo '{ "dependencies": { "openssl": { "src": "../pkg" } } }' > "$ossl_dir/app/valk.json"
ossl_out=$("$VALK" build "$ossl_dir/app/src" --stdlib "$ossl_dir/stdlib" --target "$ossl_target" --no-warn -o "$ossl_dir/app/out" 2>&1) && {
    echo "# A dependency shipping libraries must be refused without libs"
    echo "$ossl_out"
    exit 1
}
if [[ "$ossl_out" != *"Dependency 'openssl' ships libraries (libs/$ossl_target): set \"libs\": true"* ]]; then
    echo "# The refused dependency must name the setting"
    echo "$ossl_out"
    exit 1
fi
echo '{ "dependencies": { "openssl": { "src": "../pkg", "libs": true } } }' > "$ossl_dir/app/valk.json"
ossl_out=$("$VALK" build "$ossl_dir/app/src" --stdlib "$ossl_dir/stdlib" --target "$ossl_target" --no-warn -o "$ossl_dir/app/out" 2>&1) || {
    echo "# A dependency holding libs/$ossl_target must provide OpenSSL to the cross build"
    echo "$ossl_out"
    exit 1
}
# Deeper in the tree the permission is not inherited: the project has to list the package itself
mkdir -p "$ossl_dir/mid/src"
echo '{ "name": "mid", "dependencies": { "openssl": { "src": "../pkg", "libs": true } } }' > "$ossl_dir/mid/valk.json"
printf 'fn mid_value() int {\n    return 7\n}\n' > "$ossl_dir/mid/src/mid.valk"
echo '{ "dependencies": { "mid": { "src": "../mid" } } }' > "$ossl_dir/app/valk.json"
ossl_out=$("$VALK" build "$ossl_dir/app/src" --stdlib "$ossl_dir/stdlib" --target "$ossl_target" --no-warn -o "$ossl_dir/app/out" 2>&1) && {
    echo "# Libraries of a dependency's dependency must be refused"
    echo "$ossl_out"
    exit 1
}
if [[ "$ossl_out" != *"Package 'openssl' ships libraries (libs/$ossl_target) and is a dependency of a dependency"* ]]; then
    echo "# The nested package error must explain the root rule"
    echo "$ossl_out"
    exit 1
fi
echo '{ "dependencies": { "mid": { "src": "../mid" }, "openssl": { "src": "../pkg", "libs": true } } }' > "$ossl_dir/app/valk.json"
ossl_out=$("$VALK" build "$ossl_dir/app/src" --stdlib "$ossl_dir/stdlib" --target "$ossl_target" --no-warn -o "$ossl_dir/app/out" 2>&1) || {
    echo "# Listing the nested package in the project with libs must link"
    echo "$ossl_out"
    exit 1
}

# x64 release builds start innermost loops on 32 bytes
if [[ "$(uname -s)" == "Linux" && "$(uname -m)" == "x86_64" ]] && command -v objdump > /dev/null; then
    "$VALK" build "$DIR/loop-align.valk" --release -d --no-warn -o "$workdir/loop-align" > /dev/null || exit 1
    loop_target=$(objdump -d --no-show-raw-insn "$workdir/loop-align" | awk '/<[^>]*__fill__[^>]*>:$/{p=1;next} p&&/^$/{exit} p&&/\tj[a-z]+ +[0-9a-f]+ </{print $3}' | head -1)
    if [[ -z "$loop_target" ]] || (( 0x$loop_target % 32 != 0 )); then
        echo "# Expected the loop in fill to start on 32 bytes, got: '$loop_target'"
        exit 1
    fi
fi

# The CPU count follows the affinity a process was started with
if [[ "$(uname -s)" == "Linux" ]] && command -v taskset > /dev/null; then
    "$VALK" build "$DIR/cpu-affinity.valk" --no-warn -o "$workdir/cpu-affinity" > /dev/null || exit 1
    one=$(taskset -c 0 "$workdir/cpu-affinity")
    if [[ "$one" != "1" ]]; then
        echo "# Expected 1 CPU under taskset -c 0, got: '$one'"
        exit 1
    fi
    if (( $(nproc --all) > 1 )); then
        two=$(taskset -c 0,1 "$workdir/cpu-affinity")
        if [[ "$two" != "2" ]]; then
            echo "# Expected 2 CPUs under taskset -c 0,1, got: '$two'"
            exit 1
        fi
    fi
fi

if [[ "$(uname -s)" == "Linux" ]]; then
    echo ""
    echo "# Test the HTTP server making room for new connections when out of file descriptors"
    "$VALK" build "$DIR/evict-idle.valk" --no-warn -o "$workdir/evict-idle" > /dev/null || exit 1
    # Some 15 connections fit under this limit; the connection idle the longest is closed for each new one
    (ulimit -n 24 && exec "$workdir/evict-idle" server 19633 > "$workdir/evict-idle.log" 2>&1) &
    evict_pid=$!
    evict_out=$("$workdir/evict-idle" client 19633 60 2>&1)
    kill "$evict_pid" 2> /dev/null
    if [[ "$evict_out" != "served 60" ]]; then
        echo "# Expected every connection to be served:"
        echo "$evict_out"
        cat "$workdir/evict-idle.log"
        exit 1
    fi
fi

echo ""
echo "# Test --deny-warnings / -Werror"
dw_dir="$workdir/deny-warnings"
mkdir -p "$dw_dir/warn" "$dw_dir/clean" "$dw_dir/dep/src" "$dw_dir/depr_app/src"
cat > "$dw_dir/warn/main.valk" <<'EOF'
fn main() {
    let unused = 1
}
EOF
cat > "$dw_dir/clean/main.valk" <<'EOF'
fn main() {
    println("clean-ok")
}
EOF
cat > "$dw_dir/dep/valk.json" <<'EOF'
{}
EOF
cat > "$dw_dir/dep/src/dep.valk" <<'EOF'
/// Deprecated: old helper.
+ fn old_fn() int $deprecated {
    return 7
}
EOF
cat > "$dw_dir/depr_app/valk.json" <<'EOF'
{ "dependencies": { "dep": { "src": "../dep" } } }
EOF
cat > "$dw_dir/depr_app/src/main.valk" <<'EOF'
use dep
fn main() {
    let _ = dep.old_fn()
}
EOF
dw_out_bin="$dw_dir/out_bin"
rm -f "$dw_out_bin"
dw_out=$("$VALK" build "$dw_dir/warn/main.valk" --deny-warnings -o "$dw_out_bin" 2>&1) && {
    echo "# Expected --deny-warnings to fail when a warning is emitted"
    echo "$dw_out"
    exit 1
}
if [[ "$dw_out" != *"--deny-warnings"* ]] || [ -e "$dw_out_bin" ]; then
    echo "# Expected --deny-warnings message and no output binary:"
    echo "$dw_out"
    exit 1
fi
dw_out=$("$VALK" build "$dw_dir/warn/main.valk" -Werror --lint 2>&1) && {
    echo "# Expected -Werror --lint to fail when a warning is emitted"
    echo "$dw_out"
    exit 1
}
dw_out=$("$VALK" build "$dw_dir/clean/main.valk" --deny-warnings -o "$dw_out_bin" 2>&1) || {
    echo "# Expected clean build with --deny-warnings to succeed:"
    echo "$dw_out"
    exit 1
}
if [[ "$("$dw_out_bin")" != "clean-ok" ]]; then
    echo "# Clean binary built with --deny-warnings did not run as expected"
    exit 1
fi
dw_out=$("$VALK" build "$dw_dir/depr_app/src/main.valk" --lint --no-warn-deprecated --deny-warnings 2>&1) || {
    echo "# Expected --no-warn-deprecated --deny-warnings to pass when only deprecated warnings exist:"
    echo "$dw_out"
    exit 1
}
dw_out=$("$VALK" build "$dw_dir/warn/main.valk" --lint --no-warn --deny-warnings 2>&1) || {
    echo "# Expected --no-warn --deny-warnings to pass:"
    echo "$dw_out"
    exit 1
}

echo ""
echo "# Test bench and --coverage"
"$VALK" fmt --check "$DIR/bench-and-coverage.valk" >/dev/null 2>&1 || {
    echo "# bench-and-coverage.valk must be formatted cleanly"
    exit 1
}
bench_out=$($TIMEOUT "$VALK" bench "$DIR/bench-and-coverage.valk" --no-warn -- --bench-iters 500 2>&1) || {
    echo "# valk bench failed:"
    echo "$bench_out"
    exit 1
}
for needle in "BENCH RESULTS" "> simple sum" "> hash payload" "500 iters" "0 B/op" "0 allocs/op" "MB/s" "Benchmarks: 2"; do
    if [[ "$bench_out" != *"$needle"* ]]; then
        echo "# valk bench output is missing: $needle"
        echo "$bench_out"
        exit 1
    fi
done
cat > "$workdir/bench-allocs.valk" <<'EOF'
class Box {
    a: int
    b: int
}

global sink_box: ?Box (null)

fn make_box(v: int) Box $noinline {
    return Box { a: v, b: v + 1 }
}

bench "alloc one box" {
    let x = make_box(1)
    sink_box = x
    b.keep(x)
}

bench "alloc paused setup" {
    while b.loop() {
        b.stop_timer()
        let ignored = make_box(9)
        sink_box = ignored
        b.start_timer()
        let x = make_box(2)
        sink_box = x
        b.keep(x)
    }
}

bench "reset timer inside loop" {
    let did_reset = false
    while b.loop() {
        if !did_reset {
            did_reset = true
            b.reset_timer()
        }
        b.keep(make_box(3))
    }
}
EOF
bench_alloc_out=$($TIMEOUT "$VALK" bench "$workdir/bench-allocs.valk" --no-warn -- --bench-iters 300 2>&1) || {
    echo "# valk bench allocs test failed:"
    echo "$bench_alloc_out"
    exit 1
}
for needle in "> alloc one box" "> alloc paused setup" "> reset timer inside loop" "24 B/op" "1 allocs/op" "Benchmarks: 3"; do
    if [[ "$bench_alloc_out" != *"$needle"* ]]; then
        echo "# valk bench allocs output is missing: $needle"
        echo "$bench_alloc_out"
        exit 1
    fi
done
# A kept number is really computed: 1000 dependent rounds take far more than 10 ns
cat > "$workdir/bench-keep.valk" <<'EOF'
bench "kept number" {
    let seed: uint = 1
    while b.loop() {
        let x = seed++
        each 0 .. 1000 {
            x ^= x << 13
            x ^= x >> 7
            x ^= x << 17
        }
        b.keep(x)
    }
}
EOF
bench_keep_out=$($TIMEOUT "$VALK" bench "$workdir/bench-keep.valk" --release --no-warn -- --bench-iters 500 2>&1) || {
    echo "# valk bench keep test failed:"
    echo "$bench_keep_out"
    exit 1
}
if [[ "$bench_keep_out" != *"> kept number"* ]] || [[ "$bench_keep_out" == *" "[0-9].[0-9]" ns/op"* ]]; then
    echo "# b.keep did not keep the computation of its value:"
    echo "$bench_keep_out"
    exit 1
fi
bench_filt=$($TIMEOUT "$VALK" bench "$DIR/bench-and-coverage.valk" --filter "payload" --no-warn -- --bench-iters 200 2>&1) || {
    echo "# valk bench --filter failed:"
    echo "$bench_filt"
    exit 1
}
if [[ "$bench_filt" != *"> hash payload"* ]] || [[ "$bench_filt" == *"> simple sum"* ]] || [[ "$bench_filt" != *"Benchmarks: 1"* ]]; then
    echo "# valk bench --filter did not select only matching benchmark:"
    echo "$bench_filt"
    exit 1
fi
combo_out=$("$VALK" build "$DIR/bench-and-coverage.valk" --test --bench 2>&1) && {
    echo "# Combining --test and --bench must fail"
    exit 1
}
if [[ "$combo_out" != *"Cannot combine --test and --bench"* ]]; then
    echo "# Unexpected error for --test --bench:"
    echo "$combo_out"
    exit 1
fi

cov_lcov="$workdir/bench-and-coverage.lcov"
cov_out=$($TIMEOUT "$VALK" build "$DIR/bench-and-coverage.valk" --test --coverage --run --no-warn -- --coverage-out "$cov_lcov" --coverage-uncovered 2>&1) || {
    echo "# --test --coverage --run failed:"
    echo "$cov_out"
    exit 1
}
for needle in "COVERAGE" "11/14" "3/4" "78.6%" "uncovered: 3, 12-13"; do
    if [[ "$cov_out" != *"$needle"* ]]; then
        echo "# --test --coverage output is missing: $needle"
        echo "$cov_out"
        exit 1
    fi
done
if [ ! -f "$cov_lcov" ]; then
    echo "# Expected LCOV file to be written: $cov_lcov"
    exit 1
fi
lcov_text=$(cat "$cov_lcov")
for needle in "SF:" "FN:1,main.classify" "FNDA:2,main.classify" "FN:11,main.unused_helper" "FNDA:0,main.unused_helper" "FN:16,main.identity" "FNDA:2,main.identity" "DA:3,0" "DA:24,5" "LF:14" "LH:11" "end_of_record"; do
    if [[ "$lcov_text" != *"$needle"* ]]; then
        echo "# LCOV output is missing: $needle"
        echo "$lcov_text"
        exit 1
    fi
done
cov_rel=$($TIMEOUT "$VALK" build "$DIR/bench-and-coverage.valk" --release --test --coverage --run --no-warn -- --coverage-uncovered 2>&1) || {
    echo "# --release --test --coverage --run failed:"
    echo "$cov_rel"
    exit 1
}
for needle in "COVERAGE" "11/14" "3/4" "78.6%" "uncovered: 3, 12-13"; do
    if [[ "$cov_rel" != *"$needle"* ]]; then
        echo "# --release --test --coverage output is missing: $needle"
        echo "$cov_rel"
        exit 1
    fi
done

echo "> --watch rebuilds on file edits and newly created files via fs.Watcher"
watch_dir="$workdir/watch-pkg"
mkdir -p "$watch_dir/src"
cat > "$watch_dir/valk.json" <<'EOF'
{ "namespaces": { "main": "src" } }
EOF
cat > "$watch_dir/src/main.valk" <<'EOF'
fn main() {
    println("watch-v1")
}
EOF
watch_log="$workdir/watch.log"
"$VALK" build "$watch_dir" --watch --run --no-warn -o "$watch_dir/app" > "$watch_log" 2>&1 &
watch_pid=$!
cleanup_watch() {
    kill "$watch_pid" 2>/dev/null || true
    wait "$watch_pid" 2>/dev/null || true
}
# Wait for initial run
watch_ok=0
for _ in $(seq 1 200); do
    if grep -q "watch-v1" "$watch_log" 2>/dev/null; then
        watch_ok=1
        break
    fi
    sleep 0.05
done
if [ "$watch_ok" -ne 1 ]; then
    cleanup_watch
    echo "# --watch did not complete initial build/run:"
    cat "$watch_log"
    exit 1
fi
# Edit existing file
cat > "$watch_dir/src/main.valk" <<'EOF'
fn main() {
    println("watch-v2")
}
EOF
watch_ok=0
for _ in $(seq 1 200); do
    if grep -q "watch-v2" "$watch_log" 2>/dev/null; then
        watch_ok=1
        break
    fi
    sleep 0.05
done
if [ "$watch_ok" -ne 1 ]; then
    cleanup_watch
    echo "# --watch did not rebuild after file edit:"
    cat "$watch_log"
    exit 1
fi
# Truncate then write (simulates split O_TRUNC + write during a rebuild)
: > "$watch_dir/src/main.valk"
sleep 0.15
cat > "$watch_dir/src/main.valk" <<'EOF'
fn main() {
    println("watch-v3")
}
EOF
watch_ok=0
for _ in $(seq 1 200); do
    if grep -q "watch-v3" "$watch_log" 2>/dev/null; then
        watch_ok=1
        break
    fi
    sleep 0.05
done
if [ "$watch_ok" -ne 1 ]; then
    cleanup_watch
    echo "# --watch did not recover after truncate-then-write:"
    cat "$watch_log"
    exit 1
fi
# Add a new .valk file in the watched namespace directory
cat > "$watch_dir/src/extra.valk" <<'EOF'
fn watch_helper() int {
    return 7
}
EOF
watch_ok=0
for _ in $(seq 1 200); do
    if grep -q "New file:" "$watch_log" 2>/dev/null && grep -q "extra.valk" "$watch_log" 2>/dev/null; then
        watch_ok=1
        break
    fi
    sleep 0.05
done
cleanup_watch
if [ "$watch_ok" -ne 1 ]; then
    echo "# --watch did not detect newly created .valk file:"
    cat "$watch_log"
    exit 1
fi

echo "> Build fingerprint cache skips unchanged rebuilds and invalidates on edits, missing outputs, or --clean"
fp_dir="$workdir/fp-cache"
mkdir -p "$fp_dir"
fp_src="$fp_dir/main.valk"
fp_out="$fp_dir/app"
cat > "$fp_src" <<'EOF'
fn main() {
    println("fp-v1")
}
EOF
fp_build1=$("$VALK" build "$fp_src" --no-warn -vvv -o "$fp_out" 2>&1) || { echo "$fp_build1"; exit 1; }
if [ "$($TIMEOUT "$fp_out$EXE_SUFFIX")" != "fp-v1" ]; then
    echo "# Fingerprint build 1 produced wrong output"
    exit 1
fi
fp_build2=$("$VALK" build "$fp_src" --no-warn -vvv -o "$fp_out" 2>&1) || { echo "$fp_build2"; exit 1; }
if ! printf '%s\n' "$fp_build2" | grep -q "Build fingerprint cache hit"; then
    echo "# Unchanged rebuild did not hit the build fingerprint cache:"
    echo "$fp_build2"
    exit 1
fi
if [ "$($TIMEOUT "$fp_out$EXE_SUFFIX")" != "fp-v1" ]; then
    echo "# Fingerprint cached binary produced wrong output"
    exit 1
fi
# Edit source with identical byte length (defeats coarse-clock checks via content hash)
cat > "$fp_src" <<'EOF'
fn main() {
    println("fp-v2")
}
EOF
fp_build3=$("$VALK" build "$fp_src" --no-warn -vvv -o "$fp_out" 2>&1) || { echo "$fp_build3"; exit 1; }
if printf '%s\n' "$fp_build3" | grep -q "Build fingerprint cache hit"; then
    echo "# Edited source unexpectedly hit the build fingerprint cache"
    exit 1
fi
if [ "$($TIMEOUT "$fp_out$EXE_SUFFIX")" != "fp-v2" ]; then
    echo "# Rebuild after edit produced wrong output"
    exit 1
fi
# Deleting the output binary must invalidate the fingerprint cache
rm -f "$fp_out" "$fp_out$EXE_SUFFIX"
fp_build4=$("$VALK" build "$fp_src" --no-warn -vvv -o "$fp_out" 2>&1) || { echo "$fp_build4"; exit 1; }
if printf '%s\n' "$fp_build4" | grep -q "Build fingerprint cache hit" || [ ! -x "$fp_out$EXE_SUFFIX" ]; then
    echo "# Missing output did not trigger rebuild"
    exit 1
fi
# --clean must bypass the fingerprint cache
fp_build5=$("$VALK" build "$fp_src" --no-warn -c -vvv -o "$fp_out" 2>&1) || { echo "$fp_build5"; exit 1; }
if printf '%s\n' "$fp_build5" | grep -q "Build fingerprint cache hit"; then
    echo "# Clean build unexpectedly hit the build fingerprint cache"
    exit 1
fi

echo "> Sharded --release-fast build links interfaces, generics, and shard-local globals, while --release enables whole-program LTO"
rs_dir="$workdir/release-shard"
mkdir -p "$rs_dir"
rs_out="$rs_dir/app"
cat > "$rs_dir/worker.valk" <<'EOF'
global local_bias: int (7)

fn helper_step(x: int) int {
    return x + local_bias
}

class Adder is Job {
    base: int
    fn run(v: int) int {
        let arr = Array[int]{ this.base, v }
        arr.sort()
        return helper_step(arr[0] + arr[1])
    }
}
EOF
cat > "$rs_dir/main.valk" <<'EOF'
use valk.json
use valk.regex

interface Job {
    fn run(v: int) int;
    fn run_twice(v: int) int {
        return this.run(v) + this.run(v + 1)
    }
}

fn make_job() Job {
    return Adder { base: 10 }
}

fn main() {
    let doc = json.decode("{\"n\": 5}") ! panic("bad json")
    let re = regex.Regex.new("[0-9]+") ! panic("bad regex")
    let replaced = re.replace_with("v42", fn(m: regex.Match) String {
        return "[" + (m.get(0) ?? "") + "]"
    })
    let job = make_job()
    let total = job.run_twice(doc.get("n").int)
    println(replaced + ":" + total)
}
EOF
rs_build=$("$VALK" build "$rs_dir/main.valk" "$rs_dir/worker.valk" --release-fast --no-warn -c -vvv -o "$rs_out" 2>&1) || { echo "$rs_build"; exit 1; }
rs_run=$($TIMEOUT "$rs_out$EXE_SUFFIX") || { echo "# Sharded --release-fast binary failed"; exit 1; }
if [ "$rs_run" != "v[42]:45" ]; then
    echo "# Sharded --release-fast binary printed unexpected output: $rs_run"
    exit 1
fi
if [ "$(uname -s)" = Linux ] && command -v readelf >/dev/null 2>&1; then
    if readelf -S "$rs_out$EXE_SUFFIX" | grep -q '\.symtab'; then
        echo "# --release-fast kept the symbol table"
        exit 1
    fi
fi
rs_lto_build=$("$VALK" build "$rs_dir/main.valk" "$rs_dir/worker.valk" --release --no-warn -vvv -o "$rs_out" 2>&1) || { echo "$rs_lto_build"; exit 1; }
if printf '%s\n' "$rs_lto_build" | grep -q "Build fingerprint cache hit"; then
    echo "# Toggling between --release-fast and --release unexpectedly hit the build fingerprint cache"
    echo "$rs_lto_build"
    exit 1
fi
rs_lto_cache=$(cache_dir "$rs_lto_build")
if ls "$rs_lto_cache"/valk-release_s*.o > /dev/null 2>&1; then
    echo "# --release should optimize a single whole-program module without pre-opt sharding"
    ls -la "$rs_lto_cache"
    exit 1
fi
rs_lto_run=$($TIMEOUT "$rs_out$EXE_SUFFIX") || { echo "# LTO --release binary failed"; exit 1; }
if [ "$rs_lto_run" != "v[42]:45" ]; then
    echo "# LTO --release binary printed unexpected output: $rs_lto_run"
    exit 1
fi
rs_both_build=$("$VALK" build "$rs_dir/main.valk" "$rs_dir/worker.valk" --release --release-fast --no-warn -c -vvv -o "$rs_out" 2>&1) || { echo "$rs_both_build"; exit 1; }
rs_both_run=$($TIMEOUT "$rs_out$EXE_SUFFIX") || { echo "# --release --release-fast binary failed"; exit 1; }
if [ "$rs_both_run" != "v[42]:45" ]; then
    echo "# --release --release-fast binary printed unexpected output: $rs_both_run"
    exit 1
fi

echo "> valk test auto-discovers ./tests, supports -f, and runs tests"
vt_dir="$workdir/valk-test-pkg"
mkdir -p "$vt_dir/src" "$vt_dir/tests"
cat > "$vt_dir/valk.json" <<'EOF'
{ "name": "vtdemo" }
EOF
cat > "$vt_dir/src/math.valk" <<'EOF'
+ fn add(a: int, b: int) int { return a + b }
EOF
cat > "$vt_dir/tests/valk.json" <<'EOF'
{
    "src": ".",
    "dependencies": {
        "vtdemo": { "src": "../" }
    }
}
EOF
cat > "$vt_dir/tests/math_test.valk" <<'EOF'
use vtdemo

test "alpha add" {
    assert(vtdemo.add(2, 3) == 5)
}

test "beta add" {
    assert(vtdemo.add(10, 20) == 30)
}
EOF
vt_help=$("$VALK" test --help 2>&1) || { echo "# valk test --help failed"; exit 1; }
if [[ "$vt_help" != *"Usage: valk test"* ]]; then
    echo "# valk test --help missing usage:"
    echo "$vt_help"
    exit 1
fi
vt_valk="$(cd "$(dirname "$VALK")" && pwd)/$(basename "$VALK")"
vt_all=$(cd "$vt_dir" && $TIMEOUT "$vt_valk" test --no-warn 2>&1) || { echo "# valk test auto-discovery failed:"; echo "$vt_all"; exit 1; }
if [[ "$vt_all" != *"> alpha add"* ]] || [[ "$vt_all" != *"> beta add"* ]] || [[ "$vt_all" != *"Tests: 2"* ]]; then
    echo "# valk test auto-discovery unexpected output:"
    echo "$vt_all"
    exit 1
fi
# Running a second time exercises the build fingerprint cache hit for --run executables
vt_all2=$(cd "$vt_dir" && $TIMEOUT "$vt_valk" test --no-warn 2>&1) || { echo "# valk test cached second run failed:"; echo "$vt_all2"; exit 1; }
if [[ "$vt_all2" != *"Tests: 2"* ]]; then
    echo "# valk test cached second run unexpected output:"
    echo "$vt_all2"
    exit 1
fi
vt_filt=$(cd "$vt_dir" && $TIMEOUT "$vt_valk" test -f "beta" --no-warn 2>&1) || { echo "# valk test -f failed:"; echo "$vt_filt"; exit 1; }
if [[ "$vt_filt" != *"> beta add"* ]] || [[ "$vt_filt" == *"> alpha add"* ]] || [[ "$vt_filt" != *"Tests: 1"* ]]; then
    echo "# valk test -f unexpected output:"
    echo "$vt_filt"
    exit 1
fi

echo "> --error-format json emits structured diagnostics on lint pass, errors, and bad flags"
jf_dir="$workdir/json-fmt"
mkdir -p "$jf_dir"
cat > "$jf_dir/ok.valk" <<'EOF'
fn main() {
    println("ok")
}
EOF
jf_ok=$("$VALK" build "$jf_dir/ok.valk" --lint --error-format json 2>&1) || { echo "# --error-format json lint pass failed:"; echo "$jf_ok"; exit 1; }
if [[ "$jf_ok" != *'"ok":true'* ]] || [[ "$jf_ok" != *'"diagnostics":[]'* ]]; then
    echo "# --error-format json lint pass unexpected output:"
    echo "$jf_ok"
    exit 1
fi
cat > "$jf_dir/bad.valk" <<'EOF'
use valk.time

struct Point {
    x_pos: int
    y_pos: int
}

enum Color { red, green, blue }

union Status { ok, invalid_input }

fn greet(first_name: String) String {
    return first_name
}

fn main() {
    let z = time.utc()
    let _ = time.DateTime.new_in(z, 2026, 1, 1) !!
    let s = "hi"
    let _ = s.startsWith("h")
    let _ = Point { x_pos: 1, y_ps: 2 }
    let _ = Color.gren
    let st = Status.ok
    let _ = st is .invalid_inpt
    let _ = greet(first_nam: "Ada")
}
EOF
jf_err=$("$VALK" build "$jf_dir/bad.valk" --lint --error-format json 2>&1)
jf_rc=$?
if [ "$jf_rc" -eq 0 ]; then
    echo "# --error-format json must fail on bad.valk"
    exit 1
fi
for needle in '"ok":false' '"severity":"error"' "Did you mean 'new_in_zone'?" "Did you mean 'starts_with'?" "Did you mean 'y_pos'?" "Did you mean 'green'?" "Did you mean 'invalid_input'?" "Did you mean 'first_name'?"; do
    if [[ "$jf_err" != *"$needle"* ]]; then
        echo "# --error-format json / Did-you-mean output is missing: $needle"
        echo "$jf_err"
        exit 1
    fi
done
jf_badflag=$("$VALK" build "$jf_dir/ok.valk" --error-format json --not-a-real-flag 2>&1)
jf_badrc=$?
if [ "$jf_badrc" -eq 0 ] || [[ "$jf_badflag" != *'"ok":false'* ]] || [[ "$jf_badflag" != *'Unknown build argument'* ]]; then
    echo "# --error-format json bad flag output unexpected:"
    echo "$jf_badflag"
    exit 1
fi

echo "> GDB pretty-printers format Valk String, Array, Map, ByteBuffer, slice, and named union"
if [ "$(uname -s)" = "Linux" ] && command -v gdb > /dev/null 2>&1; then
    dbg_dir="$workdir/debug-pp"
    mkdir -p "$dbg_dir"
    cat > "$dbg_dir/main.valk" <<'EOF'
union ResultVal {
    ok(int)
    err(String)
    empty
}

fn inspect_all(
    s: String,
    arr: Array[int],
    sarr: Array[String],
    m: Map[int],
    buf: ByteBuffer,
    sl: local &[u8],
    u1: ResultVal,
    u2: ResultVal,
    u3: ResultVal
) int {
    return s.length.to(int) + arr.length.to(int) + sarr.length.to(int) + m.length.to(int) + buf.length.to(int) + sl.length.to(int)
}

fn main() {
    let s = "hello valk"
    let arr = Array[int]{ 10, 20, 30 }
    let sarr = Array[String]{ "alpha", "beta" }
    let m = Map[int]{ "one" => 1, "two" => 2 }
    let buf = ByteBuffer.new(16)
    buf.write("buf-text")
    let u1 = ResultVal.ok(42)
    let u2 = ResultVal.err("boom")
    let u3 = ResultVal.empty
    println(inspect_all(s, arr, sarr, m, buf, "raw-slice", u1, u2, u3))
}
EOF
    dbg_bin="$dbg_dir/app"
    dbg_build=$("$VALK" build "$dbg_dir/main.valk" --debug -o "$dbg_bin" 2>&1) || { echo "$dbg_build"; exit 1; }
    gdb_out=$(gdb -batch \
        -ex "source $PWD/tools/debug/valk_gdb.py" \
        -ex "b $dbg_dir/main.valk:18" \
        -ex "run" \
        -ex "p s" \
        -ex "p arr" \
        -ex "p sarr" \
        -ex "p m" \
        -ex "p buf" \
        -ex "p sl" \
        -ex "p u1" \
        -ex "p u2" \
        -ex "p u3" \
        "$dbg_bin" 2>&1)
    for needle in \
        '$1 = "hello valk"' \
        'Array[int](len=3) = {10, 20, 30}' \
        'Array[String](len=2) = {"alpha", "beta"}' \
        'Map[int](len=2) = {["one"] = 1, ["two"] = 2}' \
        'ByteBuffer(len=8, cap=32) = "buf-text"' \
        'local &[u8](len=9) = "raw-slice"' \
        'ResultVal.ok(42)' \
        'ResultVal.err("boom")' \
        'ResultVal.empty'; do
        if [[ "$gdb_out" != *"$needle"* ]]; then
            echo "# GDB pretty-printer output missing: $needle"
            echo "$gdb_out"
            exit 1
        fi
    done
fi

echo "> valk check, valk bench auto-discovery, valk doc valk.<ns>, missing-import hints, and examples check"
chk_dir="$workdir/check-bench-test"
mkdir -p "$chk_dir/src" "$chk_dir/bench"
cat > "$chk_dir/valk.json" <<'EOF'
{
    "name": "chkdemo"
}
EOF
cat > "$chk_dir/src/main.valk" <<'EOF'
fn main() {
    println("ok")
}
EOF
cat > "$chk_dir/bench/add.valk" <<'EOF'
bench "tiny add" (b) {
    let s = 0
    while b.loop() {
        s += 1
    }
}
EOF
valk_abs="$(cd "$(dirname "$VALK")" && pwd)/$(basename "$VALK")"
chk_out=$(cd "$chk_dir" && "$valk_abs" check 2>&1) || { echo "# valk check failed:"; echo "$chk_out"; exit 1; }
if [[ "$chk_out" != *"Lint passed"* ]]; then
    echo "# valk check unexpected output: $chk_out"
    exit 1
fi
chk_json=$(cd "$chk_dir" && "$valk_abs" check --error-format json 2>&1) || { echo "# valk check --error-format json failed:"; echo "$chk_json"; exit 1; }
if [[ "$chk_json" != *'"ok":true'* ]]; then
    echo "# valk check json unexpected output: $chk_json"
    exit 1
fi
bench_help=$("$VALK" bench -h 2>&1) || { echo "# valk bench -h failed:"; echo "$bench_help"; exit 1; }
if [[ "$bench_help" != *"Usage: valk bench"* ]]; then
    echo "# valk bench -h missing usage: $bench_help"
    exit 1
fi
if [ "$(uname -s)" = "Linux" ]; then
    # A release build has no symbol table
    for mode in "" --opt; do
        $TIMEOUT "$VALK" bench "$DIR/bench-and-coverage.valk" $mode --no-warn -o "$workdir/bench-mode" -- --bench-iters 1 > /dev/null 2>&1 || { echo "# valk bench $mode failed"; exit 1; }
        symbols=$(readelf -S "$workdir/bench-mode" | grep -c '\.symtab')
        if { [ -z "$mode" ] && [ "$symbols" != 0 ]; } || { [ -n "$mode" ] && [ "$symbols" = 0 ]; }; then
            echo "# valk bench must build with --release unless told otherwise (mode '$mode')"
            exit 1
        fi
    done
fi
doc_out=$("$VALK" doc valk.json.decode 2>&1) || { echo "# valk doc valk.json.decode failed:"; echo "$doc_out"; exit 1; }
if [[ "$doc_out" != *"fn decode"* ]]; then
    echo "# valk doc valk.json.decode unexpected output: $doc_out"
    exit 1
fi

# Missing-import and qualified/type Did-you-mean CLI hints
hint_dir="$workdir/import-hints"
mkdir -p "$hint_dir"
cat > "$hint_dir/main.valk" <<'EOF'
use valk.time

fn bad_type(t: time.Datetime) {}
fn bad_core(s: Strng) {}

fn bad_body() {
    let _ = json.decode("{}")
    let _ = time.utcc()
}
EOF
hint_out=$("$VALK" check "$hint_dir/main.valk" --error-format json 2>&1)
hint_rc=$?
if [ "$hint_rc" -eq 0 ]; then
    echo "# expected hint test to fail"
    exit 1
fi
for needle in \
    "Did you mean 'DateTime'?" \
    "Did you mean 'String'?" \
    "Did you forget 'use valk.json'?" \
    "Did you mean 'utc'?"; do
    if [[ "$hint_out" != *"$needle"* ]]; then
        echo "# Missing CLI diagnostic hint: $needle"
        echo "$hint_out"
        exit 1
    fi
done

# All top-level examples pass valk check --deny-warnings
for ex in examples/*.valk; do
    ex_out=$("$VALK" check "$ex" --deny-warnings 2>&1) || { echo "# Example failed check: $ex"; echo "$ex_out"; exit 1; }
done

echo "> valk fix applies safe compiler fixes (--dry-run and in-place)"
fix_dir="$workdir/fix-test"
mkdir -p "$fix_dir/src"
printf '{"name":"fixdemo"}\n' > "$fix_dir/valk.json"
cat > "$fix_dir/src/main.valk" <<'EOF'
use valk.time
use json

fn take_bytes(data: &[u8]) uint {
    @unsafe
    return data.length
}

fn main() {
    let _ = json.decode("{}") ! return
    println(take_bytes("hi"))
}
EOF
fix_dry=$(cd "$fix_dir" && "$valk_abs" fix --dry-run 2>&1) || { echo "# valk fix --dry-run failed:"; echo "$fix_dry"; exit 1; }
if [[ "$fix_dry" != *"Would apply"* ]]; then
    echo "# valk fix --dry-run unexpected output: $fix_dry"
    exit 1
fi
if ! grep -q '^use json$' "$fix_dir/src/main.valk"; then
    echo "# valk fix --dry-run modified the file on disk"
    exit 1
fi
fix_out=$(cd "$fix_dir" && "$valk_abs" fix 2>&1) || { echo "# valk fix failed:"; echo "$fix_out"; exit 1; }
if [[ "$fix_out" != *"Applied"* ]]; then
    echo "# valk fix unexpected output: $fix_out"
    exit 1
fi
# After fixing `use json` -> `use valk.json`, run a second pass for body warnings if needed
(cd "$fix_dir" && "$valk_abs" fix >/dev/null 2>&1) || true
fix_check=$(cd "$fix_dir" && "$valk_abs" check --deny-warnings 2>&1) || {
    echo "# File still fails valk check --deny-warnings after valk fix:"
    cat "$fix_dir/src/main.valk"
    echo "$fix_check"
    exit 1
}

echo "> valk fix --watch is rejected"
set +e
fix_watch_out=$(cd "$fix_dir" && "$valk_abs" fix --watch 2>&1)
fix_watch_status=$?
set -e
if [ "$fix_watch_status" -eq 0 ] || [[ "$fix_watch_out" != *"'--fix' cannot be combined with '--watch'"* ]]; then
    echo "# valk fix --watch should fail cleanly:"
    echo "$fix_watch_out"
    exit 1
fi

echo "> valk check --watch re-checks on file edits"
chk_watch_dir="$workdir/check-watch-pkg"
mkdir -p "$chk_watch_dir/src"
printf '{ "namespaces": { "main": "src" } }\n' > "$chk_watch_dir/valk.json"
cat > "$chk_watch_dir/src/main.valk" <<'EOF'
fn main() {
    let x: int = 1
    println("%x")
}
EOF
chk_watch_log="$workdir/check-watch.log"
"$VALK" check "$chk_watch_dir" --watch --no-warn > "$chk_watch_log" 2>&1 &
chk_watch_pid=$!
cleanup_chk_watch() {
    kill "$chk_watch_pid" 2>/dev/null || true
    wait "$chk_watch_pid" 2>/dev/null || true
}
chk_ok=0
for _ in $(seq 1 200); do
    if grep -q "Lint passed" "$chk_watch_log" 2>/dev/null; then
        chk_ok=1
        break
    fi
    sleep 0.05
done
if [ "$chk_ok" -ne 1 ]; then
    cleanup_chk_watch
    echo "# valk check --watch did not complete initial check:"
    cat "$chk_watch_log" 2>/dev/null || true
    exit 1
fi
sleep 0.15
cat > "$chk_watch_dir/src/main.valk" <<'EOF'
fn main() {
    let x: int = "not-an-int"
    println("%x")
}
EOF
chk_err_ok=0
for _ in $(seq 1 200); do
    if grep -q "Files changed - recheck" "$chk_watch_log" 2>/dev/null && grep -q "not-an-int\|Cannot\|incompatible\|String" "$chk_watch_log" 2>/dev/null; then
        chk_err_ok=1
        break
    fi
    sleep 0.05
done
if [ "$chk_err_ok" -ne 1 ]; then
    cleanup_chk_watch
    echo "# valk check --watch did not report error after edit:"
    cat "$chk_watch_log" 2>/dev/null || true
    exit 1
fi
sleep 0.15
cat > "$chk_watch_dir/src/main.valk" <<'EOF'
fn main() {
    let x: int = 2
    println("%x")
}
EOF
chk_recover_ok=0
for _ in $(seq 1 200); do
    if [ "$(grep -c "Lint passed" "$chk_watch_log" 2>/dev/null || echo 0)" -ge 2 ]; then
        chk_recover_ok=1
        break
    fi
    sleep 0.05
done
cleanup_chk_watch
if [ "$chk_recover_ok" -ne 1 ]; then
    echo "# valk check --watch did not recover after fixing edit:"
    cat "$chk_watch_log" 2>/dev/null || true
    exit 1
fi

echo "> Deprecated syntax (?!, !?, is_a) warns on --lint and is silenced by --no-warn-deprecated"
depr_src="$workdir/deprecated-syntax.valk"
cat > "$depr_src" <<'EOF'
union E { err }
interface I { fn id() int; }
class C is I { fn id() int { return 1 } }
fn fallible() int !E { return 1 }
fn use_old(opt: ?int, iface: I) int {
    let a = opt ?! return 0
    let b = fallible() !? 0
    return (iface is_a C) ? a + b : 0
}
fn main() {
    let c: I = C {}
    println("%{use_old(1, c)}")
}
EOF
depr_out=$("$VALK" build "$depr_src" --lint 2>&1) || {
    echo "# deprecated syntax lint failed:"
    echo "$depr_out"
    exit 1
}
for expected_warn in "'?!' is deprecated: use '??' instead" "'!?' is deprecated: use '!' instead" "'is_a' is deprecated: use 'is' instead"; do
    if ! printf '%s\n' "$depr_out" | grep -qF "$expected_warn"; then
        echo "# Missing deprecation warning: $expected_warn"
        echo "$depr_out"
        exit 1
    fi
done
depr_quiet=$("$VALK" build "$depr_src" --lint --no-warn-deprecated 2>&1) || {
    echo "# --no-warn-deprecated lint failed:"
    echo "$depr_quiet"
    exit 1
}
depr_quiet=$(printf '%s' "$depr_quiet" | tr -d '\r')
if [ "$depr_quiet" != "> Lint passed" ]; then
    echo "# --no-warn-deprecated did not silence syntax deprecations:"
    echo "$depr_quiet"
    exit 1
fi

echo "> valk fix rewrites deprecated ?!, !?, and is_a in place"
"$VALK" fix "$depr_src" >/dev/null 2>&1 || {
    echo "# valk fix failed on deprecated syntax"
    exit 1
}
depr_fixed=$("$VALK" build "$depr_src" --lint 2>&1) || {
    echo "# lint after valk fix failed:"
    echo "$depr_fixed"
    exit 1
}
depr_fixed=$(printf '%s' "$depr_fixed" | tr -d '\r')
if [ "$depr_fixed" != "> Lint passed" ]; then
    echo "# valk fix did not eliminate deprecated syntax warnings:"
    echo "$depr_fixed"
    exit 1
fi

echo "> Bare @unsafe directive warns on --lint and is silenced by --no-warn-deprecated"
bare_unsafe_src="$workdir/bare-unsafe.valk"
cat > "$bare_unsafe_src" <<'EOF'
fn read0(p: *[u8]) u8 {
    @unsafe
    return p[0]
}
fn main() {
    let a: [u8 x 1] = .{ 7 }
    println("%{read0(@ref(a).@cast(*[u8]))}")
}
EOF
bare_unsafe_out=$("$VALK" build "$bare_unsafe_src" --lint 2>&1) || {
    echo "# bare @unsafe lint failed:"
    echo "$bare_unsafe_out"
    exit 1
}
if ! printf '%s\n' "$bare_unsafe_out" | grep -qF "Bare '@unsafe' is deprecated: use '@unsafe { ... }' or '@unsafe : ...'"; then
    echo "# Missing bare @unsafe deprecation warning:"
    echo "$bare_unsafe_out"
    exit 1
fi
bare_unsafe_quiet=$("$VALK" build "$bare_unsafe_src" --lint --no-warn-deprecated 2>&1) || {
    echo "# bare @unsafe --no-warn-deprecated failed:"
    echo "$bare_unsafe_quiet"
    exit 1
}
bare_unsafe_quiet=$(printf '%s' "$bare_unsafe_quiet" | tr -d '\r')
if [ "$bare_unsafe_quiet" != "> Lint passed" ]; then
    echo "# --no-warn-deprecated did not silence bare @unsafe:"
    echo "$bare_unsafe_quiet"
    exit 1
fi

echo "> Profile flag validation and end-to-end --prof-gen / --prof-opt"
prof_dir="$workdir/prof"
mkdir -p "$prof_dir"
prof_src="$prof_dir/main.valk"
cat > "$prof_src" <<'EOF'
fn work(n: int) int {
    let sum = 0
    let i = 0
    while i < n {
        if i % 100 == 0 {
            sum += 3
        } else {
            sum += 1
        }
        i++
    }
    return sum
}
fn main() {
    println(work(10000))
}
EOF

prof_err=$("$VALK" build "$prof_src" --prof-gen --prof-opt "$prof_dir/missing.profdata" -o "$prof_dir/out$EXE_SUFFIX" 2>&1) && {
    echo "# --prof-gen and --prof-opt together must fail"
    exit 1
}
if [[ "$prof_err" != *"'--prof-gen' and '--prof-opt' cannot be combined"* ]]; then
    echo "# Unexpected error for combined --prof-gen/--prof-opt:"
    echo "$prof_err"
    exit 1
fi

prof_missing=$("$VALK" build "$prof_src" --prof-opt "$prof_dir/missing.profdata" -o "$prof_dir/out$EXE_SUFFIX" 2>&1) && {
    echo "# --prof-opt with missing file must fail"
    exit 1
}
if [[ "$prof_missing" != *"'--prof-opt' file not found"* ]]; then
    echo "# Unexpected error for missing --prof-opt file:"
    echo "$prof_missing"
    exit 1
fi

prof_wasm=$("$VALK" build "$prof_src" --target wasm-wasm64 --prof-gen -o "$prof_dir/out.wasm" 2>&1) && {
    echo "# --prof-gen on wasm-wasm64 must fail"
    exit 1
}
if [[ "$prof_wasm" != *"not supported for WebAssembly targets"* ]]; then
    echo "# Unexpected error for wasm --prof-gen:"
    echo "$prof_wasm"
    exit 1
fi

if command -v llvm-profdata >/dev/null 2>&1 && command -v clang >/dev/null 2>&1; then
    prof_gen_exe="$prof_dir/prof-gen$EXE_SUFFIX"
    prof_opt_exe="$prof_dir/prof-opt$EXE_SUFFIX"
    prof_gen_out=$("$VALK" build "$prof_src" --release --prof-gen -o "$prof_gen_exe" 2>&1) || {
        echo "# --prof-gen build failed"
        echo "$prof_gen_out"
        exit 1
    }
    prof_gen_out=$(LLVM_PROFILE_FILE="$prof_dir/app.profraw" "$prof_gen_exe" 2>&1)
    if [ "$prof_gen_out" != "10200" ] || [ ! -s "$prof_dir/app.profraw" ]; then
        echo "# --prof-gen binary did not run or did not emit .profraw (got: $prof_gen_out)"
        exit 1
    fi
    prof_merge_out=$(llvm-profdata merge -output="$prof_dir/app.profdata" "$prof_dir/app.profraw" 2>&1) || {
        echo "# llvm-profdata merge failed"
        echo "$prof_merge_out"
        exit 1
    }
    prof_opt_build_out=$("$VALK" build "$prof_src" --release --prof-opt "$prof_dir/app.profdata" -o "$prof_opt_exe" 2>&1) || {
        echo "# --prof-opt build failed"
        echo "$prof_opt_build_out"
        exit 1
    }
    prof_opt_out=$("$prof_opt_exe" 2>&1)
    if [ "$prof_opt_out" != "10200" ]; then
        echo "# --prof-opt binary returned wrong output: $prof_opt_out"
        exit 1
    fi
fi

echo "> Deprecated _next iterator hook warns on --lint and is silenced by --no-warn-deprecated"
depr_next_src="$workdir/deprecated-next.valk"
cat > "$depr_next_src" <<'EOF'
class OldSeq {
    len: uint

    fn _next(index: uint) uint !IterError {
        if index >= this.len : throw .end
        return index
    }
}
fn main() {
    let sum: uint = 0
    each OldSeq { len: 4 } as n : sum += n
    println("%sum")
}
EOF
depr_next_out=$("$VALK" build "$depr_next_src" --lint 2>&1) || {
    echo "# deprecated _next lint failed:"
    echo "$depr_next_out"
    exit 1
}
if ! printf '%s\n' "$depr_next_out" | grep -qF "'_next' is deprecated: use '_each_next' instead"; then
    echo "# Missing deprecation warning for _next:"
    echo "$depr_next_out"
    exit 1
fi
depr_next_quiet=$("$VALK" build "$depr_next_src" --lint --no-warn-deprecated 2>&1) || {
    echo "# deprecated _next --no-warn-deprecated failed:"
    echo "$depr_next_quiet"
    exit 1
}
depr_next_quiet=$(printf '%s' "$depr_next_quiet" | tr -d '\r')
if [ "$depr_next_quiet" != "> Lint passed" ]; then
    echo "# --no-warn-deprecated did not silence _next deprecation:"
    echo "$depr_next_quiet"
    exit 1
fi

echo "> valk fix rewrites deprecated _next to _each_next in place"
"$VALK" fix "$depr_next_src" >/dev/null 2>&1 || {
    echo "# valk fix failed on deprecated _next"
    exit 1
}
depr_next_fixed=$("$VALK" build "$depr_next_src" --lint 2>&1) || {
    echo "# lint after valk fix on _next failed:"
    echo "$depr_next_fixed"
    exit 1
}
depr_next_fixed=$(printf '%s' "$depr_next_fixed" | tr -d '\r')
if [ "$depr_next_fixed" != "> Lint passed" ]; then
    echo "# valk fix did not eliminate _next deprecation warning:"
    echo "$depr_next_fixed"
    exit 1
fi

echo "> Deprecated gc_free and \$offset warn on --lint, silence with --no-warn-deprecated, and valk fix rewrites them"
depr_hook_src="$workdir/deprecated-hooks.valk"
cat > "$depr_hook_src" <<'EOF'
class Res {
    p: ptr

    fn gc_free() {
        let _ = this.p.$offset(8)
    }
}
fn main() {
    let _ = Res { p: 0.@cast(ptr) }
}
EOF
depr_hook_out=$("$VALK" build "$depr_hook_src" --lint 2>&1) || {
    echo "# deprecated gc_free/\$offset lint failed:"
    echo "$depr_hook_out"
    exit 1
}
for expected_warn in "'gc_free' is deprecated: use '_on_free' instead" "'\$offset' is deprecated: use '@offset' instead"; do
    if ! printf '%s\n' "$depr_hook_out" | grep -qF "$expected_warn"; then
        echo "# Missing deprecation warning: $expected_warn"
        echo "$depr_hook_out"
        exit 1
    fi
done
depr_hook_quiet=$("$VALK" build "$depr_hook_src" --lint --no-warn-deprecated 2>&1) || {
    echo "# deprecated gc_free/\$offset --no-warn-deprecated failed:"
    echo "$depr_hook_quiet"
    exit 1
}
depr_hook_quiet=$(printf '%s' "$depr_hook_quiet" | tr -d '\r')
if [ "$depr_hook_quiet" != "> Lint passed" ]; then
    echo "# --no-warn-deprecated did not silence gc_free/\$offset deprecations:"
    echo "$depr_hook_quiet"
    exit 1
fi
"$VALK" fix "$depr_hook_src" >/dev/null 2>&1 || {
    echo "# valk fix failed on deprecated gc_free/\$offset"
    exit 1
}
depr_hook_fixed=$("$VALK" build "$depr_hook_src" --lint 2>&1) || {
    echo "# lint after valk fix on gc_free/\$offset failed:"
    echo "$depr_hook_fixed"
    exit 1
}
depr_hook_fixed=$(printf '%s' "$depr_hook_fixed" | tr -d '\r')
if [ "$depr_hook_fixed" != "> Lint passed" ]; then
    echo "# valk fix did not eliminate gc_free/\$offset deprecation warnings:"
    echo "$depr_hook_fixed"
    exit 1
fi

echo "> Removed legacy spellings (.\$to, @shared_unsafe, \$noNewProperties) are rejected and \$no_new_properties works"
bad_to_src="$workdir/bad-dollar-to.valk"
cat > "$bad_to_src" <<'EOF'
fn main() { let _ = 5.$to(String) }
EOF
if "$VALK" build "$bad_to_src" --lint >/dev/null 2>&1; then
    echo "# Expected .\$to to be rejected"
    exit 1
fi
bad_su_src="$workdir/bad-shared-unsafe.valk"
cat > "$bad_su_src" <<'EOF'
class C { fn m() @shared_unsafe {} }
fn main() { C{}.m() }
EOF
if "$VALK" build "$bad_su_src" --lint >/dev/null 2>&1; then
    echo "# Expected @shared_unsafe to be rejected"
    exit 1
fi
nnp_src="$workdir/no-new-props.valk"
cat > "$nnp_src" <<'EOF'
class Sealed $no_new_properties { x: int (1) }
extend Sealed { y: int (2) }
fn main() { let _ = Sealed {} }
EOF
if "$VALK" build "$nnp_src" --lint >/dev/null 2>&1; then
    echo "# Expected \$no_new_properties to reject extended property"
    exit 1
fi

echo "> valk fix fixes local path dependencies (e.g. tests -> ../src generics) and vendor deprecations are silenced"
ext_dir="$workdir/ext-fix-and-vendor"
mkdir -p "$ext_dir/lib/src" "$ext_dir/lib/tests" "$ext_dir/lib/vendor/github-example-olddep/0.1.0/src"
cat > "$ext_dir/lib/valk.json" <<'EOF'
{
    "dependencies": {
        "olddep": { "src": "github.com/example/olddep", "version": "0.1.0" }
    }
}
EOF
cat > "$ext_dir/lib/vendor/github-example-olddep/0.1.0/valk.json" <<'EOF'
{}
EOF
cat > "$ext_dir/lib/vendor/github-example-olddep/0.1.0/src/olddep.valk" <<'EOF'
+ fn legacy(opt: ?int) int {
    let v = opt ?! return 0
    return v
}
EOF
cat > "$ext_dir/lib/src/mylib.valk" <<'EOF'
use olddep
+ fn unwrap_or[T](opt: ?T, fallback: T) T {
    let v = opt ?! return fallback
    return v
}
+ fn call_vendor() int {
    return olddep.legacy(5)
}
EOF
cat > "$ext_dir/lib/tests/valk.json" <<'EOF'
{
    "src": ".",
    "dependencies": {
        "mylib": { "src": ".." }
    }
}
EOF
cat > "$ext_dir/lib/tests/main.valk" <<'EOF'
use mylib
test "local generic fix and vendor silence" {
    assert(mylib.unwrap_or[int](null, 7) == 7)
    assert(mylib.call_vendor() == 5)
}
EOF
ext_fix_out=$("$VALK" build "$ext_dir/lib/tests" --test --lint --fix 2>&1) || {
    echo "# valk --fix on tests failed"
    echo "$ext_fix_out"
    exit 1
}
ext_lint=$("$VALK" build "$ext_dir/lib/tests" --test --lint --deny-warnings 2>&1) || {
    echo "# Expected tests --lint --deny-warnings to pass after fixing local generic and silencing vendor:"
    echo "$ext_lint"
    exit 1
}
if ! grep -qF "?? return fallback" "$ext_dir/lib/src/mylib.valk"; then
    echo "# Expected valk --fix on tests to rewrite local dependency src/mylib.valk"
    cat "$ext_dir/lib/src/mylib.valk"
    exit 1
fi
if ! grep -qF "?! return 0" "$ext_dir/lib/vendor/github-example-olddep/0.1.0/src/olddep.valk"; then
    echo "# Expected vendor/ dependency to remain unmodified by valk --fix"
    exit 1
fi

echo "> Deprecated atomic T warns on --lint, silences with --no-warn-deprecated, and valk fix rewrites it to imut T"
atomic_depr_dir="$workdir/atomic-depr"
mkdir -p "$atomic_depr_dir"
cat > "$atomic_depr_dir/main.valk" <<'EOF'
class Cfg {
    + threads: uint (4)
}
fn read_threads(c: atomic Cfg) uint {
    return c.threads
}
fn main() {
    let c: atomic Cfg = Cfg {}
    let _ = read_threads(c)
}
EOF
atomic_warn_out=$("$VALK" check "$atomic_depr_dir/main.valk" 2>&1) || {
    echo "# Expected deprecated atomic T check to succeed with warnings"
    echo "$atomic_warn_out"
    exit 1
}
if [[ "$atomic_warn_out" != *"'atomic' is deprecated: use 'imut' instead"* ]]; then
    echo "# Expected deprecation warning for atomic T:"
    echo "$atomic_warn_out"
    exit 1
fi
atomic_silent_out=$("$VALK" check "$atomic_depr_dir/main.valk" --no-warn-deprecated --deny-warnings 2>&1) || {
    echo "# Expected --no-warn-deprecated to silence atomic T warning:"
    echo "$atomic_silent_out"
    exit 1
}
atomic_fix_out=$("$VALK" fix "$atomic_depr_dir/main.valk" 2>&1) || {
    echo "# valk fix failed on atomic T:"
    echo "$atomic_fix_out"
    exit 1
}
if ! grep -qF "c: imut Cfg" "$atomic_depr_dir/main.valk" || ! grep -qF "let c: imut Cfg" "$atomic_depr_dir/main.valk"; then
    echo "# Expected valk fix to rewrite atomic T to imut T:"
    cat "$atomic_depr_dir/main.valk"
    exit 1
fi
atomic_clean_out=$("$VALK" check "$atomic_depr_dir/main.valk" --deny-warnings 2>&1) || {
    echo "# Expected rewritten imut T file to pass --deny-warnings:"
    echo "$atomic_clean_out"
    exit 1
}

echo "> alloc-write-string and unused-function lint warnings"
lint_alloc_dir="$workdir/lint-alloc-unused"
mkdir -p "$lint_alloc_dir"
cat > "$lint_alloc_dir/main.valk" <<'EOF'
- fn dead_private_helper() int { return 42 }
- fn live_private_helper() int { return 7 }

fn main() {
    let b = ByteBuffer.new(64)
    let n: uint = 123
    let i: int = -5
    let f: f64 = 1.5
    let s = "abcdef"
    let b2 = ByteBuffer.new(16)
    b2.write_string("hi")
    b.write_string(n.to_string())
    b.write_string(i.to_string())
    b.write_string(f.to_string())
    b.write_string(s.range(1, 3))
    b.write_string(b2.to_string())
    b.write_string(b2.into_string())
    println(live_private_helper())
}
EOF
lint_alloc_out=$("$VALK" check "$lint_alloc_dir/main.valk" 2>&1) || {
    echo "# Expected lint-alloc-unused check to succeed with warnings"
    echo "$lint_alloc_out"
    exit 1
}
for expected in \
    "use 'write_uint_ascii(...)'" \
    "use 'write_int_ascii(...)'" \
    "use 'write_f64_ascii_shortest(...)'" \
    "use 'write(str.view(...))'" \
    "pass the ByteBuffer directly to 'write(...)'" \
    "Private function 'dead_private_helper' is never used"; do
    if [[ "$lint_alloc_out" != *"$expected"* ]]; then
        echo "# Missing expected lint warning: $expected"
        echo "$lint_alloc_out"
        exit 1
    fi
done
if [[ "$lint_alloc_out" == *"live_private_helper"* ]]; then
    echo "# Unexpected unused-function warning for live_private_helper:"
    echo "$lint_alloc_out"
    exit 1
fi

echo "# CLI tests passed"
echo "# Test count: 115"
