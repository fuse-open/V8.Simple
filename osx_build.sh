#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"
v8_dir="${V8_SOURCE_DIR:-$PWD/building-v8/v8-new}"

requested_arch="${1:-$(uname -m)}"
case "$requested_arch" in
  arm64|x64|universal) ;;
  x86_64) requested_arch=x64 ;;
  *) echo "Usage: $0 [arm64|x64|universal]" >&2; exit 2 ;;
esac

build_arch() {
  local arch="$1"
  local lib_dir="deps/libs/osx/$arch"
  local output_dir="lib/osx-$arch"
  local archive="$lib_dir/libv8_monolith.a"
  local macho_arch="$arch"

  if [[ "$arch" == x64 ]]; then
    macho_arch=x86_64
  fi

  if [[ ! -f "$archive" ]]; then
    echo "Missing $archive. Run building-v8/osx-gn.sh $arch first." >&2
    exit 1
  fi
  lipo -verify_arch "$macho_arch" "$archive"

  mkdir -p "$output_dir" "obj/osx-$arch"
  clang++ -std=c++17 -fexceptions -fno-rtti -fPIC -Oz -arch "$macho_arch" \
    -fvisibility=hidden -fvisibility-inlines-hidden -DBUILDING_DLL \
    -DV8_COMPRESS_POINTERS -DV8_31BIT_SMIS_ON_64BIT_ARCH -DCPPGC_CAGED_HEAP \
    -I"$v8_dir" -I"$v8_dir/include" \
    -c V8Simple.cpp -o "obj/osx-$arch/V8Simple.o"
  clang++ -arch "$macho_arch" -dynamiclib -Wl,-dead_strip \
    -Wl,-install_name,@rpath/libV8Simple.dylib \
    "obj/osx-$arch/V8Simple.o" -Wl,-force_load,"$archive" \
    -o "$output_dir/libV8Simple.dylib"
  lipo -verify_arch "$macho_arch" "$output_dir/libV8Simple.dylib"
}

if [[ "$requested_arch" == universal ]]; then
  build_arch arm64
  build_arch x64
  lipo -create lib/osx-arm64/libV8Simple.dylib lib/osx-x64/libV8Simple.dylib \
    -output lib/libV8Simple.dylib
else
  build_arch "$requested_arch"
  cp "lib/osx-$requested_arch/libV8Simple.dylib" lib/libV8Simple.dylib
fi

dotnet build V8Simple.net.csproj -c Release -o lib
echo "Built lib/libV8Simple.dylib and lib/V8Simple.net.dll"
