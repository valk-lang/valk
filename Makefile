
.DEFAULT_GOAL := valk
.DELETE_ON_ERROR:

VERSION := 0.12.3

SRC := $(wildcard src/*.valk src/*/*.valk)
LIB_SRC := $(wildcard lib/src/*.valk lib/src/*/*.valk lib/src/*/*/*.valk lib/src/*/*/*/*.valk)
DEBUG_TOOLS := $(wildcard tools/debug/*)
SKILL_FILES := $(wildcard skills/*/* skills/*/*/*)
COMPILER_DEPS := $(SRC) valk.json
DIST_DEPS := $(COMPILER_DEPS) $(LIB_SRC) $(DEBUG_TOOLS) $(SKILL_FILES)

VC ?= valk
DIST_COMP ?= valk
TEST_COMPILER ?= ./valk
EXE_SUFFIX ?=

FLAGS := --def "VERSION=$(VERSION)"
DIST_FLAGS := . --static --release -vv -c
IR_TARGETS := linux-x64 linux-arm64 macos-x64 macos-arm64 win-x64
BUILD_TARGETS := $(IR_TARGETS)
HOST_SYSTEM := $(shell uname -s)
HOST_ARCH := $(shell uname -m)
ifeq ($(HOST_SYSTEM),Darwin)
ifeq ($(HOST_ARCH),arm64)
LLVM_DIR := toolchains/libraries/macos-llvm-22-arm64
else
LLVM_DIR := toolchains/libraries/macos-llvm-22-x64
endif
NATIVE_LINK_FLAGS := -L $(LLVM_DIR)/lib
else
ifeq ($(HOST_ARCH),aarch64)
LLVM_DIR := toolchains/libraries/linux-llvm-22-arm64
else
LLVM_DIR := toolchains/libraries/linux-llvm-22-x64
endif
GCC_LIB_DIR := $(dir $(shell g++ -print-file-name=libstdc++.a))
NATIVE_LINK_FLAGS := -L $(LLVM_DIR)/lib -L $(GCC_LIB_DIR)
endif
# GC_DEBUG turns on the GC's internal assertions: a corrupted property slot
# or a misaligned root panics by name instead of faulting later elsewhere
# The suite covers deprecated functions on purpose, so their warnings are off here
TEST_FLAGS := --test --def "DEF_TEST=TestValue" --def "GC_DEBUG=1" --no-warn-deprecated -vv
BENCH_JSON_ITERATIONS ?= 2000000

# lld inside the compiler, when it is there: the local build compiles the shim against the
# system's LLVM, a static build takes libvalk-lld.a from the vendored libraries
ifneq ($(and $(filter Linux,$(HOST_SYSTEM)),$(wildcard /usr/include/lld/Common/Driver.h)),)
LLD_SHIM := debug/libvalk-lld.a
# The system's shared lld, not the static one a vendored LLVM may have
LLD_FLAGS := --def "LLD=1" -L debug -L $(shell llvm-config --libdir)
endif
# A vendored LLVM with lld added (misc/toolchains/add-lld.sh) gives a compiler that links in-process
lld_flags = $(if $(wildcard $(1)/lib/libvalk-lld.a $(1)/lib/valk-lld.lib),--def "LLD=1")
STATIC_LLD_FLAGS := $(call lld_flags,$(LLVM_DIR))
# Windows: with lld in valk.exe, lld-link.exe is no longer shipped
WIN_LLD_FLAGS := $(call lld_flags,toolchains/libraries/win-llvm-22-x64)

# The local compiler links the system's shared LLVM (libLLVM.so.22); `make static` and the
# release targets link the vendored static one
valk: $(COMPILER_DEPS) $(LLD_SHIM)
	$(VC) build . -o ./valk -vv $(FLAGS) $(LLD_FLAGS) $(NATIVE_LINK_FLAGS)

debug/libvalk-lld.a: src/llvm/lld/lld.cpp
	mkdir -p debug
	c++ -O2 -fPIC $$(llvm-config --cxxflags) -c $< -o debug/valk-lld.o
	ar rcs $@ debug/valk-lld.o

valkexe: $(COMPILER_DEPS)
	$(VC) build . -o ./valk -vv $(FLAGS) --target win-x64 --static $(WIN_LLD_FLAGS) \
	-L toolchains/libraries/win-llvm-22-x64/lib

