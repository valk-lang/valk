#!/bin/bash

set -u

VALK="${VALK:-./valk}"

if command -v timeout >/dev/null 2>&1 && timeout --version 2>/dev/null | grep -q 'GNU coreutils'; then
    TIMEOUT="timeout 60"
elif command -v gtimeout >/dev/null 2>&1; then
    TIMEOUT="gtimeout 60"
else
    TIMEOUT=""
fi
DIR="$(cd "$(dirname "$0")" && pwd)"
case "$(uname -s)" in
    MINGW*|MSYS*) DIR="$(cd "$(dirname "$0")" && pwd -W)" ;;
esac
failed=0
count=0

normalize_paths() {
    tr '\\' '/'
}

echo ""
echo "# Test LSP"

workdir=$(mktemp -d)
case "$(uname -s)" in
    MINGW*|MSYS*) workdir=$(cygpath -m "$workdir") ;;
esac
trap 'rm -rf "$workdir"' EXIT

if [ ! -x "$VALK" ] && [ ! -f "$VALK" ]; then
    echo "Error: compiler not found: $VALK"
    exit 1
fi

frame() {
    local LC_ALL=C
    printf 'Content-Length: %d\r\n\r\n%s' "${#1}" "$1"
}

init='{"jsonrpc":"2.0","id":1,"method":"initialize","params":{}}'
init_live='{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"initializationOptions":{"diagnosticsMode":"change"}}}'

# request <method> <file> <line> <character>   (line/character are 0-based)
request() {
    printf '{"jsonrpc":"2.0","id":2,"method":"%s","params":{"textDocument":{"uri":"file://%s"},"position":{"line":%s,"character":%s}}}' \
        "$1" "$DIR/$2" "$3" "$4"
}

notify_save() {
    printf '{"jsonrpc":"2.0","method":"textDocument/didSave","params":{"textDocument":{"uri":"file://%s"}}}' "$DIR/$1"
}

# notify_change <file> <JSON contentChanges array>
notify_change() {
    printf '{"jsonrpc":"2.0","method":"textDocument/didChange","params":{"textDocument":{"uri":"file://%s"},"contentChanges":%s}}' \
        "$DIR/$1" "$2"
}

notify_config() {
    printf '{"jsonrpc":"2.0","method":"workspace/didChangeConfiguration","params":{"settings":{"valk":{"diagnosticsMode":"%s"}}}}' "$1"
}

# request_doc <method> <file>   — a whole-document request, no position
request_doc() {
    printf '{"jsonrpc":"2.0","id":2,"method":"%s","params":{"textDocument":{"uri":"file://%s"}}}' \
        "$1" "$DIR/$2"
}

json_escape() {
    sed -e 's/\\/\\\\/g' -e 's/"/\\"/g' -e 's/\t/\\t/g' -e 's/\r//g' | awk '{printf "%s\\n", $0}'
}

notify_open() {
    local text
    if [ -n "${2:-}" ]; then
        text=$(sed "$2" "$DIR/$1" | json_escape)
    else
        text=$(json_escape < "$DIR/$1")
    fi
    printf '{"jsonrpc":"2.0","method":"textDocument/didOpen","params":{"textDocument":{"uri":"file://%s","text":"%s"}}}' \
        "$DIR/$1" "$text"
}

notify_open_path() {
    local text
    text=$(json_escape < "$1")
    printf '{"jsonrpc":"2.0","method":"textDocument/didOpen","params":{"textDocument":{"uri":"file://%s","text":"%s"}}}' \
        "$1" "$text"
}

# check_with_init <name> <expected-substring> <initialize-body> <request-body>...
check_with_init() {
    local name="$1"; shift
    local want="$1"; shift
    local initialize="$1"; shift
    count=$((count + 1))
    echo "> $name"

    local stream
    stream=$(frame "$initialize")
    local body
    for body in "$@"; do
        stream="$stream$(frame "$body")"
    done

    local out
    out=$(printf '%s' "$stream" | "$VALK" lsp run 2>&1)

    case "$out" in
        *"$want"*) ;;
        *)
            echo "# Wrong LSP reply"
            echo "- Case: $name"
            echo "- Expected to contain: $want"
            echo "- Actual output:"
            echo "$out"
            failed=1
            ;;
    esac
}


# check <name> <expected-substring> <request-body>...
check() {
    local name="$1"; shift
    local want="$1"; shift
    check_with_init "$name" "$want" "$init" "$@"
}


# check_absent_with_init <name> <unexpected-substring> <initialize-body> <body>...
check_absent_with_init() {
    local name="$1"; shift
    local unwanted="$1"; shift
    local initialize="$1"; shift
    count=$((count + 1))
    echo "> $name"

    local stream
    stream=$(frame "$initialize")
    local body
    for body in "$@"; do
        stream="$stream$(frame "$body")"
    done

    local out
    out=$(printf '%s' "$stream" | "$VALK" lsp run 2>&1)
    case "$out" in
        *"$unwanted"*)
            echo "# Unexpected LSP reply"
            echo "- Case: $name"
            echo "- Should not contain: $unwanted"
            echo "- Actual output:"
            echo "$out"
            failed=1
            ;;
    esac
}

check_absent() {
    local name="$1"; shift
    local unwanted="$1"; shift
    check_absent_with_init "$name" "$unwanted" "$init" "$@"
}

# Capabilities are what tells an editor which requests to send at all.
check "initialize advertises providers" '"definitionProvider":true'
check "initialize advertises the outline" '"documentSymbolProvider":true'
check "initialize advertises incremental text sync" '"change":2'
check "initialize advertises save notifications" '"save":true'

# An identifier that does not exist is reported on the line and columns it spans
check "diagnostics on save" '"message":"Unknown identifier: nope_xyz"' \
    "$(notify_save diag.valk)"

# `#if TEST` code is visible to the editor, so tests calling test-only helpers check clean
check_absent "test-only helpers resolve in the editor" 'Unknown identifier: guarded_helper' \
    "$(notify_save test-guard.valk)"
check "test-only helpers resolve but real errors remain" '"message":"Unknown identifier: nope_guard_xyz"' \
    "$(notify_save test-guard.valk)"

check_absent "compile-time print stays out of LSP stdout" 'LSP_PRINT_MUST_NOT_ESCAPE' \
    "$(notify_save print.valk)"

check_with_init "initialization options enable live diagnostics" '"message":"Unknown identifier: buffer_only_xyz"' "$init_live" \
    "$(notify_change diag.valk '[{"range":{"start":{"line":2,"character":12},"end":{"line":2,"character":16}},"text":"buffer"},{"range":{"start":{"line":2,"character":19},"end":{"line":2,"character":22}},"text":"only_xyz"}]')"

check "workspace configuration enables live diagnostics" '"message":"Unknown identifier: configured_xyz"' \
    "$(notify_config change)" \
    "$(notify_change diag.valk '[{"range":{"start":{"line":2,"character":12},"end":{"line":2,"character":20}},"text":"configured_xyz"}]')"

check_absent "live diagnostics are disabled by default" '"message":"Unknown identifier: default_xyz"' \
    "$(notify_change diag.valk '[{"range":{"start":{"line":2,"character":12},"end":{"line":2,"character":20}},"text":"default_xyz"}]')"
check_absent_with_init "workspace configuration can restore save-only diagnostics" '"message":"Unknown identifier: saved_xyz"' "$init_live" \
    "$(notify_config save)" \
    "$(notify_change diag.valk '[{"range":{"start":{"line":2,"character":12},"end":{"line":2,"character":20}},"text":"saved_xyz"}]')"

check "diagnostic ranges use UTF-16 columns" '"start":{"line":2,"character":19}' \
    "$(notify_open diag.valk 's/println(nope_xyz)/println("🐔" + nope_xyz)/')"

# `helper` on line 8 is declared on line 1 (0-based line 0)
check "definition of a function" '"line":0' \
    "$(request textDocument/definition nav.valk 7 14)"

# `total` on line 8 is declared by the `let` on line 6 (0-based line 5, col 4)
check "definition of a local" '"line":5,"character":4' \
    "$(request textDocument/definition nav.valk 7 21)"

check "definition inside a test body" '"line":0' \
    "$(request textDocument/definition test-body.valk 6 17)"

# `double` on line 10 is declared on line 15 (0-based line 14)
check "definition of a method inside a test body" '"line":14' \
    "$(request textDocument/definition test-body.valk 9 33)"

# Cursor inside helper's argument list: the second argument is active
check "signature help" '"label":"fn(count: uint, label: String) String"' \
    "$(request textDocument/signatureHelp nav.valk 7 28)"
check "signature help active parameter" '"activeParameter":1' \
    "$(request textDocument/signatureHelp nav.valk 7 28)"

# `t.` is not valid syntax; completion is expected to answer anyway
check "member completion after a dot" '"label":"describe"' \
    "$(request textDocument/completion member.valk 13 6)"
check "member completion includes properties" '"label":"name"' \
    "$(request textDocument/completion member.valk 13 6)"
check "member completion tags a deprecated method" '"label":"legacy","tags":[1]' \
    "$(request textDocument/completion member.valk 13 6)"

# `?.` chains through a value that may be null: its members complete, resolve and hover
check "member completion after '?.'" '"label":"describe"' \
    "$(request textDocument/completion optional.valk 18 7)"
check "definition of a method called through '?.'" '"line":2' \
    "$(request textDocument/definition optional.valk 13 15)"
check "hover on the value before '?.'" '"value":"```valk\n?Thing\n```"' \
    "$(request textDocument/hover optional.valk 13 11)"

# `fs.` likewise, and private members of another package must not be offered
check "namespace completion" '"label":"cwd"' \
    "$(request textDocument/completion namespace.valk 3 7)"
