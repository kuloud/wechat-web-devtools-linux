#!/bin/bash
set -euo pipefail
root=$(cd "$(dirname "$0")/../.." && pwd)
addon=$1
shift
arch=$(node "$root/tools/parse-config.js" --get-arch "$@")
version=$(node "$root/tools/parse-config.js" --get-electron-version "$@")
gyp="$root/tools/runtime/node_modules/.bin/node-gyp"
cd "$addon"
# Use the host OpenSSL development package on Linux. Avoid nodegit's
# independent OpenSSL download and its additional proxy bootstrap.
if [[ "$addon" == nodegit ]]; then
  export npm_config_openssl_dir="${npm_config_openssl_dir:-/usr}"
fi
args=(--target="$version" --arch="$arch" --target_arch="$arch" --target_platform=linux --openssl_fips='')
if [[ -n "${ELECTRON_HEADERS_DIR:-}" ]]; then
  args+=(--nodedir="$ELECTRON_HEADERS_DIR")
else
  args+=(--dist-url=https://electronjs.org/headers)
fi
"$gyp" configure "${args[@]}"
"$gyp" build -j "${JOBS:-$(nproc)}"