doc: valk
	./valk doc lib/ -o docs/api.md --markdown --no-private --target linux-x64
	./valk doc lib/ -o docs/api-full.md --markdown --no-private --full --target linux-x64

valk-profile: $(COMPILER_DEPS)
	valgrind --tool=callgrind --dump-instr=yes --simulate-cache=yes --collect-jumps=yes \
	$(VC) build . -o ./valk3 -vv $(FLAGS) $(NATIVE_LINK_FLAGS)

valkd: $(COMPILER_DEPS)
	gdb --args $(VC) build . -o ./valk2 -vv $(FLAGS) $(NATIVE_LINK_FLAGS)

static: $(COMPILER_DEPS)
	$(VC) build . -o ./valk -vv --static $(FLAGS) $(NATIVE_LINK_FLAGS) $(STATIC_LLD_FLAGS)

install: valk
	rm -rf ~/.vman/versions/${VERSION}/
	mkdir -p ~/.vman/versions/${VERSION}/
	cp ./valk ~/.vman/versions/${VERSION}/valk
	cp -r ./lib ~/.vman/versions/${VERSION}/
	cp -r ./skills ~/.vman/versions/${VERSION}/
	rm -f ~/.vman/bin/valk
	ln -s ~/.vman/versions/${VERSION}/valk ~/.vman/bin/valk

update: valk
	sudo rm -rf /opt/valk/${VERSION}/
	sudo mkdir -p /opt/valk/${VERSION}/
	sudo cp ./valk /opt/valk/${VERSION}/valk
	sudo cp -r ./lib /opt/valk/${VERSION}/

# Testing
test: $(TEST_COMPILER)
	mkdir -p ./debug
	$(TEST_COMPILER) build ./tests $(TEST_FLAGS) $(FLAGS) -o ./debug/test-core$(EXE_SUFFIX)
	./debug/test-core$(EXE_SUFFIX)

# The HTTP and TCP tests again with direct descriptors (`http.Server.direct_descriptors`, Linux only)
# Direct descriptors exist on Linux only; elsewhere this would rerun the same tests
test-http-direct: test
ifeq ($(HOST_SYSTEM),Linux)
	VALK_TEST_HTTP_DIRECT=1 ./debug/test-core$(EXE_SUFFIX) --filter Http
	VALK_TEST_HTTP_DIRECT=1 ./debug/test-core$(EXE_SUFFIX) --filter TCP
endif

# The suite again on the epoll backend (`--io epoll`, Linux only)
test-epoll: $(TEST_COMPILER)
ifeq ($(HOST_SYSTEM),Linux)
	mkdir -p ./debug
	$(TEST_COMPILER) build ./tests $(TEST_FLAGS) $(FLAGS) --io epoll -o ./debug/test-epoll$(EXE_SUFFIX)
	./debug/test-epoll$(EXE_SUFFIX)
endif

test-compile-errors: $(TEST_COMPILER)
	@VALK=$(TEST_COMPILER) ./tests/compile-errors/run.sh

test-diagnostics: $(TEST_COMPILER)
	@VALK=$(TEST_COMPILER) ./tests/diagnostics/run.sh

test-exit-code: $(TEST_COMPILER)
	@VALK=$(TEST_COMPILER) ./tests/exit-code/run.sh

test-cli: $(TEST_COMPILER)
	@VALK=$(TEST_COMPILER) ./tests/cli/run.sh

test-lsp: $(TEST_COMPILER)
	@VALK=$(TEST_COMPILER) ./tests/lsp/run.sh

test-fmt: $(TEST_COMPILER)
	@VALK=$(TEST_COMPILER) ./tests/fmt/run.sh

test-fmt-corpus: $(TEST_COMPILER)
	@VALK=$(TEST_COMPILER) ./tests/fmt/corpus.sh

test-codegen: $(TEST_COMPILER)
	@VALK=$(TEST_COMPILER) ./tests/codegen/run.sh

test-wasm: $(TEST_COMPILER)
	@VALK=$(TEST_COMPILER) bash ./tests/wasm/run.sh

test-deps: $(TEST_COMPILER)
	@VALK=$(TEST_COMPILER) ./tests/deps/run.sh

test-library: $(TEST_COMPILER)
	@VALK=$(TEST_COMPILER) ./tests/library/run.sh

