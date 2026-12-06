
SCRIPT_DIR=$( cd -- "$( dirname -- "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )
DIST_DIR=$( cd -- "$SCRIPT_DIR/../.." &> /dev/null && pwd )/toolchains
TC_DIR="$DIST_DIR/toolchains"
LIB_DIR="$DIST_DIR/libraries"

mkdir -p $TC_DIR
mkdir -p $LIB_DIR

MAC_ANY="$TC_DIR/macos-11-3"
LLVM_MAC_ARM64="$LIB_DIR/macos-llvm-22-arm64"

if [ ! -d "$MAC_ANY" ]; then
	echo "Download macos toolchain"
	cd $TC_DIR
	wget "https://files.valk-cdn.dev/toolchains/macos-sdk-11-3.tar.xz"
	tar -xf "macos-sdk-11-3.tar.xz"
	rm "macos-sdk-11-3.tar.xz"
	mv "MacOSX11.3.sdk" "macos-11-3" 
fi

# Older downloads have no lld or WebAssembly target
if [ ! -f "$LLVM_MAC_ARM64/lib/libLLVMWebAssemblyCodeGen.a" ]; then
	echo "Download LLVM macos arm64"
	rm -rf "$LLVM_MAC_ARM64"
	cd $LIB_DIR
	wget "https://files.valk-cdn.dev/toolchains/macos-llvm-22-arm64.tar.gz"
	tar -xf "macos-llvm-22-arm64.tar.gz"
	rm "macos-llvm-22-arm64.tar.gz"
fi
