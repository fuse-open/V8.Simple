#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"
v8_dir="${V8_SOURCE_DIR:-$PWD/building-v8/v8-15}"
ndk_dir="${ANDROID_NDK_HOME:-${ANDROID_NDK_ROOT:-$v8_dir/third_party/android_toolchain/ndk}}"
arch="${1:-arm64}"
api="${ANDROID_API:-29}"

case "$arch" in
  arm64) abi=arm64-v8a; triple=aarch64-linux-android ;;
  x64) abi=x86_64; triple=x86_64-linux-android ;;
  *) echo "Usage: $0 [arm64|x64]" >&2; exit 2 ;;
esac
[[ "$(uname -s)" == Linux ]] || { echo "V8 15 supports Android builds only on Linux hosts." >&2; exit 1; }
[[ -d "$ndk_dir" ]] || { echo "Set ANDROID_NDK_HOME to an installed Android NDK." >&2; exit 1; }
ndk_host=linux-x86_64
clang="$v8_dir/third_party/llvm-build/Release+Asserts/bin/clang++"
sysroot="$ndk_dir/toolchains/llvm/prebuilt/$ndk_host/sysroot"
[[ -x "$clang" ]] || { echo "V8 Clang missing: $clang" >&2; exit 1; }
[[ -d "$sysroot/usr/include/c++/v1" ]] || { echo "NDK sysroot missing: $sysroot" >&2; exit 1; }
archive="deps/libs/android/$abi/libv8_monolith.a"
[[ -f "$archive" ]] || { echo "Missing $archive. Run building-v8/android-gn.sh $arch first." >&2; exit 1; }
generated_headers="$v8_dir/out.gn/android-$arch.release/gen/include"
[[ -f "$generated_headers/v8-gn.h" ]] || { echo "Missing $generated_headers/v8-gn.h. Run building-v8/android-gn.sh $arch first." >&2; exit 1; }

mkdir -p "obj/android-$arch" "lib/android-$arch"
"$clang" --target="$triple$api" --sysroot="$sysroot" \
  -nostdinc++ -isystem "$sysroot/usr/include/c++/v1" \
  -std=c++20 -fexceptions -fno-rtti -fPIC -Oz \
  -fvisibility=hidden -fvisibility-inlines-hidden -DBUILDING_DLL \
  -DV8_GN_HEADER -I"$generated_headers" -I"$v8_dir" -I"$v8_dir/include" \
  -c V8Simple.cpp -o "obj/android-$arch/V8Simple.o"
"$clang" --target="$triple$api" --sysroot="$sysroot" \
  -shared -Wl,--gc-sections -Wl,-soname,libV8Simple.so \
  "obj/android-$arch/V8Simple.o" -Wl,--whole-archive "$archive" \
  -Wl,--no-whole-archive -ldl -llog -latomic \
  -o "lib/android-$arch/libV8Simple.so"
echo "Built lib/android-$arch/libV8Simple.so (ABI $abi)"