check "namespace completion includes public file metadata" '"label":"stat"' \
    "$(request textDocument/completion namespace.valk 3 7)"

count=$((count + 1))
echo "> namespace completion hides private members"
stream="$(frame "$init")$(frame "$(request textDocument/completion namespace.valk 3 7)")"
out=$(printf '%s' "$stream" | "$VALK" lsp run 2>&1)
case "$out" in
    *'"label":"write_all"'*)
        echo "# Private function 'fs.write_all' was offered by completion"
        echo "$out"
        failed=1
        ;;
esac

# Scope completion on a resolvable identifier: locals, functions and namespaces
check "scope completion" '"label":"total"' \
    "$(request textDocument/completion nav.valk 7 15)"
check "scope completion inside main" '"label":"greet"' \
    "$(request textDocument/completion unicode.valk 7 14)"
check_absent "scope completion hides main's implicit arguments" '"label":"cli_args"' \
    "$(request textDocument/completion unicode.valk 7 14)"
check_absent "scope completion hides compiler-made names" '"label":"&"' \
    "$(request textDocument/completion unicode.valk 7 14)"

check "diagnostics report every broken function (1/3)" '"message":"Unknown identifier: bad_one_xyz"' \
    "$(notify_save multi-error.valk)"
check "diagnostics report every broken function (2/3)" '"message":"Unknown identifier: bad_two_xyz"' \
    "$(notify_save multi-error.valk)"
check "diagnostics report every broken function (3/3)" "Expected 'uint', got 'String'" \
    "$(notify_save multi-error.valk)"

# A broken statement is skipped: the rest of its function still answers, and each broken
# statement reports its own error without follow-up errors for the names it declared
check "hover before a broken statement" '"value":"```valk\nfn helper(count: uint) String\n```"' \
    "$(request textDocument/hover recover.valk 12 16)"
check "hover after an unfinished statement" '"value":"```valk\nfn helper(count: uint) String\n```"' \
    "$(request textDocument/hover recover.valk 14 16)"
check "hover after a type error" '"value":"```valk\nString\n```"' \
    "$(request textDocument/hover recover.valk 16 26)"
check "definition after broken statements" '"range":{"start":{"line":14' \
    "$(request textDocument/definition recover.valk 16 26)"
check "hover in a nested block after a broken statement" '"value":"```valk\nfn helper(count: uint) String\n```"' \
    "$(request textDocument/hover recover.valk 19 20)"
check "hover after a value still to be written" '"value":"```valk\nfn helper(count: uint) String\n```"' \
    "$(request textDocument/hover recover.valk 23 16)"
check "completion after broken statements" '"label":"describe"' \
    "$(request textDocument/completion recover.valk 24 6)"
check "a broken statement reports its error" "no_such_method_xyz" \
    "$(notify_save recover.valk)"
check "an unfinished statement reports its error" "in call arguments, found: 'other'" \
    "$(notify_save recover.valk)"
check "an unfinished statement in a nested block reports its error" "in call arguments, found: 'deep'" \
    "$(notify_save recover.valk)"
check "a value still to be written is reported at its '='" "Missing a value after '='" \
    "$(notify_save recover.valk)"
check_absent "a broken statement in an error handler is no compiler bug" 'Compiler bug' \
    "$(notify_save recover.valk)"
check "hover after a value missing before a comment" '"value":"```valk\nfn helper(count: uint) String\n```"' \
    "$(request textDocument/hover recover.valk 35 16)"
check_absent "names of a broken let report no unknown identifier" 'Unknown identifier' \
    "$(notify_save recover.valk)"

count=$((count + 1))
echo "> CLI still stops at the first broken statement"
cli_out=$("$VALK" build "$DIR/recover.valk" --no-warn 2>&1)
cli_errors=$(printf '%s\n' "$cli_out" | grep -c '^# Error')
if [ "$cli_errors" -ne 1 ]; then
    echo "# CLI should report exactly one error, got $cli_errors"
    echo "$cli_out"
    failed=1
fi

# One package, two files: errors in one file must not stop the other from being checked
check "a broken sibling file does not hide the checked file's own error" '"message":"Unknown identifier: keep_going_missing_xyz"' \
    "$(notify_save keep-going/src/good.valk)"
check_absent "declarations after a sibling's syntax error still resolve" 'Unknown identifier: Broken' \
    "$(notify_save keep-going/src/good.valk)"
check "the broken sibling reports its syntax error" "Invalid identifier name: '{'" \
    "$(notify_save keep-going/src/good.valk)"
check "the broken sibling reports the errors after its syntax error" '"message":"Unknown type: NoSuchType"' \
    "$(notify_save keep-going/src/good.valk)"

count=$((count + 1))
echo "> CLI prints exactly one error for the same file"
cli_out=$("$VALK" build "$DIR/multi-error.valk" --no-warn 2>&1)
cli_errors=$(printf '%s\n' "$cli_out" | grep -c '^# Error')
if [ "$cli_errors" -ne 1 ]; then
    echo "# CLI should report exactly one error, got $cli_errors"
    echo "$cli_out"
    failed=1
fi

check "warns about an unused variable" "\"severity\":2,\"message\":\"Variable 'leftover' was declared but never used\"" \
    "$(notify_save warn.valk)"
check "warns about an unused import" "\"severity\":2,\"message\":\"Namespace 'valk.mem' is imported but never used\"" \
    "$(notify_save warn.valk)"

check "a warning's range ends on its own statement" '"range":{"start":{"line":21,"character":4},"end":{"line":21,"character":21}}' \
    "$(notify_save warn.valk)"

count=$((count + 1))
echo "> CLI prints the warnings, and --no-warn suppresses them"
warn_out=$("$VALK" build "$DIR/warn.valk" 2>&1)
warn_out=$(printf '%s' "$warn_out" | normalize_paths)
warn_count=$(printf '%s\n' "$warn_out" | grep -c 'never used')
if [ "$warn_count" -ne 3 ]; then
    echo "# CLI should report 3 warnings, got $warn_count"
    echo "$warn_out"
    failed=1
fi
# One line each, with a path:line:col a terminal can turn into a link
case "$warn_out" in
    *"never used @ $DIR/warn.valk:22:5"*) ;;
    *)
        echo "# A warning should report its location on the same line"
        echo "$warn_out"
        failed=1
        ;;
esac
nowarn_out=$("$VALK" build "$DIR/warn.valk" --no-warn 2>&1)
case "$nowarn_out" in
    *"never used"*)
        echo "# --no-warn should suppress every warning"
        echo "$nowarn_out"
        failed=1
        ;;
esac

check "warns about a write-only variable" "\"severity\":2,\"message\":\"Variable 'dead' is assigned but never read\"" \
    "$(notify_save warn-flow.valk)"
check "warns about unreachable code" '"severity":2,"message":"Unreachable code: this statement can never run"' \
    "$(notify_save warn-flow.valk)"

count=$((count + 1))
echo "> flow warnings do not fire on the cases that read their variable"
flow_out=$("$VALK" build "$DIR/warn-flow.valk" 2>&1)
flow_count=$(printf '%s\n' "$flow_out" | grep -cE 'never read|Unreachable|never used')
if [ "$flow_count" -ne 2 ]; then
    echo "# warn-flow.valk should report 2 warnings, got $flow_count"
    echo "$flow_out"
    failed=1
fi

count=$((count + 1))
echo "> conditionally compiled code is not reported as unused"
cond_out=$("$VALK" build "$DIR/warn-conditional.valk" 2>&1)
case "$cond_out" in
    *"never used"*)
        echo "# A reference inside a compiled-out branch still counts as a reference"
        echo "$cond_out"
        failed=1
        ;;
esac
# Same reasoning for reachability: which branch returns depends on the target
case "$cond_out" in
    *"Unreachable"*)
        echo "# Reachability must not be reported for a statement list holding a #if"
        echo "$cond_out"
        failed=1
        ;;
esac

# Hover reports what the compiler resolved, including inferred types
check "hover on a function" '"value":"```valk\nfn helper(count: uint, label: String) String\n```"' \
    "$(request textDocument/hover nav.valk 7 14)"
check "hover on an inferred local" '"value":"```valk\nString\n```"' \
    "$(request textDocument/hover nav.valk 7 28)"
check "hover shows the deprecated flag and note" '"value":"```valk\nfn legacy(count: uint) String $deprecated\n```\n\nDeprecated: use `helper`."' \
    "$(request textDocument/hover nav.valk 49 14)"

check "hover shows the documentation comment" '"value":"```valk\nfn total(numbers: Array[uint]) uint\n```\n\nSums the values in `numbers`.\n\nReturns `0` for an empty array."' \
    "$(request textDocument/hover nav.valk 22 14)"

check "hover on a class shows its documentation" '"value":"```valk\nCounter\n```\n\nA counter that records how often it was bumped."' \
    "$(request textDocument/hover nav.valk 38 19)"

check "hover on a method shows its documentation" '"value":"```valk\nfn bump()\n```\n\nAdds one to `count`."' \
    "$(request textDocument/hover nav.valk 39 12)"

check "hover ranges use UTF-16 columns" '"start":{"line":3,"character":20}' \
    "$(request textDocument/hover unicode.valk 3 21)"

# Nothing under the cursor is a null result, not an empty object
check "hover on a blank line returns null" '"result":null' \
    "$(request textDocument/hover nav.valk 3 0)"
check "definition on a blank line returns null" '"result":null' \
    "$(request textDocument/definition nav.valk 3 0)"

request_path() {
    printf '{"jsonrpc":"2.0","id":2,"method":"%s","params":{"textDocument":{"uri":"file://%s"}}}' "$1" "$2"
}

