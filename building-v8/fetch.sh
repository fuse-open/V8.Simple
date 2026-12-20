#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"
version="$(cat V8_VERSION)"
target="${1:-host}"
case "$target" in
  host|android) ;;
  *) echo "Usage: $0 [android]" >&2; exit 2 ;;
esac
if [[ "$target" == android && "$(uname -s)" != Linux ]]; then
  echo "V8 15 supports Android builds only on Linux hosts." >&2
  exit 1
fi

if [[ ! -d depot_tools ]]; then
  git clone --depth 1 https://chromium.googlesource.com/chromium/tools/depot_tools.git
fi
export PATH="$PWD/depot_tools:$PATH"

if [[ ! -d v8-15/.git ]]; then
  git clone --depth 1 --branch "$version" \
    https://chromium.googlesource.com/v8/v8.git v8-15
fi

if [[ -n "$(git -C v8-15 status --porcelain)" ]]; then
  echo "v8-15 has local changes; preserve or remove them before updating." >&2
  exit 1
fi
git -C v8-15 fetch --depth 1 origin "refs/tags/$version:refs/tags/$version"
git -C v8-15 checkout --detach "refs/tags/$version"
gclient config --name v8-15 https://chromium.googlesource.com/v8/v8.git
sync_args=(--no-history --revision "v8-15@$version")
if [[ "$target" == android ]]; then
  printf '\ntarget_os = ["android"]\n' >> .gclient
  sync_args+=(--deps=android)
fi
gclient sync "${sync_args[@]}"
echo "V8 $version source is ready in building-v8/v8-15."
