#!/usr/bin/env bash
set -euo pipefail
V8_IS_DEBUG=true exec "$(dirname "$0")/osx-gn.sh" "$@"