fmt_copy="$workdir/messy-edit.valk"
cp "$DIR/messy.valk" "$fmt_copy"
check "formatting returns an edit" '"newText":"fn add(a: uint, b: uint) uint {\n    return a + b\n}' \
    "$(request_path textDocument/formatting "$fmt_copy")"

count=$((count + 1))
echo "> formatting leaves the file on disk untouched"
untouched="$workdir/messy-untouched.valk"
cp "$DIR/messy.valk" "$untouched"
printf '%s' "$(frame "$init")$(frame "$(request_path textDocument/formatting "$untouched")")" \
    | "$VALK" lsp run >/dev/null 2>&1
if ! diff -q "$DIR/messy.valk" "$untouched" >/dev/null; then
    echo "# textDocument/formatting rewrote the file; it must only return edits"
    diff -u "$DIR/messy.valk" "$untouched"
    failed=1
fi

# An already-formatted document reports no edits, so the buffer is not made dirty
clean_copy="$workdir/clean.valk"
cp "$DIR/nav.valk" "$clean_copy"
check "formatting a clean file returns no edits" '"result":[]' \
    "$(request_path textDocument/formatting "$clean_copy")"

unicode_copy="$workdir/unicode.valk"
cp "$DIR/unicode.valk" "$unicode_copy"
check "formatting keeps non-ASCII bytes intact" 'em dash — is three bytes' \
    "$(request_path textDocument/formatting "$unicode_copy")"
# Control characters have no short escape and must not go out raw either
check "formatting escapes a control character" 'vertical tab \u000b has no' \
    "$(request_path textDocument/formatting "$unicode_copy")"

check "document symbols list a function with its signature" '"name":"sym_helper","detail":"fn(count: uint) String","kind":12' \
    "$(request_doc textDocument/documentSymbol symbols.valk)"
check "document symbols nest members under their class" '"name":"describe","detail":"fn() String","kind":6' \
    "$(request_doc textDocument/documentSymbol symbols.valk)"
# Declaration kinds the compiler models separately: global, enum, error, trait, struct
check "document symbols cover every declaration kind" '"name":"SymPoint","kind":23' \
    "$(request_doc textDocument/documentSymbol symbols.valk)"
# Source order, so the outline reads like the file rather than like a hash map
check "document symbols come back in source order" '"result":[{"name":"sym_count"' \
    "$(request_doc textDocument/documentSymbol symbols.valk)"

count=$((count + 1))
echo "> document symbols are limited to the requested file"
stream="$(frame "$init")$(frame "$(request_doc textDocument/documentSymbol symbols.valk)")"
out=$(printf '%s' "$stream" | "$VALK" lsp run 2>&1)
case "$out" in
    *'"name":"Array"'*|*'"name":"to_string"'*)
        echo "# The standard library's declarations were reported for symbols.valk"
        echo "$out" | head -c 2000
        failed=1
        ;;
esac

# range and selectionRange must be distinct objects: the encoder prints a node it already
# wrote as "(recursion)", and the client then refuses the whole reply
check_absent "document symbols encode selectionRange as a real range" '(recursion)' \
    "$(request_doc textDocument/documentSymbol symbols.valk)"
check "document symbols carry a selectionRange" '"selectionRange":{"start":' \
    "$(request_doc textDocument/documentSymbol symbols.valk)"
check "document symbols reply with an array for an unknown file" '"id":2,"result":[]' \
    "$(request_doc textDocument/documentSymbol does-not-exist.valk)"

check "document symbols work on a file with errors" '"name":"three"' \
    "$(request_doc textDocument/documentSymbol multi-error.valk)"

count=$((count + 1))
echo "> document symbols reuse the cached result"
stream="$(frame "$init")$(frame "$(request_doc textDocument/documentSymbol symbols.valk)")$(frame "$(request_doc textDocument/documentSymbol symbols.valk)")"
out=$(printf '%s' "$stream" | "$VALK" lsp run 2>&1)
hits=$(printf '%s' "$out" | grep -o '"name":"sym_helper"' | wc -l | tr -d ' ')
if [ "$hits" != "2" ]; then
    echo "# Expected two document-symbol replies"
    echo "$out" | head -c 2000
    failed=1
fi

check_with_init "an edit invalidates cached document symbols" '"name":"cached_helper"' "$init" \
    "$(request_doc textDocument/documentSymbol symbols.valk)" \
    "$(notify_open symbols.valk 's/sym_helper/cached_helper/')" \
    "$(request_doc textDocument/documentSymbol symbols.valk)"

count=$((count + 1))
echo "> a message split across reads survives an answer in between"
stream="$(frame "$init")$(frame "$(notify_save diag.valk)")$(frame "$(notify_open warn-flow.valk)")"
out=$(printf '%s' "$stream" | $TIMEOUT "$VALK" lsp run 2>&1)
case "$out" in
    *"Variable 'dead' is assigned but never read"*) ;;
    *)
        echo "# The second message was dropped: no diagnostics for warn-flow.valk"
        echo "$out" | head -c 1500
        failed=1
        ;;
esac

# didOpen alone publishes diagnostics, and the editor's buffer wins over disk
check "didOpen publishes diagnostics from the buffer" '"message":"Unknown identifier: buffer_only_xyz"' \
    "$(notify_open diag.valk 's/nope_xyz/buffer_only_xyz/')"

mkdir -p "$workdir/pkg-one/src/check" "$workdir/pkg-two/src/check"
printf '{}\n' > "$workdir/pkg-one/valk.json"
printf '{}\n' > "$workdir/pkg-two/valk.json"
printf 'class PackageValue { value: int (0) }\nfn package_one() {}\nfn inspect_package_value(value: atomic PackageValue) int { return value.value }\nfn make_package_value() PackageValue { return PackageValue { value: 1 } }\nfn unopened_bad() { missing_unopened_body }\n' > "$workdir/pkg-one/src/main.valk"
printf 'fn package_two() {}\n' > "$workdir/pkg-two/src/main.valk"
printf 'use main\nfn check_one() {\n    main.package_one()\n    let value = main.PackageValue { value: 1 }\n    let alias = value\n    assert(main.inspect_package_value(value) == 1)\n    assert(alias.value == 1)\n    let made: shared main.PackageValue = main.make_package_value()\n    assert(made.value == 1)\n    missing_from_one\n}\n' > "$workdir/pkg-one/src/check/check.valk"
printf 'use main\nfn check_two() { main.package_two(); missing_from_two }\n' > "$workdir/pkg-two/src/check/check.valk"
count=$((count + 1))
echo "> diagnostics batch open files from multiple packages"
stream="$(frame "$init")$(frame "$(notify_open_path "$workdir/pkg-one/src/check/check.valk")")$(frame "$(notify_open_path "$workdir/pkg-two/src/check/check.valk")")"
out=$(printf '%s' "$stream" | "$VALK" lsp run 2>&1)
case "$out" in
    *'Unknown identifier: missing_from_one'*'Unknown identifier: missing_from_two'*) ;;
    *)
        echo "# Expected diagnostics from both package roots"
        echo "$out" | head -c 2000
        failed=1
        ;;
esac
case "$out" in
    *'Unknown identifier: missing_unopened_body'*)
        echo "# Parsed a function body from an unopened file"
        failed=1
        ;;
esac
case "$out" in
    *'Only a provably unique value graph'*|*'a mutable alias may remain'*)
        echo "# An unavailable uniqueness summary caused a false diagnostic"
        echo "$out" | head -c 2000
        failed=1
        ;;
esac

# A decision that needs a callee's summary parses that body even from an unopened
# file: lending a stack array to `ByteReader.new` (core is never open) is accepted
printf 'fn lend_check() uint {\n    let bytes: [u8 x 2] = .{ 1, 2 }\n    let reader = ByteReader.new(bytes)\n    return reader.read_byte().to(uint)\n}\n' > "$workdir/pkg-one/src/check/lend.valk"
check_absent "a summary needed for a decision is parsed from an unopened file" 'Cannot convert a local borrow' \
    "$(notify_open_path "$workdir/pkg-one/src/check/lend.valk")"

# A sibling file whose imports are only used inside its test blocks: the LSP never
# parses those bodies, so it cannot claim the import is unused
printf '@unsafe\nuse main\ntest "uses main" {\n    main.package_one()\n    let p: ptr = null\n    @ptrv(p, u8, 0) = 1\n}\n' > "$workdir/pkg-one/src/check/sibling.valk"
check_absent "unused-import warning skips files whose bodies were not parsed" 'is imported but never used' \
    "$(notify_open_path "$workdir/pkg-one/src/check/check.valk")"
check_absent "unnecessary-unsafe warning skips files whose bodies were not parsed" "Unnecessary '@unsafe'" \
    "$(notify_open_path "$workdir/pkg-one/src/check/check.valk")"
# Once the sibling is open too, its tests are checked, and the use inside them counts
check_absent "tests of every open file are checked" 'is imported but never used' \
    "$(notify_open_path "$workdir/pkg-one/src/check/sibling.valk")" \
    "$(notify_open_path "$workdir/pkg-one/src/check/check.valk")"
printf 'use main\ntest "broken" {\n    main.package_one()\n    missing_in_sibling_test\n}\n' > "$workdir/pkg-one/src/check/sibling.valk"
check "errors inside tests of another open file are reported" 'Unknown identifier: missing_in_sibling_test' \
    "$(notify_open_path "$workdir/pkg-one/src/check/sibling.valk")" \
    "$(notify_open_path "$workdir/pkg-one/src/check/check.valk")"

