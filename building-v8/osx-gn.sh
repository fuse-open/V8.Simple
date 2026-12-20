#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd "$(dirname "$0")" && pwd)"
repo_dir="$(cd "$script_dir/.." && pwd)"
v8_dir="${V8_SOURCE_DIR:-$script_dir/v8-15}"
requested_arch="${1:-$(uname -m)}"
is_debug="${V8_IS_DEBUG:-false}"
gn_tool="${GN:-$script_dir/depot_tools/gn}"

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

build_arch() {
  local arch="$1"
  local macho_arch="$arch"
  local configuration=release
  local stage_root="$repo_dir/deps/libs/osx"

  if [[ "$is_debug" == true ]]; then
    configuration=debug
    stage_root="$repo_dir/deps/libs/osx-debug"
  fi
  local out_dir="$v8_dir/out.gn/$arch.$configuration"
  local archive="$out_dir/obj/libv8_monolith.a"

  if [[ "$arch" == x64 ]]; then
    macho_arch=x86_64
  fi

  (cd "$v8_dir" && "$gn_tool" gen "$out_dir" --args="target_os=\"mac\" target_cpu=\"$arch\" is_debug=$is_debug is_component_build=false v8_monolithic=true v8_use_external_startup_data=false v8_enable_i18n_support=false v8_enable_temporal_support=false v8_enable_sandbox=false v8_generate_external_defines_header=true cppgc_enable_object_section_gcinfo=false use_allocator_shim=false use_custom_libcxx=false use_custom_libcxx_for_host=false mac_deployment_target=\"11.0\" treat_warnings_as_errors=false")
  if [[ "${V8_GEN_ONLY:-false}" == true ]]; then
    return
  fi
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
