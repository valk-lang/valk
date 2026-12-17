# Valk Debugger Pretty-Printers (GDB & LLDB)

Pretty-printers for Valk programs compiled with `--debug`.

Supported types:
- `String` (`"hello valk"`)
- `ByteBuffer` (`ByteBuffer(len=8, cap=32) = "buf-text"`)
- `Array[T]` (`Array[int](len=3) = {10, 20, 30}`)
- `Map[V]` and `HashMap[K, V]` (`Map[int](len=2) = {["one"] = 1, ["two"] = 2}`)
- Slices `&[T]` / `local &[u8]`
- Named tagged unions (`ResultVal.ok(42)`, `ResultVal.err("boom")`, `ResultVal.empty`)

## GDB

Load in a GDB session:

```gdb
source /path/to/valk/tools/debug/valk_gdb.py
```

Or add that line to `~/.gdbinit`.

## LLDB

Load in an LLDB session:

```lldb
command script import /path/to/valk/tools/debug/valk_lldb.py
```

Or add that line to `~/.lldbinit`.

## VS Code (`launch.json`)

With CodeLLDB:

```json
{
  "type": "lldb",
  "request": "launch",
  "name": "Debug Valk",
  "program": "${workspaceFolder}/app",
  "initCommands": [
    "command script import /path/to/valk/tools/debug/valk_lldb.py"
  ]
}
```

With C/C++ (GDB):

```json
{
  "type": "cppdbg",
  "request": "launch",
  "name": "Debug Valk",
  "program": "${workspaceFolder}/app",
  "MIMode": "gdb",
  "setupCommands": [
    { "text": "source /path/to/valk/tools/debug/valk_gdb.py" }
  ]
}
```