printf 'fn same_loose_name() { missing_loose_one }\n' > "$workdir/loose-one.valk"
printf 'fn same_loose_name() { missing_loose_two }\n' > "$workdir/loose-two.valk"
count=$((count + 1))
echo "> diagnostics build loose files independently"
stream="$(frame "$init")$(frame "$(notify_open_path "$workdir/loose-one.valk")")$(frame "$(notify_open_path "$workdir/loose-two.valk")")"
out=$(printf '%s' "$stream" | "$VALK" lsp run 2>&1)
case "$out" in
    *'Unknown identifier: missing_loose_one'*'Unknown identifier: missing_loose_two'*) ;;
    *)
        echo "# Expected diagnostics from both loose files"
        echo "$out" | head -c 2000
        failed=1
        ;;
esac
case "$out" in
    *'Name already used: same_loose_name'*)
        echo "# Loose files were incorrectly compiled together"
        failed=1
        ;;
esac

# Saving a file in one package must not lose the diagnostics of another open package:
# its build is skipped and the previous result republished
count=$((count + 1))
echo "> diagnostics of an unchanged package survive a save elsewhere"
stream="$(frame "$init")$(frame "$(notify_open diag.valk)")$(frame "$(notify_open_path "$workdir/loose-one.valk")")"
later="$(frame "$(printf '{"jsonrpc":"2.0","method":"textDocument/didSave","params":{"textDocument":{"uri":"file://%s"}}}' "$workdir/loose-one.valk")")"
# Flush pending diagnostics with a codeAction request instead of a sleep so the save
# is guaranteed to run as its own diagnostics pass even on slow runners
flush_loose=$(printf '{"jsonrpc":"2.0","id":2,"method":"textDocument/codeAction","params":{"textDocument":{"uri":"file://%s"},"range":{"start":{"line":0,"character":0},"end":{"line":0,"character":0}},"context":{"diagnostics":[]}}}' "$workdir/loose-one.valk")
out=$(printf '%s%s%s' "$stream" "$(frame "$flush_loose")" "$later" | $TIMEOUT "$VALK" lsp run 2>&1)
hits=$(printf '%s' "$out" | grep -o 'Unknown identifier: nope_xyz' | wc -l | tr -d ' ')
if [ "$hits" != "2" ]; then
    echo "# Expected the cached diagnostics of diag.valk in both passes, got $hits"
    echo "$out" | head -c 2000
    failed=1
fi

# A buffer whose file was deleted stays open in the editor; it must neither log an error
# nor keep its old diagnostics
printf 'fn gone_fn() { missing_gone_xyz }\n' > "$workdir/gone.valk"
open_gone="$(notify_open_path "$workdir/gone.valk")"
rm "$workdir/gone.valk"
count=$((count + 1))
echo "> diagnostics skip an open buffer whose file was deleted"
stream="$(frame "$init")$(frame "$open_gone")$(frame "$(notify_open_path "$workdir/loose-one.valk")")"
out=$(printf '%s' "$stream" | "$VALK" lsp run 2>&1)
case "$out" in
    *'File/directory not found'*|*'missing_gone_xyz'*)
        echo "# A deleted file was still built"
        echo "$out" | head -c 2000
        failed=1
        ;;
    *"gone.valk\",\"diagnostics\":[]"*) ;;
    *)
        echo "# Expected empty diagnostics for the deleted file"
        echo "$out" | head -c 2000
        failed=1
        ;;
esac

# Every request must be answered, or the client waits for its timeout
check "unsupported request gets an error reply" '"code":-32601' \
    '{"jsonrpc":"2.0","id":2,"method":"textDocument/typeDefinition","params":{}}'
# Request ids may be strings; they are echoed back rather than coerced
check "request id is echoed verbatim" '"id":"req-abc"' \
    '{"jsonrpc":"2.0","id":"req-abc","method":"textDocument/rename","params":{}}'

# Structured diagnostics: codes, related spans and quickfixes
check "diagnostics carry a stable code" '"code":"unused-import"' \
    "$(notify_save warn.valk)"
check "a code action request without a document returns no actions" '"result":[]' \
    '{"jsonrpc":"2.0","id":2,"method":"textDocument/codeAction","params":{}}'

count=$((count + 1))
echo "> quickfixes remove an unused import and an unnecessary unsafe"
# The diagnostics pass runs once input goes quiet, so the request follows a pause
code_action_request=$(printf '{"jsonrpc":"2.0","id":3,"method":"textDocument/codeAction","params":{"textDocument":{"uri":"file://%s"},"range":{"start":{"line":0,"character":0},"end":{"line":5,"character":0}},"context":{"diagnostics":[]}}}' "$DIR/quickfix.valk")
quickfix_out=$({ printf '%s' "$(frame "$init")$(frame "$(notify_open quickfix.valk)")"; sleep 1; printf '%s' "$(frame "$code_action_request")"; } | "$VALK" lsp run 2>&1)
case "$quickfix_out" in
    *'"title":"Remove the unused import"'*'"newText":""'*) ;;
    *)
        echo "# Missing quickfix for the unused import"
        echo "$quickfix_out"
        failed=1
        ;;
esac
case "$quickfix_out" in
    *'"title":"Remove the directive"'*) ;;
    *)
        echo "# Missing quickfix for the unnecessary unsafe"
        echo "$quickfix_out"
        failed=1
        ;;
esac
case "$quickfix_out" in
    *'"kind":"quickfix"'*'"range":{"start":{"line":0,"character":0},"end":{"line":1,"character":0}}'*) ;;
    *)
        echo "# The unused import fix should remove the whole line"
        echo "$quickfix_out"
        failed=1
        ;;
esac
case "$quickfix_out" in
    *'"range":{"start":{"line":3,"character":0},"end":{"line":4,"character":0}}'*) ;;
    *)
        echo "# The fix for the indented directive should remove its whole line"
        echo "$quickfix_out"
        failed=1
        ;;
esac
check "generic errors point at the instantiation" "\"message\":\"while instantiating 'Box[String]' here\"" \
    "$(notify_open generic-chain.valk)"
count=$((count + 1))
check "initialize advertises references, rename and workspace symbols" '"referencesProvider":true,"renameProvider":{"prepareProvider":true},"workspaceSymbolProvider":true'

# `helper` is declared on line 0 and used on lines 7 and 45 (0-based)
refs_request() {
    printf '{"jsonrpc":"2.0","id":2,"method":"textDocument/references","params":{"textDocument":{"uri":"file://%s"},"position":{"line":%s,"character":%s},"context":{"includeDeclaration":true}}}' \
        "$DIR/$1" "$2" "$3"
}
prepare_rename_request() {
    printf '{"jsonrpc":"2.0","id":2,"method":"textDocument/prepareRename","params":{"textDocument":{"uri":"file://%s"},"position":{"line":%s,"character":%s}}}' \
        "$DIR/$1" "$2" "$3"
}
rename_request() {
    printf '{"jsonrpc":"2.0","id":2,"method":"textDocument/rename","params":{"textDocument":{"uri":"file://%s"},"position":{"line":%s,"character":%s},"newName":"%s"}}' \
        "$DIR/$1" "$2" "$3" "$4"
}
check "prepareRename returns range and placeholder for local symbol" '"placeholder":"helper"' \
    "$(prepare_rename_request nav.valk 7 14)"
check "prepareRename refuses a name from the standard library" 'cannot be renamed here' \
    "$(prepare_rename_request nav.valk 8 5)"
check "references of a function include its declaration" '"start":{"line":0,"character":3},"end":{"line":0,"character":9}' \
    "$(refs_request nav.valk 7 14)"
check "references of a function include a use in another function" '"start":{"line":45,"character":11}' \
    "$(refs_request nav.valk 7 14)"
check_absent "references of a function leave out its parameters" '"start":{"line":1,"character":11}' \
    "$(refs_request nav.valk 7 14)"
check "references from the declaration's name" '"start":{"line":7,"character":14},"end":{"line":7,"character":20}' \
    "$(refs_request nav.valk 0 5)"
check "references of a local" '"start":{"line":7,"character":21}' \
    "$(refs_request nav.valk 5 9)"
check "rename edits the declaration and every use" '"newText":"assist"}' \
    "$(rename_request nav.valk 7 14 assist)"
check "rename of a method" '"start":{"line":39,"character":12},"end":{"line":39,"character":16}},"newText":"step"' \
    "$(rename_request nav.valk 32 10 step)"
check "rename refuses an invalid name" "'1x' is not a valid name" \
    "$(rename_request nav.valk 7 14 1x)"
check "rename refuses a name from the standard library" 'cannot be renamed here' \
    "$(rename_request nav.valk 8 5 print_it)"
check "workspace symbols match a query in open files" '"name":"Counter","kind":5' \
    "$(notify_open nav.valk)" '{"jsonrpc":"2.0","id":2,"method":"workspace/symbol","params":{"query":"count"}}'
check "workspace symbols name the container of a member" '"containerName":"Counter"' \
    "$(notify_open nav.valk)" '{"jsonrpc":"2.0","id":2,"method":"workspace/symbol","params":{"query":"bump"}}'

check "initialize advertises inlayHint and semanticTokens" '"inlayHintProvider":true,"semanticTokensProvider"'

inlay_request() {
    printf '{"jsonrpc":"2.0","id":2,"method":"textDocument/inlayHint","params":{"textDocument":{"uri":"file://%s"},"range":{"start":{"line":%s,"character":0},"end":{"line":%s,"character":0}}}}' \
        "$DIR/$1" "$2" "$3"
}
sem_request() {
    printf '{"jsonrpc":"2.0","id":2,"method":"textDocument/semanticTokens/full","params":{"textDocument":{"uri":"file://%s"}}}' \
        "$DIR/$1"
}

check "inlayHint shows inferred let type and multi-arg parameter names" '"label":": String","kind":1' \
    "$(notify_open nav.valk)" "$(inlay_request nav.valk 0 55)"