test-extend-access: $(TEST_COMPILER)
	@VALK=$(TEST_COMPILER) ./tests/extend-access/run.sh

# Where `--region-report` says every object of a fixture lives
test-regions: $(TEST_COMPILER)
	@VALK=$(TEST_COMPILER) ./tests/regions/run.sh

# The suite with a collection every 512 allocations: exposes values no root names
test-gc-stress: $(TEST_COMPILER)
	mkdir -p ./debug
	$(TEST_COMPILER) build ./tests $(TEST_FLAGS) --def "GC_STRESS=1" $(FLAGS) -o ./debug/test-gc-stress$(EXE_SUFFIX)
	./debug/test-gc-stress$(EXE_SUFFIX)

# Every public method of the core collections on plain, shared and locked data
test-views: $(TEST_COMPILER)
	@python3 ./tests/views/gen.py --valk $(TEST_COMPILER) --jobs 4

# Every borrow, shared and lock rule under every syntax wrapper (see tests/probe/gen.py)
test-probe: $(TEST_COMPILER)
	@python3 ./tests/probe/gen.py --valk $(TEST_COMPILER) --jobs 4

test-doc: $(TEST_COMPILER)
	@VALK=$(TEST_COMPILER) ./tests/doc/run.sh

test-examples: $(TEST_COMPILER)
	@VALK=$(TEST_COMPILER) bash ./tests/examples/run.sh

# The public stdlib API must stay a superset of the last stable release (0.10.3)
test-api-compat: $(TEST_COMPILER)
	@VALK=$(TEST_COMPILER) bash ./tests/api-compat/run.sh

# Records the installed release STABLE as the API baseline; run after a stable release
STABLE ?= 0.10.3
api-baseline: valk
	mkdir -p ./debug
	./valk doc $(HOME)/.vman/versions/$(STABLE)/lib --stdlib $(HOME)/.vman/versions/$(STABLE)/lib -o ./debug/api-stable.json --no-private --target linux-x64
	./valk build ./tests/api-compat/check.valk -o ./debug/api-check --no-warn
	./debug/api-check --write ./tests/api-compat/baseline.json ./debug/api-stable.json

# Requires a curl built with HTTP/2 (nghttp2). It runs as part of test-all,
# which CI only executes in the linux-x64 job.
test-http2: $(TEST_COMPILER)
	@VALK=$(TEST_COMPILER) bash ./tests/http2/run.sh

test-http3: $(TEST_COMPILER)
	@VALK=$(TEST_COMPILER) bash ./tests/http3-interop/run.sh

test-all: test test-regions test-http-direct test-epoll test-compile-errors test-diagnostics test-exit-code test-cli test-lsp test-fmt test-fmt-corpus test-codegen test-wasm test-deps test-library test-extend-access test-doc test-examples test-http2 test-http3 test-api-compat test-probe

# The suites whose outcome depends on the host: the runtime, the linker and
# the CLI's path handling. The front-end suites (compile errors, formatting,
# codegen, docs, examples) behave the same on every host, so only one CI job
# runs 'test-all'.
test-native: test test-http-direct test-epoll test-library test-exit-code test-cli test-lsp test-diagnostics test-deps

bench-json: valk
	mkdir -p ./debug
	./valk build ./examples/bench/json/main.valk --release -o ./debug/bench-json
	./debug/bench-json $(BENCH_JSON_ITERATIONS)

test-release: $(TEST_COMPILER)
	mkdir -p ./debug
	$(TEST_COMPILER) build ./tests $(TEST_FLAGS) $(FLAGS) --release -o ./debug/test-release$(EXE_SUFFIX)
	./debug/test-release$(EXE_SUFFIX)

test-gc-shared-stress: valk
	mkdir -p ./debug
	./valk build ./tests/src/gc-shared.valk $(TEST_FLAGS) $(FLAGS) -o ./debug/test-gc-shared-stress
	@run=0; while [ $$run -lt 10 ]; do \
		run=$$((run + 1)); \
		echo "Shared GC stress run $$run/10"; \
		./debug/test-gc-shared-stress --filter "Shared GC:" || exit $$?; \
	done

watchtest: valk2
	./valk2 build ./tests $(TEST_FLAGS) $(FLAGS) -o ./debug/test-all -w -v

