#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd "$(dirname "$0")" && pwd)"
repo_dir="$(cd "$script_dir/.." && pwd)"
v8_dir="${V8_SOURCE_DIR:-$script_dir/v8-new}"
requested_arch="${1:-$(uname -m)}"
is_debug="${V8_IS_DEBUG:-false}"
gn_tool="${GN:-$script_dir/gn}"

case "$requested_arch" in
  arm64|x64|universal) ;;
  x86_64) requested_arch=x64 ;;
  *) echo "Usage: $0 [arm64|x64|universal]" >&2; exit 2 ;;
esac

[[ -f "$v8_dir/BUILD.gn" ]] || { echo "V8 source missing at $v8_dir. Run building-v8/fetch.sh." >&2; exit 1; }
[[ -x "$gn_tool" ]] || { echo "Missing GN at $gn_tool. Run building-v8/fetch.sh or set GN." >&2; exit 1; }
for tool in ninja lipo; do
  command -v "$tool" >/dev/null || { echo "Missing build tool: $tool" >&2; exit 1; }
done

# V8 8.9 build scripts need Python 3.9 on current macOS systems.
if [[ -x /usr/bin/python3 ]]; then
  python_dir="$(mktemp -d)"
  printf '#!/bin/sh\nexec /usr/bin/python3 "$@"\n' > "$python_dir/python"
  chmod +x "$python_dir/python"
  export PATH="$python_dir:$PATH"
  trap 'rm -rf "$python_dir"' EXIT
fi

build_arch() {
  local arch="$1"
  local macho_arch="$arch"
  local configuration=release
  local stage_root="$repo_dir/deps/libs/osx"
  local clang_path="$(xcode-select -p)/Toolchains/XcodeDefault.xctoolchain/usr"

  if [[ "$is_debug" == true ]]; then
    configuration=debug
    stage_root="$repo_dir/deps/libs/osx-debug"
  fi
  local out_dir="$v8_dir/out.gn/$arch.$configuration"
  local archive="$out_dir/obj/libv8_monolith.a"

  if [[ "$arch" == x64 ]]; then
    macho_arch=x86_64
  fi

  (cd "$v8_dir" && "$gn_tool" gen "$out_dir" --args="target_cpu=\"$arch\" is_debug=$is_debug is_component_build=false v8_monolithic=true v8_use_external_startup_data=false v8_enable_i18n_support=false use_custom_libcxx=false clang_use_chrome_plugins=false clang_base_path=\"$clang_path\" mac_deployment_target=\"11.0\" treat_warnings_as_errors=false")
  ninja -C "$out_dir" -j "${V8_JOBS:-4}" v8_monolith
  lipo -verify_arch "$macho_arch" "$archive"
  mkdir -p "$stage_root/$arch"
  rm -f "$stage_root/$arch/libv8_monolith.a"
  ln -s "$archive" "$stage_root/$arch/libv8_monolith.a"
}

if [[ "$requested_arch" == universal ]]; then
  build_arch arm64
  build_arch x64
else
  build_arch "$requested_arch"
fi