check "inlayHint includes parameter label hints" '"label":"count:","kind":2,"paddingRight":true' \
    "$(notify_open nav.valk)" "$(inlay_request nav.valk 0 55)"
check_absent "inlayHint respects the requested line range" '"label":"label:","kind":2' \
    "$(notify_open nav.valk)" "$(inlay_request nav.valk 10 30)"
check_absent "inlayHint skips obvious constructor and literal types" '"position":{"line":38,"character":15}' \
    "$(notify_open nav.valk)" "$(inlay_request nav.valk 35 45)"

check "semanticTokens/full emits encoded token data" '"data":[0,3,6,10,1,' \
    "$(notify_open nav.valk)" "$(sem_request nav.valk)"

# Single-file requests skip body parsing of unrelated open tabs
check "hover succeeds cleanly even when another open tab has a body error" '"contents":{"kind":"markdown","value":' \
    "$(notify_open nav.valk)" "$(notify_open diag.valk 's/println(nope_xyz)/unknown_sym_xyz/')" "$(request textDocument/hover nav.valk 7 15)"

check "definition on use Trait resolves to trait declaration" '"line":1,"character":' \
    "$(request textDocument/definition trait-nav.valk 11 10)"
check "hover on use Trait shows trait and doc comment" 'Shared label behavior' \
    "$(request textDocument/hover trait-nav.valk 11 10)"
check "references on use Trait includes trait declaration and use" '"line":11,"character":' \
    "$(refs_request trait-nav.valk 11 10)"
check "definition on extend target resolves to class declaration" '"line":9,"character":' \
    "$(request textDocument/definition trait-nav.valk 14 8)"
check "definition on error return type resolves to error declaration" '"line":7,"character":' \
    "$(request textDocument/definition trait-nav.valk 15 18)"

ROOT="$(cd "$DIR/../.." && pwd)"
case "$(uname -s)" in
    MINGW*|MSYS*) ROOT="$(cd "$DIR/../.." && pwd -W)" ;;
esac
check "definition on use Number in stdlib resolves to number.valk" 'lib/src/core/number.valk' \
    "$(printf '{"jsonrpc":"2.0","id":2,"method":"textDocument/definition","params":{"textDocument":{"uri":"file://%s/lib/src/core/uint.valk"},"position":{"line":3,"character":9}}}' "$ROOT")"
check "definition accepts percent-encoded file URI" '"line":1,"character":' \
    "$(printf '{"jsonrpc":"2.0","id":2,"method":"textDocument/definition","params":{"textDocument":{"uri":"file://%s/trait%%2dnav.valk"},"position":{"line":11,"character":10}}}' "$DIR")"

echo "> \$/cancelRequest is ignored silently"
stream="$(frame "$init")$(frame '{"jsonrpc":"2.0","method":"$/cancelRequest","params":{"id":1}}')"
out=$(printf '%s' "$stream" | "$VALK" lsp run 2>&1)
case "$out" in
    *Unsupported*)
        echo "# \$/cancelRequest should not be reported as unsupported"
        echo "$out"
        failed=1
        ;;
esac

# Constrained generic body: hover and member completion work before any caller exists
check "constrained generic: hover shows interface bound" \
    '"value":"```valk\nLspReader\n```"' \
    "$(request textDocument/hover constrained.valk 5 12)"

check "constrained generic: completion lists interface method" \
    '"label":"read_chunk"' \
    "$(request textDocument/completion constrained.valk 5 15)"

# 0.8.10 syntax: string interpolation + format specifiers, const+constrained generics,
# named union variants, #loop properties completion, bench, and atomic_cas
check "0.8.10: hover works inside formatted string interpolation" \
    '"value":"```valk\nString\n```"' \
    "$(request textDocument/hover v0810.valk 9 39)"

check "0.8.10: definition works inside formatted string interpolation" \
    '"line":6,"character":' \
    "$(request textDocument/definition v0810.valk 9 39)"

check "0.8.10: hover on const generic param inside uninstantiated struct" \
    '"value":"```valk\nuint\n```"' \
    "$(request textDocument/hover v0810.valk 17 15)"

check "0.8.10: definition on const generic param jumps to declaration" \
    '"line":13,"character":' \
    "$(request textDocument/definition v0810.valk 17 15)"

check "0.8.10: hover on constrained method inside const-generic struct" \
    '"value":"```valk\nfn describe() String\n```"' \
    "$(request textDocument/hover v0810.valk 21 20)"

check "0.8.10: completion on constrained method inside const-generic struct" \
    '"label":"describe"' \
    "$(request textDocument/completion v0810.valk 21 17)"

check "0.8.10: documentSymbol includes named union variants" \
    '"name":"rgb","detail":"(u8, u8, u8)"' \
    "$(request_doc textDocument/documentSymbol v0810.valk)"

check "0.8.10: hover on named union variant in match arm" \
    '"value":"```valk\nColor.red\n```"' \
    "$(request textDocument/hover v0810.valk 31 14)"

check "0.8.10: definition on named union variant in match arm" \
    '"line":26,"character":' \
    "$(request textDocument/definition v0810.valk 31 14)"

check "0.8.10: hover on destructured variant binding in match arm" \
    '"value":"```valk\nu8\n```"' \
    "$(request textDocument/hover v0810.valk 32 17)"

check '0.8.10: #loop properties completion lists $tag and $has_tag' \
    '"label":"$tag"' \
    "$(request textDocument/completion v0810.valk 39 16)"

check "0.8.10: hover on Bencher inside bench block" \
    '"value":"```valk\nfn loop() bool\n```' \
    "$(request textDocument/hover v0810.valk 46 14)"

check "0.8.10: hover on atomic_cas builtin" \
    '"value":"```valk\nfn atomic_cas(target: T, expected: T, desired: T) bool\n```"' \
    "$(request textDocument/hover v0810.valk 53 16)"

check "0.9.0: hover on named union variant in is .variant" \
    '"value":"```valk\nColor.rgb(u8, u8, u8)\n```"' \
    "$(request textDocument/hover v0810.valk 55 24)"

check "0.9.0: definition on named union variant in is .variant" \
    '"line":27,"character":' \
    "$(request textDocument/definition v0810.valk 55 24)"

# 0.11 features: local struct, arrow closures, field shorthand, dot shorthand, inferred match, RwLock
check "0.11: hover on local struct variable usage" \
    'SliceSpan' \
    "$(request textDocument/hover v011.valk 32 18)"

check "0.11: hover on arrow closure parameter" \
    '"value":"```valk\nint\n```"' \
    "$(request textDocument/hover v011.valk 30 38)"

check "0.11: hover on variable after arrow closure generic call" \
    '"value":"```valk\nArray[int]\n```"' \
    "$(request textDocument/hover v011.valk 31 18)"

check "0.11: hover on struct field shorthand variable" \
    '"value":"```valk\nint\n```"' \
    "$(request textDocument/hover v011.valk 33 25)"

check "0.11: hover on explicit struct init field name" \
    'local &[u8]' \
    "$(request textDocument/hover v011.valk 29 28)"

check "0.11: definition on explicit struct init field name" \
    '"line":1,"character":' \
    "$(request textDocument/definition v011.valk 29 28)"

check "0.11: hover on dot-shorthand enum item" \
    '"value":"```valk\nLight\n```"' \
    "$(request textDocument/hover v011.valk 37 22)"

check "0.11: hover on lock mut binding for RwLock" \
    'RwCounter' \
    "$(request textDocument/hover v011.valk 35 10)"

check "0.11: hover on inferred match result variable" \
    '"value":"```valk\nString\n```"' \
    "$(request textDocument/hover v011.valk 44 40)"

check "0.11: inlayHint reports inferred match and arrow closure variable types" \
    '"label":": String"' \
    "$(notify_open v011.valk)" "$(inlay_request v011.valk 28 46)"

check "0.11: inlayHint shows inferred arrow closure parameter type" \
    '"position":{"line":30,"character":32},"label":": int","kind":1' \
    "$(notify_open v011.valk)" "$(inlay_request v011.valk 28 35)"

check "0.11: references on struct field include field shorthand site" \
    '"start":{"line":33,"character":23},"end":{"line":33,"character":28}' \
    "$(refs_request v011.valk 5 6)"

check "0.11: rename of struct field expands field shorthand to newName: origName" \
    '"start":{"line":33,"character":23},"end":{"line":33,"character":28}},"newText":"nx: x_pos"' \
    "$(rename_request v011.valk 5 6 nx)"

check "0.11: rename of local variable expands field shorthand to origName: newName" \
    '"start":{"line":33,"character":23},"end":{"line":33,"character":28}},"newText":"x_pos: lx"' \
    "$(rename_request v011.valk 31 10 lx)"

check "0.11: semanticTokens/full covers arrow closure param, struct field, and dot shorthand" \
    ',9,0,' \
    "$(notify_open v011.valk)" "$(sem_request v011.valk)"

# 0.11 codeAction narrowed typo fixes (static method, instance method, struct field, named arg, enum item, union variant)
mkdir -p "$workdir/typo-011/src"
printf '{}\n' > "$workdir/typo-011/valk.json"
cat > "$workdir/typo-011/src/main.valk" <<'EOF'
use valk.time

struct Pt {
    x_pos: int
    y_pos: int
}
enum Col { red, green }
union St { ok, invalid_input }
fn greet(first_name: String) String { return first_name }