test-win: valk
	mkdir -p ./debug
	./valk build ./tests $(TEST_FLAGS) -vv -o ./debug/test-win.exe --target win-x64 $(FLAGS)
	./debug/test-win.exe

test-macos-build: valk
	mkdir -p ./debug
	./valk build ./tests $(TEST_FLAGS) -vv $(FLAGS) -o ./debug/test-macos-x64 --target macos-x64
	./valk build ./tests $(TEST_FLAGS) -vv $(FLAGS) -o ./debug/test-macos-arm64 --target macos-arm64

test-win-build: valk
	mkdir -p ./debug
	./valk build ./tests $(TEST_FLAGS) $(FLAGS) -o ./debug/test-win-x64.exe --target win-x64

# CI runs the result on an arm64 runner
test-linux-arm64-build: valk
	mkdir -p ./debug
	./valk build ./tests $(TEST_FLAGS) $(FLAGS) -o ./debug/test-linux-arm64 --target linux-arm64

test-cross-ir: valk
	mkdir -p ./debug
	./valk build ./tests $(TEST_FLAGS) $(FLAGS) -o ./debug/test-macos-x64-ir --target macos-x64 --ir --clean
	./valk build ./tests $(TEST_FLAGS) $(FLAGS) -o ./debug/test-macos-arm64-ir --target macos-arm64 --ir --clean
	./valk build ./tests $(TEST_FLAGS) $(FLAGS) -o ./debug/test-win-x64-ir --target win-x64 --ir --clean
	./valk build ./tests $(TEST_FLAGS) $(FLAGS) -o ./debug/test-linux-arm64-ir --target linux-arm64 --ir --clean

# The other targets only; the host build is what `test` already made
test-cross: valk
	mkdir -p ./debug
	./valk build ./tests $(TEST_FLAGS) -o ./debug/test-macos-x64 -vv $(FLAGS) --target macos-x64
	./valk build ./tests $(TEST_FLAGS) -o ./debug/test-macos-arm64 -vv $(FLAGS) --target macos-arm64
	./valk build ./tests $(TEST_FLAGS) -o ./debug/test-win-x64.exe -vv $(FLAGS) --target win-x64
	./valk build ./tests $(TEST_FLAGS) -o ./debug/test-linux-arm64 -vv $(FLAGS) --target linux-arm64

lint-lib: valk
	./valk build ./lib --lint

lint-lib-cross: valk
	@set -e; for target in $(BUILD_TARGETS); do \
		echo "# Lint lib ($$target)"; \
		./valk build ./lib --lint --target $$target; \
	done

# CI commands
ci-linux: $(COMPILER_DEPS)
	valk -h || true
	$(VC) build . -o ./valk -vv --static $(FLAGS) $(NATIVE_LINK_FLAGS) $(STATIC_LLD_FLAGS)

ci-macos: $(COMPILER_DEPS)
	valk -h || true
	$(VC) build . -o ./valk -vv --static $(FLAGS) $(NATIVE_LINK_FLAGS) $(STATIC_LLD_FLAGS)

ci-win: $(COMPILER_DEPS)
	~/valk-dev/valk.exe -h || echo ""
	$$HOME/valk-dev/valk.exe build . -o ./valk -vv -c --static $(FLAGS) $(WIN_LLD_FLAGS) \
	-L toolchains/libraries/win-llvm-22-x64/lib $(CI_SYSTEM_LIB_FLAGS)

# Distributions
# A release carries OpenSSL for its own platform only; the openssl-<target> packages hold the others
define keep_own_openssl
for t in $(IR_TARGETS); do [ "$$t" = "$(1)" ] || rm -f ./dist/$(1)/lib/libs/$$t/libcrypto.* ./dist/$(1)/lib/libs/$$t/libssl.*; done
endef
LINUX_ARM64_LINK := -L "toolchains/toolchains/linux-arm64/usr/lib/gcc/aarch64-linux-gnu/12/" \
	-L "toolchains/toolchains/linux-arm64/usr/lib/aarch64-linux-gnu" \
	-L "toolchains/toolchains/linux-arm64/lib/aarch64-linux-gnu" \
	-L "toolchains/libraries/linux-llvm-22-arm64/lib" \
	--sysroot toolchains/toolchains/linux-arm64 -l pthread -l dl

