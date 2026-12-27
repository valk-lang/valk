# `vman`, `vpkg.dev`, `valk.json` & Project Tasks

## Finding & Installing Packages (`vpkg.dev`)

Valk's package index is **https://vpkg.dev**. Use `vman` from the terminal (preferred `--json` for structured output):

```bash
vman search <query> --json                 # Search by name, vendor, or description (-n 1..100)
vman search --json                         # Omit query to list latest packages on vpkg.dev
vman versions github.com/user/repo         # Show available versions & required Valk versions
vman install github.com/user/repo          # Add dependency to valk.json and install into vendor/
vman install github.com/user/repo 0.2.x    # Pin a version mask
vman install github.com/user/repo 0.2.x db # Install under a custom import alias (`use db`)
vman install github.com/user/repo --libs   # Allow package to ship prebuilt native libraries
vman install                               # Install all dependencies in valk.json
vman install --frozen                      # CI: install exact pinned versions without editing valk.json
vman update                                # Update deps to newest versions allowed by their masks
vman outdated --json                       # Report outdated dependencies as JSON
vman remove <alias>                        # Remove a dependency
```

Inspect an installed package's API directly with `valk doc`:
```bash
valk doc --list                            # List stdlib namespaces + this project's dependencies
valk doc <alias>                           # List namespaces of an installed dependency
valk doc <alias>.<Symbol>                  # Look up a type/function/method in that dependency
valk doc <dir> <Symbol>                    # Look up a symbol in any package directory
```

## Creating Projects & Managing Valk Versions

```bash
vman new myapp                             # Default `hello` template
vman new myapi -t http-server              # Templates: hello, cli, http-server, package
vman init --name myapp --use 0.12.3        # Create valk.json in current directory
vman template                              # List available starting templates
vman use                                   # Install & activate the Valk version in valk.json
vman use latest                            # Install & activate latest Valk release
vman use 0.12.3                            # Install & activate a specific version
vman global install github.com/user/tool   # Install global CLI tools into ~/.local/bin
vman global list                           # List installed global tools
```

## `valk.json` Structure & `valk make`

```json
{
    "name": "myapp",
    "use": "0.12.3",
    "src": "src",
    "require": { "valk": { "min": "0.12.0" } },
    "define": { "VERSION": "1.0.0" },
    "namespaces": {
        "extra": "extra_src"
    },
    "dependencies": {
        "db": { "src": "github.com/user/repo", "version": "0.2.x", "current": "0.2.1" },
        "local_pkg": { "src": "./packages/local_pkg" }
    },
    "vars": {
        "FLAGS": "--release"
    },
    "make": {
        "build": { "dir": "src", "args": "$FLAGS -o ./bin/myapp", "global": true },
        "test": {
            "needs": ["build"],
            "cmd": ["valk test", "./bin/myapp --smoke"]
        }
    }
}
```

Project task commands:
```bash
valk ls                                    # List make commands in valk.json
valk ls test                               # Show what `test` runs
valk make                                  # Run the first make command
valk make build                            # Run a specific make command
valk make build -c                         # Pass extra compiler flags (override declared args)
valk make test -- --verbose                # Pass args after `--` to the last shell line
```

## Cross-Compilation

```bash
valk build ./src -o ./app --target linux-arm64   # linux-x64, linux-arm64, macos-x64, macos-arm64, win-x64, wasm-wasm64
```
- Programs using `valk.net`, `valk.http`, or `valk.crypto` and targeting another OS need that target's OpenSSL package:
  `vman install github.com/valk-lang/openssl-win-x64 --libs` (also `openssl-linux-x64`, `openssl-linux-arm64`, `openssl-macos-x64`, `openssl-macos-arm64`).
- `--target wasm-wasm64` requires Binaryen's `wasm-opt` and excludes OS-specific modules (`fs`, `net`, `http`, `signal`, `thread`) and OpenSSL ciphers.