fn check_typos() {
    let z = time.utc()
    let _ = time.DateTime.new_in(z, 2026, 1, 1) !!
    let s = "hi"
    let _ = s.startsWith("h")
    let _ = Pt { x_pos: 1, y_ps: 2 }
    let _ = Col.gren
    let st = St.ok
    let _ = st is .invalid_inpt
    let _ = greet(first_nam: "Ada")
}
EOF
count=$((count + 1))
echo "> 0.11: codeAction narrows typo replacement spans for methods, fields, enums, variants, and named args"
open_t11=$(notify_open_path "$workdir/typo-011/src/main.valk")
ca_t11=$(printf '{"jsonrpc":"2.0","id":31,"method":"textDocument/codeAction","params":{"textDocument":{"uri":"file://%s"},"range":{"start":{"line":10,"character":0},"end":{"line":21,"character":0}},"context":{"diagnostics":[]}}}' "$workdir/typo-011/src/main.valk")
out=$(printf '%s%s%s' "$(frame "$init")" "$(frame "$open_t11")" "$(frame "$ca_t11")" | $TIMEOUT "$VALK" lsp run 2>&1)
for needle in \
    '"newText":"new_in_zone"' \
    '"start":{"line":12,"character":26},"end":{"line":12,"character":32}' \
    '"newText":"starts_with"' \
    '"start":{"line":14,"character":14},"end":{"line":14,"character":24}' \
    '"newText":"y_pos"' \
    '"start":{"line":15,"character":27},"end":{"line":15,"character":31}' \
    '"newText":"green"' \
    '"start":{"line":16,"character":16},"end":{"line":16,"character":20}' \
    '"newText":"invalid_input"' \
    '"start":{"line":18,"character":19},"end":{"line":18,"character":31}' \
    '"newText":"first_name"' \
    '"start":{"line":19,"character":18},"end":{"line":19,"character":27}'; do
    case "$out" in
        *"$needle"*) ;;
        *)
            echo "# 0.11 codeAction narrowed typo test missing: $needle"
            echo "$out" | head -c 4000
            failed=1
            break
            ;;
    esac
done

# ########################################
# Workspace symbol search
# ########################################

mkdir -p "$workdir/ws-sym/src/extra"
printf '{}\n' > "$workdir/ws-sym/valk.json"
cat > "$workdir/ws-sym/src/main.valk" <<'EOF'
value WS_LIMIT (42)
global ws_total: uint (0)
type WsId (uint)
mode WsMeters for uint {}

interface WsDrawable {
    fn draw() uint
}

trait WsNamed {
    fn label() String {
        return "named"
    }
}

enum WsKind {
    alpha
    beta
}

union WsShape {
    circle(f64)
    rect(f64, f64)
    point
}

struct WsPoint {
    x: int
    y: int
}

fn ws_entry() uint {
    return WS_LIMIT + ws_total
}
EOF
cat > "$workdir/ws-sym/src/extra/extra.valk" <<'EOF'
class WsWidget {
    name: String

    fn title() String {
        return this.name
    }
}

alias WsWidgetAlias for WsWidget
EOF
cat > "$workdir/ws-sym/src/extra/ext.valk" <<'EOF'
extend WsWidget {
    fn ext_method() uint {
        return 7
    }
}
EOF

init_ws=$(printf '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"rootUri":"file://%s"}}' "$workdir/ws-sym")
ws_query() {
    printf '{"jsonrpc":"2.0","id":2,"method":"workspace/symbol","params":{"query":"%s"}}' "$1"
}

check_with_init "workspace/symbol empty query finds declarations across all namespaces" '"name":"WsWidget","kind":5' \
    "$init_ws" "$(ws_query "")"
check_absent_with_init "workspace/symbol empty query skips stdlib declarations" '"name":"Array"' \
    "$init_ws" "$(ws_query "")"
check_with_init "workspace/symbol matches struct case-insensitively" '"name":"WsPoint","kind":23' \
    "$init_ws" "$(ws_query "wSpOiNt")"
check_with_init "workspace/symbol finds named union variant with container" '"name":"circle","kind":22,"location":' \
    "$init_ws" "$(ws_query "circle")"
check_with_init "workspace/symbol names union container for variant" '"containerName":"WsShape"' \
    "$init_ws" "$(ws_query "circle")"
check_with_init "workspace/symbol finds extend method in another file" '"name":"ext_method","kind":6' \
    "$init_ws" "$(ws_query "ext_method")"
check_with_init "workspace/symbol points extend method to its own file" 'src/extra/ext.valk' \
    "$init_ws" "$(ws_query "ext_method")"
check_with_init "workspace/symbol finds value constants" '"name":"WS_LIMIT","kind":14' \
    "$init_ws" "$(ws_query "ws_limit")"
check_with_init "workspace/symbol finds type aliases, aliases, modes, interfaces, traits and globals" '"name":"WsId","kind":5' \
    "$init_ws" "$(ws_query "WsId")"
check_with_init "workspace/symbol finds alias declarations" '"name":"WsWidgetAlias","kind":5' \
    "$init_ws" "$(ws_query "WsWidgetAlias")"
check_with_init "workspace/symbol finds mode declarations" '"name":"WsMeters","kind":5' \
    "$init_ws" "$(ws_query "WsMeters")"
check_with_init "workspace/symbol finds interface declarations" '"name":"WsDrawable","kind":11' \
    "$init_ws" "$(ws_query "WsDrawable")"
check_with_init "workspace/symbol finds trait declarations" '"name":"WsNamed","kind":11' \
    "$init_ws" "$(ws_query "WsNamed")"
check_with_init "workspace/symbol finds global declarations" '"name":"ws_total","kind":13' \
    "$init_ws" "$(ws_query "ws_total")"
check_with_init "workspace/symbol supports container-qualified queries" '"name":"ext_method","kind":6' \
    "$init_ws" "$(ws_query "WsWidget.ext_method")"
check_with_init "workspace/symbol supports fuzzy subsequence queries" '"name":"WsPoint","kind":23' \
    "$init_ws" "$(ws_query "wspt")"

# Cache invalidation on buffer edit
check_with_init "workspace/symbol reflects edits in open files" '"name":"ws_renamed_entry"' \
    "$init_ws" \
    "$(ws_query "ws_entry")" \
    "$(printf '{"jsonrpc":"2.0","method":"textDocument/didOpen","params":{"textDocument":{"uri":"file://%s","text":"fn ws_renamed_entry() uint { return 1 }\\n"}}}' "$workdir/ws-sym/src/main.valk")" \
    '{"jsonrpc":"2.0","id":3,"method":"workspace/symbol","params":{"query":"ws_renamed"}}'

# Result cap (<= 200) on a large workspace (the compiler repo itself)
count=$((count + 1))
echo "> workspace/symbol caps results at 200 on a large workspace"
init_repo=$(printf '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"rootUri":"file://%s"}}' "$ROOT")
out=$(printf '%s' "$(frame "$init_repo")$(frame "$(ws_query "")")" | $TIMEOUT "$VALK" lsp run 2>&1)
sym_count=$(printf '%s' "$out" | grep -o '"location":{"uri":' | wc -l | tr -d ' ')
if [ "$sym_count" -lt 100 ] || [ "$sym_count" -gt 200 ]; then
    echo "# Expected workspace/symbol empty query on repo to return 100..200 symbols, got $sym_count"
    failed=1
fi

# ########################################
# Richer quick-fix code actions
# ########################################

code_action_path() {
    printf '{"jsonrpc":"2.0","id":2,"method":"textDocument/codeAction","params":{"textDocument":{"uri":"file://%s"},"range":{"start":{"line":%s,"character":0},"end":{"line":%s,"character":0}},"context":{"diagnostics":[]}}}' \
        "$1" "$2" "$3"
}

mkdir -p "$workdir/ca-pkg/src/utils" "$workdir/ca-pkg/src/sub"
printf '{}\n' > "$workdir/ca-pkg/valk.json"
cat > "$workdir/ca-pkg/src/utils/util.valk" <<'EOF'
fn helper() int {
    return 1
}
fn make_thing() int {
    return 2
}
EOF
cat > "$workdir/ca-pkg/src/sub/pair.valk" <<'EOF'
struct Pair {
    a: int
    b: int
}
EOF

# Auto-import: stdlib namespace, stdlib type namespace, workspace namespace, stdlib & workspace symbol
cat > "$workdir/ca-pkg/src/autoimport.valk" <<'EOF'
use valk.fs

fn main() {
    let _ = fs.cwd() !? ""
    let a = json.encode(1)
    let b: ?http.Server = null
    let c = utils.helper()
    let d: ?Regex = null
    let e = make_thing()
}
EOF
check "codeAction auto-imports missing stdlib namespace after existing use" \
    '"title":"Add '\''use valk.json'\''"' \
    "$(notify_open_path "$workdir/ca-pkg/src/autoimport.valk")" \
    "$(code_action_path "$workdir/ca-pkg/src/autoimport.valk" 4 4)"
check "codeAction auto-import inserts at exact line after existing use" \
    '"range":{"start":{"line":1,"character":0},"end":{"line":1,"character":0}},"newText":"use valk.json\n"' \
    "$(notify_open_path "$workdir/ca-pkg/src/autoimport.valk")" \
    "$(code_action_path "$workdir/ca-pkg/src/autoimport.valk" 4 4)"
check "codeAction auto-imports missing namespace in type position" \
    '"title":"Add '\''use valk.http'\''"' \
    "$(notify_open_path "$workdir/ca-pkg/src/autoimport.valk")" \
    "$(code_action_path "$workdir/ca-pkg/src/autoimport.valk" 5 5)"
check "codeAction auto-imports missing workspace namespace" \
    '"title":"Add '\''use utils'\''"' \
    "$(notify_open_path "$workdir/ca-pkg/src/autoimport.valk")" \
    "$(code_action_path "$workdir/ca-pkg/src/autoimport.valk" 6 6)"