linux-x64: $(DIST_DEPS)
	vman use
	rm -rf dist/linux-x64/*
	mkdir -p dist/linux-x64
	$(DIST_COMP) build -o ./dist/linux-x64/valk --target linux-x64 $(FLAGS) $(DIST_FLAGS) \
	$(call lld_flags,toolchains/libraries/linux-llvm-22-x64) \
	-L "toolchains/toolchains/linux-amd64/usr/lib/gcc/x86_64-linux-gnu/12/" \
	-L "toolchains/toolchains/linux-amd64/usr/lib/x86_64-linux-gnu" \
	-L "toolchains/toolchains/linux-amd64/lib64" \
	-L "toolchains/libraries/linux-llvm-22-x64/lib" \
	--sysroot toolchains/toolchains/linux-amd64 -l pthread -l dl
	cp -r ./lib ./dist/linux-x64/
	mkdir -p ./dist/linux-x64/tools && cp -r ./tools/debug ./dist/linux-x64/tools/
	cp -r ./skills ./dist/linux-x64/
	$(call keep_own_openssl,linux-x64)
	cd ./dist/linux-x64/ && rm -f ../valk-$(VERSION)-linux-x64.tar.gz
	cd ./dist/linux-x64/ && tar -czf  ../valk-$(VERSION)-linux-x64.tar.gz valk lib tools skills
linux-arm64: $(DIST_DEPS)
	vman use
	rm -rf dist/linux-arm64/*
	mkdir -p dist/linux-arm64
	$(DIST_COMP) build -o ./dist/linux-arm64/valk --target linux-arm64 $(FLAGS) $(DIST_FLAGS) $(LINUX_ARM64_LINK) \
	$(call lld_flags,toolchains/libraries/linux-llvm-22-arm64)
	cp -r ./lib ./dist/linux-arm64/
	mkdir -p ./dist/linux-arm64/tools && cp -r ./tools/debug ./dist/linux-arm64/tools/
	cp -r ./skills ./dist/linux-arm64/
	$(call keep_own_openssl,linux-arm64)
	cd ./dist/linux-arm64/ && rm -f ../valk-$(VERSION)-linux-arm64.tar.gz
	cd ./dist/linux-arm64/ && tar -czf  ../valk-$(VERSION)-linux-arm64.tar.gz valk lib tools skills
macos-x64: $(DIST_DEPS)
	vman use
	rm -rf dist/macos-x64/*
	mkdir -p dist/macos-x64
	$(DIST_COMP) build -o ./dist/macos-x64/valk --target macos-x64 $(FLAGS) $(DIST_FLAGS) \
	--sysroot toolchains/toolchains/macos-11-3 \
	-L toolchains/libraries/macos-llvm-22-x64/lib $(call lld_flags,toolchains/libraries/macos-llvm-22-x64)
	cp -r ./lib ./dist/macos-x64/
	mkdir -p ./dist/macos-x64/tools && cp -r ./tools/debug ./dist/macos-x64/tools/
	cp -r ./skills ./dist/macos-x64/
	$(call keep_own_openssl,macos-x64)
	cd ./dist/macos-x64/ && rm -f ../valk-$(VERSION)-macos-x64.tar.gz
	cd ./dist/macos-x64/ && tar -czf  ../valk-$(VERSION)-macos-x64.tar.gz valk lib tools skills
macos-arm64: $(DIST_DEPS)
	vman use
	rm -rf dist/macos-arm64/*
	mkdir -p dist/macos-arm64
	$(DIST_COMP) build -o ./dist/macos-arm64/valk --target macos-arm64 $(FLAGS) $(DIST_FLAGS) \
	--sysroot toolchains/toolchains/macos-11-3 \
	-L toolchains/libraries/macos-llvm-22-arm64/lib $(call lld_flags,toolchains/libraries/macos-llvm-22-arm64)
	cp -r ./lib ./dist/macos-arm64/
	mkdir -p ./dist/macos-arm64/tools && cp -r ./tools/debug ./dist/macos-arm64/tools/
	cp -r ./skills ./dist/macos-arm64/
	$(call keep_own_openssl,macos-arm64)
	cd ./dist/macos-arm64/ && rm -f ../valk-$(VERSION)-macos-arm64.tar.gz
	cd ./dist/macos-arm64/ && tar -czf  ../valk-$(VERSION)-macos-arm64.tar.gz valk lib tools skills
win-x64: $(DIST_DEPS)
	vman use
	rm -rf dist/win-x64/*
	mkdir -p dist/win-x64
	$(DIST_COMP) build -o ./dist/win-x64/valk --target win-x64 $(FLAGS) $(DIST_FLAGS) $(WIN_LLD_FLAGS) \
	--sysroot toolchains/toolchains/win-sdk-x64 \
	-L toolchains/toolchains/win-sdk-x64/Lib/10.0.22621.0/um/x64 \
	-L toolchains/toolchains/win-sdk-x64/MSVC/14.36.32532/lib/x64 \
	-L toolchains/libraries/win-llvm-22-x64/lib
	cp -r ./lib ./dist/win-x64/
	mkdir -p ./dist/win-x64/tools && cp -r ./tools/debug ./dist/win-x64/tools/
	cp -r ./skills ./dist/win-x64/
	$(call keep_own_openssl,win-x64)
# Windows uses LLVM's linker, which also writes archives when called with `/lib`.
	$(if $(WIN_LLD_FLAGS),,cp ./toolchains/libraries/win-llvm-22-x64/lld.exe ./dist/win-x64/lld-link.exe)
	cd ./dist/win-x64/ && rm -f  ../valk-$(VERSION)-win-x64.zip
	cd ./dist/win-x64/ && zip -r ../valk-$(VERSION)-win-x64.zip valk.exe lib tools skills $(if $(WIN_LLD_FLAGS),,lld-link.exe)

ir: $(DIST_DEPS)
	vman use
	rm -rf dist/ir/*
	mkdir -p $(addprefix dist/ir/libs/,$(IR_TARGETS))
	@for target in $(IR_TARGETS); do \
		$(DIST_COMP) build -o ./dist/ir/valk-$$target.ll --target $$target \
			$(FLAGS) $(DIST_FLAGS) --ir || exit $$?; \
		cp ./lib/libs/$$target/valk-stack-swap.o ./dist/ir/libs/$$target/ || exit $$?; \
	done
	cp ./misc/dist/ir/build-* ./dist/ir/
	chmod +x ./dist/ir/build-*.sh
	cd ./dist/ir/ && rm -f ../valk-$(VERSION)-ir.tar.gz
	cd ./dist/ir/ && tar -czf ../valk-$(VERSION)-ir.tar.gz *.ll build-* libs

dist-all: win-x64 linux-x64 linux-arm64 macos-x64 macos-arm64 ir

# Toolchains for building distributions
toolchains:
	chmod +x ./misc/toolchains/setup.sh
	./misc/toolchains/setup.sh

asm:
	clang-22 -c ./misc/asm/coro/x64.s --target=x86_64-pc-linux-gnu -o ./lib/libs/linux-x64/valk-stack-swap.o
	clang-22 -c ./misc/asm/coro/x64.s --target=x86_64-apple-darwin -o ./lib/libs/macos-x64/valk-stack-swap.o
	clang-22 -c ./misc/asm/coro/x64-win.s --target=x86_64-pc-windows-msvc -o ./lib/libs/win-x64/valk-stack-swap.o
	clang-22 -c ./misc/asm/coro/arm64.s --target=arm64-apple-darwin -o ./lib/libs/macos-arm64/valk-stack-swap.o
	clang-22 -c ./misc/asm/coro/arm64-linux.s --target=aarch64-linux-gnu -o ./lib/libs/linux-arm64/valk-stack-swap.o

# Drops CodeView debug info from the Windows static libraries (60 MB -> 23 MB); run after replacing them
strip-win-libs:
	for f in ./lib/libs/win-x64/lib*.lib; do llvm-objcopy --strip-debug "$$f" "$$f.tmp" && mv "$$f.tmp" "$$f"; done

# Misc
clean:
	rm -f ./valk
	rm -f ./valk2
	rm -f ./valk3

.PHONY: \
	valk2 valk3 \
	asm ci-linux ci-macos ci-win clean dist-all doc install ir \
	linux-arm64 linux-x64 macos-arm64 macos-x64 static toolchains update valkd valkexe \
	valk-profile valkvg watchtest win-x64 \
	test test-all test-examples test-http2 test-api-compat api-baseline test-compile-errors test-cross test-cross-ir test-diagnostics \
	test-exit-code test-fmt test-fmt-corpus test-gc-shared-stress test-lsp \
	test-macos-build test-release test-win test-win-build
