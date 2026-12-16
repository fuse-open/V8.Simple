#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"
v8_dir="${V8_SOURCE_DIR:-$PWD/building-v8/v8-new}"
ndk_dir="${ANDROID_NDK_HOME:-${ANDROID_NDK_ROOT:-}}"
arch="${1:-arm64}"
api="${ANDROID_API:-21}"

case "$arch" in
  arm64) abi=arm64-v8a; triple=aarch64-linux-android; cpu_flags=(-DV8_COMPRESS_POINTERS -DV8_31BIT_SMIS_ON_64BIT_ARCH -DCPPGC_CAGED_HEAP) ;;
  arm) abi=armeabi-v7a; triple=armv7a-linux-androideabi; cpu_flags=() ;;
  *) echo "Usage: $0 [arm64|arm]" >&2; exit 2 ;;
esac
[[ -d "$ndk_dir" ]] || { echo "Set ANDROID_NDK_HOME to an installed Android NDK." >&2; exit 1; }
case "$(uname -s)" in
  Darwin) ndk_host=darwin-x86_64 ;;
  Linux) ndk_host=linux-x86_64 ;;
  *) echo "Android build requires macOS or Linux." >&2; exit 1 ;;
esac
clang="$ndk_dir/toolchains/llvm/prebuilt/$ndk_host/bin/$triple$api-clang++"
[[ -x "$clang" ]] || { echo "NDK compiler missing: $clang" >&2; exit 1; }
archive="deps/libs/android/$abi/libv8_monolith.a"
[[ -f "$archive" ]] || { echo "Missing $archive. Run building-v8/android-gn.sh $arch first." >&2; exit 1; }

mkdir -p "obj/android-$abi" "lib/android-$abi"
"$clang" -std=c++17 -fexceptions -fno-rtti -fPIC -Oz \
  -fvisibility=hidden -fvisibility-inlines-hidden -DBUILDING_DLL \
  "${cpu_flags[@]}" -I"$v8_dir" -I"$v8_dir/include" \
  -c V8Simple.cpp -o "obj/android-$abi/V8Simple.o"
"$clang" -shared -Wl,--gc-sections -Wl,-soname,libV8Simple.so \
  "obj/android-$abi/V8Simple.o" -Wl,--whole-archive "$archive" \
  -Wl,--no-whole-archive -ldl -llog -latomic \
  -o "lib/android-$abi/libV8Simple.so"
echo "Built lib/android-$abi/libV8Simple.so"