check "codeAction auto-imports stdlib symbol and preserves nullable '?'" \
    '"range":{"start":{"line":7,"character":12},"end":{"line":7,"character":17}},"newText":"regex.Regex"' \
    "$(notify_open_path "$workdir/ca-pkg/src/autoimport.valk")" \
    "$(code_action_path "$workdir/ca-pkg/src/autoimport.valk" 7 7)"
check "codeAction auto-imports workspace symbol and qualifies call" \
    '"range":{"start":{"line":8,"character":12},"end":{"line":8,"character":22}},"newText":"utils.make_thing"' \
    "$(notify_open_path "$workdir/ca-pkg/src/autoimport.valk")" \
    "$(code_action_path "$workdir/ca-pkg/src/autoimport.valk" 8 8)"

# Duplicate import avoidance when namespace is already imported
cat > "$workdir/ca-pkg/src/already-imported.valk" <<'EOF'
use valk.regex

fn check_dup() {
    let r: ?Regex = null
    let _ = r
}
EOF
check "codeAction qualifies symbol without duplicate use when already imported" \
    '"title":"Qualify as '\''regex.Regex'\''"' \
    "$(notify_open_path "$workdir/ca-pkg/src/already-imported.valk")" \
    "$(code_action_path "$workdir/ca-pkg/src/already-imported.valk" 3 3)"
check_absent "codeAction does not insert duplicate use valk.regex" \
    '"newText":"use valk.regex\n"' \
    "$(notify_open_path "$workdir/ca-pkg/src/already-imported.valk")" \
    "$(code_action_path "$workdir/ca-pkg/src/already-imported.valk" 3 3)"

# Add `local` to borrow parameter (slice, mut slice, nullable slice, namespace-qualified struct)
cat > "$workdir/ca-pkg/src/local-param.valk" <<'EOF'
use sub

fn sum_bytes(data: &[u8], mdata: mut &[u8], opt: ?&[u8], p: &sub.Pair) int {
    let n = isset(opt) ? opt.length.to(int) : 0
    return data.length.to(int) + mdata.length.to(int) + p.a + n
}
EOF
check "codeAction inserts 'local ' before &[u8]" \
    '"range":{"start":{"line":2,"character":19},"end":{"line":2,"character":19}},"newText":"local "' \
    "$(notify_open_path "$workdir/ca-pkg/src/local-param.valk")" \
    "$(code_action_path "$workdir/ca-pkg/src/local-param.valk" 2 2)"
check "codeAction inserts 'local ' before mut &[u8]" \
    '"range":{"start":{"line":2,"character":33},"end":{"line":2,"character":33}},"newText":"local "' \
    "$(notify_open_path "$workdir/ca-pkg/src/local-param.valk")" \
    "$(code_action_path "$workdir/ca-pkg/src/local-param.valk" 2 2)"
check "codeAction inserts 'local ' after '?' in ?&[u8]" \
    '"range":{"start":{"line":2,"character":50},"end":{"line":2,"character":50}},"newText":"local "' \
    "$(notify_open_path "$workdir/ca-pkg/src/local-param.valk")" \
    "$(code_action_path "$workdir/ca-pkg/src/local-param.valk" 2 2)"
check "codeAction inserts 'local ' before &sub.Pair preserving qualifier" \
    '"range":{"start":{"line":2,"character":60},"end":{"line":2,"character":60}},"newText":"local "' \
    "$(notify_open_path "$workdir/ca-pkg/src/local-param.valk")" \
    "$(code_action_path "$workdir/ca-pkg/src/local-param.valk" 2 2)"

# Generate missing match arms (enum, named union with payload, default)
cat > "$workdir/ca-pkg/src/match-fix.valk" <<'EOF'
enum Color {
    red
    green
    blue
}
union Shape {
    circle(f64)
    rect(f64, f64)
    point
}
fn test_enum(c: Color) int {
    return match c : int {
        .red => 1
    }
}
fn test_union(s: Shape) int {
    return match s : int {
        .circle(r) => 1
    }
}
fn test_int(x: int) int {
    return match x : int {
        1 => 10
    }
}
EOF
check "codeAction generates missing enum match arms with indentation" \
    '"range":{"start":{"line":13,"character":0},"end":{"line":13,"character":0}},"newText":"        .green => panic(\"TODO\")\n        .blue => panic(\"TODO\")\n"' \
    "$(notify_open_path "$workdir/ca-pkg/src/match-fix.valk")" \
    "$(code_action_path "$workdir/ca-pkg/src/match-fix.valk" 11 13)"
check "codeAction generates missing named union arms with payload placeholders" \
    '"range":{"start":{"line":18,"character":0},"end":{"line":18,"character":0}},"newText":"        .rect(_, _) => panic(\"TODO\")\n        .point => panic(\"TODO\")\n"' \
    "$(notify_open_path "$workdir/ca-pkg/src/match-fix.valk")" \
    "$(code_action_path "$workdir/ca-pkg/src/match-fix.valk" 16 18)"
check "codeAction generates default match arm for open-ended match" \
    '"range":{"start":{"line":23,"character":0},"end":{"line":23,"character":0}},"newText":"        default => panic(\"TODO\")\n"' \
    "$(notify_open_path "$workdir/ca-pkg/src/match-fix.valk")" \
    "$(code_action_path "$workdir/ca-pkg/src/match-fix.valk" 21 23)"

# Typo suggestion and `use json` -> `use valk.json`
cat > "$workdir/ca-pkg/src/typo-fix.valk" <<'EOF'
use json

fn typo_fn() {
    let hello_world = 1
    println(hello_wrold)
}
EOF
check "codeAction fixes missing valk. prefix in use statement" \
    '"range":{"start":{"line":0,"character":4},"end":{"line":0,"character":8}},"newText":"valk.json"' \
    "$(notify_open_path "$workdir/ca-pkg/src/typo-fix.valk")" \
    "$(code_action_path "$workdir/ca-pkg/src/typo-fix.valk" 0 0)"
check "codeAction offers typo replacement from Did you mean" \
    '"range":{"start":{"line":4,"character":12},"end":{"line":4,"character":23}},"newText":"hello_world"' \
    "$(notify_open_path "$workdir/ca-pkg/src/typo-fix.valk")" \
    "$(code_action_path "$workdir/ca-pkg/src/typo-fix.valk" 4 4)"

# ########################################
# Incremental diagnostics correctness
# ########################################

mkdir -p "$workdir/inc-pkg/src/libns" "$workdir/inc-pkg/src/app"
printf '{}\n' > "$workdir/inc-pkg/valk.json"
printf 'fn compute(x: int) int {\n    return x + 1\n}\n' > "$workdir/inc-pkg/src/libns/math.valk"
printf 'fn sibling_err() {\n    missing_sibling_ident\n}\n' > "$workdir/inc-pkg/src/libns/sib.valk"
printf 'use libns\nfn run_app() int {\n    return libns.compute(1)\n}\n' > "$workdir/inc-pkg/src/app/app.valk"

# Body-only edit in math.valk keeps sibling_err diagnostics intact AND signature change invalidates app.valk
count=$((count + 1))
echo "> incremental diagnostics preserve sibling errors on body edit and invalidate dependents on signature change"
open_math=$(notify_open_path "$workdir/inc-pkg/src/libns/math.valk")
open_sib=$(notify_open_path "$workdir/inc-pkg/src/libns/sib.valk")
open_app=$(notify_open_path "$workdir/inc-pkg/src/app/app.valk")
body_edit=$(printf '{"jsonrpc":"2.0","method":"textDocument/didChange","params":{"textDocument":{"uri":"file://%s"},"contentChanges":[{"text":"fn compute(x: int) int {\\n    return x + bad_body_xyz\\n}\\n"}]}}' "$workdir/inc-pkg/src/libns/math.valk")
sig_edit=$(printf '{"jsonrpc":"2.0","method":"textDocument/didChange","params":{"textDocument":{"uri":"file://%s"},"contentChanges":[{"text":"fn compute(x: bool) int {\\n    return 1\\n}\\n"}]}}' "$workdir/inc-pkg/src/libns/math.valk")
# Flush pending diagnostics synchronously via codeAction between edits instead of
# fixed sleeps so slow runners never coalesce body_edit into sig_edit
flush_inc=$(code_action_path "$workdir/inc-pkg/src/libns/math.valk" 0 0)
out=$(printf '%s%s%s%s%s' \
    "$(frame "$init_live")$(frame "$open_math")$(frame "$open_sib")$(frame "$open_app")" \
    "$(frame "$flush_inc")" \
    "$(frame "$body_edit")" \
    "$(frame "$flush_inc")" \
    "$(frame "$sig_edit")" | $TIMEOUT "$VALK" lsp run 2>&1)
case "$out" in
    *'bad_body_xyz'*'missing_sibling_ident'*'Expected '\''bool'\'', got '\''int'\'''*) ;;
    *)
        echo "# Incremental diagnostics missed body error, sibling error, or cross-namespace signature error"
        echo "$out" | head -c 3000
        failed=1
        ;;
esac

# Whole-file inlayHint & semanticTokens caching: viewport slicing + invalidation on sibling signature change
mkdir -p "$workdir/cache-pkg/src/app"
printf '{}\n' > "$workdir/cache-pkg/valk.json"
printf 'fn make_val() int {\n    return 42\n}\n' > "$workdir/cache-pkg/src/app/provider.valk"
printf 'fn use_val() {\n    let v = make_val()\n    println(v)\n}\nfn use_val2() {\n    let w = make_val()\n    println(w)\n}\n' > "$workdir/cache-pkg/src/app/consumer.valk"

