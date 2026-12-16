#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd "$(dirname "$0")" && pwd)"
v8_dir="${V8_SOURCE_DIR:-$script_dir/v8-new}"
gn_tool="${GN:-$script_dir/gn}"
ndk_dir="${ANDROID_NDK_HOME:-${ANDROID_NDK_ROOT:-}}"
sdk_dir="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-}}"
arch="${1:-arm64}"

case "$arch" in
  arm64) abi=arm64-v8a ;;
  arm) abi=armeabi-v7a ;;
  *) echo "Usage: $0 [arm64|arm]" >&2; exit 2 ;;
esac

[[ -f "$v8_dir/BUILD.gn" ]] || { echo "Run building-v8/fetch.sh android first." >&2; exit 1; }
[[ -f "$v8_dir/third_party/android_ndk/BUILD.gn" ]] || { echo "Run building-v8/fetch.sh android first." >&2; exit 1; }
[[ -x "$gn_tool" ]] || { echo "Missing GN: $gn_tool" >&2; exit 1; }
[[ -d "$ndk_dir" ]] || { echo "Set ANDROID_NDK_HOME to an installed Android NDK." >&2; exit 1; }
[[ -d "$sdk_dir" ]] || { echo "Set ANDROID_HOME to an installed Android SDK." >&2; exit 1; }
command -v ninja >/dev/null || { echo "Ninja is required." >&2; exit 1; }

# V8 8.9's helper scripts expect the system Python shipped with macOS.
if [[ "$(uname -s)" == Darwin && -x /usr/bin/python3 ]]; then
  python_dir="$(mktemp -d)"
  printf '#!/bin/sh\nexec /usr/bin/python3 "$@"\n' > "$python_dir/python"
  chmod +x "$python_dir/python"
  export PATH="$python_dir:$PATH"
  trap 'rm -rf "$python_dir"' EXIT
fi

case "$(uname -s)" in
  Darwin) ndk_host=darwin-x86_64 ;;
  Linux) ndk_host=linux-x86_64 ;;
  *) echo "Android build requires macOS or Linux." >&2; exit 1 ;;
esac
clang_dir="$ndk_dir/toolchains/llvm/prebuilt/$ndk_host"
[[ -x "$clang_dir/bin/clang++" ]] || { echo "NDK clang++ missing: $clang_dir" >&2; exit 1; }
if [[ "$(uname -s)" == Darwin ]]; then
  host_clang_dir="$(xcode-select -p)/Toolchains/XcodeDefault.xctoolchain/usr"
else
  host_clang_dir="$(dirname "$(dirname "$(command -v clang++)")")"
fi

snapshot_arg=""
if [[ "$(uname -s):$(uname -m)" == Darwin:arm64 ]]; then
  snapshot_arg=' v8_snapshot_toolchain="//build/toolchain/mac:clang_arm64"'
fi
out_dir="$v8_dir/out.gn/android-$arch.release"
"$gn_tool" gen "$out_dir" --root="$v8_dir" --args="target_os=\"android\" target_cpu=\"$arch\" is_debug=false is_component_build=false v8_monolithic=true v8_use_external_startup_data=false v8_enable_i18n_support=false android_ndk_root=\"$ndk_dir\" android_sdk_root=\"$sdk_dir\" clang_base_path=\"$host_clang_dir\" use_custom_libcxx=false clang_use_chrome_plugins=false treat_warnings_as_errors=false$snapshot_arg"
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
