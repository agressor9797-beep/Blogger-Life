#!/bin/bash
set -eu
cd "$(dirname "$0")/core"
out=../project/native
mkdir -p "$out"
target=${CARGO_TARGET_DIR:-target}
cargo build --locked --release
cp "$target/release/libatelier85.so" "$out/libatelier85.linux.so"
bin="$ANDROID_NDK_HOME/toolchains/llvm/prebuilt/linux-x86_64/bin"
export CARGO_TARGET_AARCH64_LINUX_ANDROID_LINKER="$bin/aarch64-linux-android24-clang"
export CARGO_TARGET_ARMV7_LINUX_ANDROIDEABI_LINKER="$bin/armv7a-linux-androideabi24-clang"
export RUSTC_WRAPPER="$PWD/../layout.py"
for arch in aarch64-linux-android armv7-linux-androideabi; do
 RUSTFLAGS="-C link-arg=-Wl,-z,max-page-size=16384 -C link-arg=-Wl,-z,defs" cargo build --locked --release --target "$arch"
 cp "$target/$arch/release/libatelier85.so" "$out/libatelier85.$arch.so"
done