count=$((count + 1))
echo "> cached inlayHint slices ranges and invalidates when sibling signature changes"
open_prov=$(notify_open_path "$workdir/cache-pkg/src/app/provider.valk")
open_cons=$(notify_open_path "$workdir/cache-pkg/src/app/consumer.valk")
inlay_r1=$(printf '{"jsonrpc":"2.0","id":10,"method":"textDocument/inlayHint","params":{"textDocument":{"uri":"file://%s"},"range":{"start":{"line":0,"character":0},"end":{"line":3,"character":0}}}}' "$workdir/cache-pkg/src/app/consumer.valk")
inlay_r2=$(printf '{"jsonrpc":"2.0","id":11,"method":"textDocument/inlayHint","params":{"textDocument":{"uri":"file://%s"},"range":{"start":{"line":4,"character":0},"end":{"line":7,"character":0}}}}' "$workdir/cache-pkg/src/app/consumer.valk")
sem_cons=$(printf '{"jsonrpc":"2.0","id":12,"method":"textDocument/semanticTokens/full","params":{"textDocument":{"uri":"file://%s"}}}' "$workdir/cache-pkg/src/app/consumer.valk")
edit_prov=$(printf '{"jsonrpc":"2.0","method":"textDocument/didChange","params":{"textDocument":{"uri":"file://%s"},"contentChanges":[{"text":"fn make_val() String {\\n    return \\"hi\\"\\n}\\n"}]}}' "$workdir/cache-pkg/src/app/provider.valk")
inlay_after=$(printf '{"jsonrpc":"2.0","id":13,"method":"textDocument/inlayHint","params":{"textDocument":{"uri":"file://%s"},"range":{"start":{"line":0,"character":0},"end":{"line":7,"character":0}}}}' "$workdir/cache-pkg/src/app/consumer.valk")
out=$(printf '%s%s%s%s%s%s' \
    "$(frame "$init")$(frame "$open_prov")$(frame "$open_cons")" \
    "$(frame "$inlay_r1")" \
    "$(frame "$inlay_r2")" \
    "$(frame "$sem_cons")" \
    "$(frame "$edit_prov")" \
    "$(frame "$inlay_after")" | $TIMEOUT "$VALK" lsp run 2>&1)
case "$out" in
    *'"id":10'*'"label":": int"'*'"id":11'*'"label":": int"'*'"id":12'*'"data":['*'"id":13'*'"label":": String"'*) ;;
    *)
        echo "# Cached inlayHint/semanticTokens failed range slicing or sibling signature invalidation"
        echo "$out" | head -c 3000
        failed=1
        ;;
esac

# Cursor-targeted body filtering keeps hover working inside instantiated generic functions and clone hooks
mkdir -p "$workdir/cursor-pkg/src/app"
printf '{}\n' > "$workdir/cursor-pkg/valk.json"
printf 'class Item {\n    val: int\n    + fn clone() Item {\n        let copy_v = this.val\n        return Item { val: copy_v }\n    }\n}\nfn id[T](x: T) T {\n    let local_x = x\n    return local_x\n}\nfn caller() {\n    let a = id[int](7)\n    let b = clone Item { val: a }\n    println(b.val)\n}\n' > "$workdir/cursor-pkg/src/app/cursor.valk"

count=$((count + 1))
echo "> cursor-targeted body filtering preserves hover inside generic functions and clone hooks"
open_cur=$(notify_open_path "$workdir/cursor-pkg/src/app/cursor.valk")
hover_gen=$(printf '{"jsonrpc":"2.0","id":20,"method":"textDocument/hover","params":{"textDocument":{"uri":"file://%s"},"position":{"line":9,"character":12}}}' "$workdir/cursor-pkg/src/app/cursor.valk")
hover_clone=$(printf '{"jsonrpc":"2.0","id":21,"method":"textDocument/hover","params":{"textDocument":{"uri":"file://%s"},"position":{"line":4,"character":28}}}' "$workdir/cursor-pkg/src/app/cursor.valk")
hover_norm=$(printf '{"jsonrpc":"2.0","id":22,"method":"textDocument/hover","params":{"textDocument":{"uri":"file://%s"},"position":{"line":13,"character":30}}}' "$workdir/cursor-pkg/src/app/cursor.valk")
out=$(printf '%s%s%s%s' \
    "$(frame "$init")$(frame "$open_cur")" \
    "$(frame "$hover_gen")" \
    "$(frame "$hover_clone")" \
    "$(frame "$hover_norm")" | $TIMEOUT "$VALK" lsp run 2>&1)
case "$out" in
    *'"id":20'*'```valk\nint\n```'*'"id":21'*'```valk\nint\n```'*'"id":22'*'```valk\nint\n```'*) ;;
    *)
        echo "# Cursor-targeted body filtering broke hover inside generic, clone hook, or normal function"
        echo "$out" | head -c 3000
        failed=1
        ;;
esac

# A message with broken headers is skipped; the messages after it are still answered
for broken in 'X-Junk-Without-Colon\r\n\r\n' 'X-No-Length: 1\r\n\r\n{"x":1}' 'Content-Length: abc\r\n\r\n{"x":1}' '{ "body without headers": 1 }\r\n\r\n'; do
    count=$((count + 1))
    echo "> broken input is skipped: $broken"
    # Piped straight in: a command substitution would drop the trailing line breaks
    save="$(notify_save diag.valk)"
    out=$({ frame "$init"; printf "$broken"; frame "$save"; } | $TIMEOUT "$VALK" lsp run 2>&1)
    case "$out" in
        *'"message":"Unknown identifier: nope_xyz"'*) ;;
        *)
            echo "# The message after broken input got no reply"
            echo "$out"
            failed=1
            ;;
    esac
done

# Hover on .* dereference and codeAction quickfix on deprecated syntax (?!, !?, is_a)
mkdir -p "$workdir/v012-pkg/src/app"
printf '{}\n' > "$workdir/v012-pkg/valk.json"
printf 'union E { err }\ninterface I { fn id() int; }\nclass C is I { fn id() int { return 1 } }\nfn fallible() int !E { return 1 }\nfn deref_and_old(out: local mut &int, opt: ?int, iface: I) int {\n    out.* = 5\n    let a = opt ?! return 0\n    let b = fallible() !? 0\n    return (iface is_a C) ? a + b + out.* : 0\n}\n' > "$workdir/v012-pkg/src/app/v012.valk"

count=$((count + 1))
echo "> hover on .* shows dereferenced type and codeAction offers quickfix for ?!, !?, is_a"
open_v012=$(notify_open_path "$workdir/v012-pkg/src/app/v012.valk")
hover_deref=$(printf '{"jsonrpc":"2.0","id":30,"method":"textDocument/hover","params":{"textDocument":{"uri":"file://%s"},"position":{"line":5,"character":8}}}' "$workdir/v012-pkg/src/app/v012.valk")
ca_v012=$(printf '{"jsonrpc":"2.0","id":31,"method":"textDocument/codeAction","params":{"textDocument":{"uri":"file://%s"},"range":{"start":{"line":6,"character":0},"end":{"line":9,"character":0}},"context":{"diagnostics":[]}}}' "$workdir/v012-pkg/src/app/v012.valk")
out=$(printf '%s%s%s' \
    "$(frame "$init")$(frame "$open_v012")" \
    "$(frame "$hover_deref")" \
    "$(frame "$ca_v012")" | $TIMEOUT "$VALK" lsp run 2>&1)
case "$out" in
    *'"id":30'*'```valk\nint\n```'*'"id":31'*'"title":"Replace '\''?!'\'' with '\''??'\''"'*'"title":"Replace '\''!?'\'' with '\''!'\''"'*'"title":"Replace '\''is_a'\'' with '\''is'\''"'*) ;;
    *)
        echo "# v0.12 hover on .* or deprecated syntax codeAction failed"
        echo "$out" | head -c 3000
        failed=1
        ;;
esac

# Every outgoing JSON-RPC message (responses and notifications) must include "jsonrpc":"2.0"
count=$((count + 1))
echo "> outgoing LSP responses and notifications include jsonrpc 2.0"
out=$(printf '%s%s%s' \
    "$(frame "$init")" \
    "$(frame "$(notify_save diag.valk)")" \
    "$(frame '{"jsonrpc":"2.0","id":99,"method":"shutdown","params":null}')" | $TIMEOUT "$VALK" lsp run 2>&1)
case "$out" in
    *'"id":1'*'"jsonrpc":"2.0"'*'"id":99'*'"jsonrpc":"2.0"'*'"method":"textDocument/publishDiagnostics"'*'"jsonrpc":"2.0"'*) ;;
    *)
        echo "# Outgoing LSP messages missing jsonrpc 2.0"
        echo "$out" | head -c 3000
        failed=1
        ;;
esac

# Missing dependency package directory is reported as a diagnostic on the `use` line
mkdir -p "$workdir/missing-dep/src"
printf '{\n  "src": "src",\n  "dependencies": {\n    "ghost": { "src": "github.com/example/ghost", "version": "1.0.x", "current": "1.0.0" }\n  }\n}\n' > "$workdir/missing-dep/valk.json"
printf 'use ghost\n\nfn main() {}\n' > "$workdir/missing-dep/src/main.valk"

count=$((count + 1))
echo "> missing dependency package reports diagnostic on use statement"
open_missing=$(notify_open_path "$workdir/missing-dep/src/main.valk")
out=$(printf '%s%s' "$(frame "$init")" "$(frame "$open_missing")" | $TIMEOUT "$VALK" lsp run 2>&1)
case "$out" in
    *'"method":"textDocument/publishDiagnostics"'*'Have you installed all your dependencies? Package directory not found:'*'"line":0'*) ;;
    *)
        echo "# Missing dependency package was not reported on the use line"
        echo "$out" | head -c 3000
        failed=1
        ;;
esac

echo ""
if [ "$failed" -ne 0 ]; then
    echo "# LSP tests failed"
    exit 1
fi

echo "# All LSP tests passed"
echo "# Test count: $count"
echo ""
