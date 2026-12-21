#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd "$(dirname "$0")" && pwd)"
v8_dir="${V8_SOURCE_DIR:-$script_dir/v8-15}"
gn_tool="${GN:-$script_dir/depot_tools/gn}"
ndk_dir="${ANDROID_NDK_HOME:-${ANDROID_NDK_ROOT:-$v8_dir/third_party/android_toolchain/ndk}}"
arch="${1:-arm64}"
api="${ANDROID_API:-29}"

case "$arch" in
  arm64) abi=arm64-v8a ;;
  x64) abi=x86_64 ;;
  *) echo "Usage: $0 [arm64|x64]" >&2; exit 2 ;;
esac

[[ "$(uname -s)" == Linux ]] || { echo "V8 15 supports Android builds only on Linux hosts." >&2; exit 1; }
[[ -f "$v8_dir/BUILD.gn" ]] || { echo "Run building-v8/fetch.sh android first." >&2; exit 1; }
[[ -x "$gn_tool" ]] || { echo "Missing GN: $gn_tool" >&2; exit 1; }
[[ -d "$ndk_dir" ]] || { echo "Set ANDROID_NDK_HOME to an installed Android NDK." >&2; exit 1; }
command -v ninja >/dev/null || { echo "Ninja is required." >&2; exit 1; }

ndk_host=linux-x86_64
clang_dir="$ndk_dir/toolchains/llvm/prebuilt/$ndk_host"
[[ -d "$clang_dir/sysroot/usr/include" ]] || { echo "NDK sysroot missing: $clang_dir" >&2; exit 1; }
out_dir="$v8_dir/out.gn/android-$arch.release"
(cd "$v8_dir" && "$gn_tool" gen "$out_dir" --args="target_os=\"android\" target_cpu=\"$arch\" is_debug=false is_component_build=false v8_monolithic=true v8_use_external_startup_data=false v8_enable_i18n_support=false v8_enable_temporal_support=false v8_enable_sandbox=false v8_generate_external_defines_header=true use_allocator_shim=false android_ndk_root=\"$ndk_dir\" android_ndk_api_level=$api use_custom_libcxx=false use_custom_libcxx_for_host=false treat_warnings_as_errors=false")
if [[ "${V8_GEN_ONLY:-false}" == true ]]; then
  exit 0
fi
ninja -C "$out_dir" -j "${V8_JOBS:-4}" v8_monolith

archive="$out_dir/obj/libv8_monolith.a"
[[ -f "$archive" ]] || { echo "V8 archive missing: $archive" >&2; exit 1; }
stage_dir="$script_dir/../deps/libs/android/$abi"
mkdir -p "$stage_dir"
ln -sfn "$archive" "$stage_dir/libv8_monolith.a"
echo "Staged $stage_dir/libv8_monolith.a"
