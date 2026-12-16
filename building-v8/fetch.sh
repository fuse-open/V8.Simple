#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"
version="$(cat V8_VERSION)"
target="${1:-host}"
case "$target" in
  host|android) ;;
  *) echo "Usage: $0 [android]" >&2; exit 2 ;;
esac

if [[ ! -d depot_tools ]]; then
  git clone --depth 1 https://chromium.googlesource.com/chromium/tools/depot_tools.git
fi
export PATH="$PWD/depot_tools:$PATH"

case "$(uname -s):$(uname -m)" in
  Darwin:arm64)
    cipd install gn/gn/mac-arm64 \
      HiozKnToPaiTW0ZEqC0tdRiTZWM23zXriQ4r_e7is5YC -root "$PWD" ;;
  Darwin:x86_64)
    cipd install gn/gn/mac-amd64 \
      git_revision:595e3be7c8381d4eeefce62a63ec12bae9ce5140 -root "$PWD" ;;
  Linux:x86_64)
    cipd install gn/gn/linux-amd64 \
      git_revision:595e3be7c8381d4eeefce62a63ec12bae9ce5140 -root "$PWD" ;;
  *) echo "Unsupported build host: $(uname -s) $(uname -m)" >&2; exit 1 ;;
esac

if [[ ! -d v8-new ]]; then
  git clone --depth 1 --branch "$version" \
    https://chromium.googlesource.com/v8/v8.git v8-new
fi

if [[ -d v8-new/third_party/zlib ]] &&
   { [[ "$target" != android ]] || [[ -f v8-new/third_party/android_ndk/BUILD.gn ]]; } &&
   [[ "$(git -C v8-new rev-parse HEAD)" == "$(git -C v8-new rev-parse "refs/tags/$version")" ]] &&
   git -C v8-new apply --reverse --check "$PWD/v8-8.9-macos.patch" 2>/dev/null &&
   { [[ "$target" != android ]] || git -C v8-new apply --reverse --check "$PWD/v8-8.9-android-ndk30.patch" 2>/dev/null; } &&
   git -C v8-new/build apply --reverse --check "$PWD/v8-8.9-android-host.patch" 2>/dev/null &&
   git -C v8-new/third_party/zlib apply --reverse --check "$PWD/v8-8.9-zlib.patch" 2>/dev/null; then
  echo "V8 $version source and patches are ready."
  exit 0
fi

if git -C v8-new apply --reverse --check "$PWD/v8-8.9-macos.patch" 2>/dev/null; then
  git -C v8-new apply --reverse "$PWD/v8-8.9-macos.patch"
fi
if git -C v8-new apply --reverse --check "$PWD/v8-8.9-android-ndk30.patch" 2>/dev/null; then
  git -C v8-new apply --reverse "$PWD/v8-8.9-android-ndk30.patch"
fi
if git -C v8-new/build apply --reverse --check "$PWD/v8-8.9-android-host.patch" 2>/dev/null; then
  git -C v8-new/build apply --reverse "$PWD/v8-8.9-android-host.patch"
fi
if [[ -d v8-new/third_party/zlib ]] && git -C v8-new/third_party/zlib apply --reverse --check "$PWD/v8-8.9-zlib.patch" 2>/dev/null; then
  git -C v8-new/third_party/zlib apply --reverse "$PWD/v8-8.9-zlib.patch"
fi
git -C v8-new fetch --depth 1 origin "refs/tags/$version:refs/tags/$version"
git -C v8-new checkout --detach "refs/tags/$version"
gclient config --name v8-new https://chromium.googlesource.com/v8/v8.git
sync_args=(--ignore-dep-type=cipd --nohooks --no-history --revision "v8-new@$version")
if [[ "$target" == android ]]; then
  sync_args+=(--deps=android)
fi
gclient sync "${sync_args[@]}"
git -C v8-new apply "$PWD/v8-8.9-macos.patch"
if [[ "$target" == android ]]; then
  git -C v8-new apply "$PWD/v8-8.9-android-ndk30.patch"
fi
git -C v8-new/build apply "$PWD/v8-8.9-android-host.patch"
git -C v8-new/third_party/zlib apply "$PWD/v8-8.9-zlib.patch"
