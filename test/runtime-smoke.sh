#!/bin/bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
install=$(cd "${1:-$root}" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
export HOME="$work" XDG_CONFIG_HOME="$work/config" XDG_CACHE_HOME="$work/cache" XDG_DATA_HOME="$work/data"
unset ELECTRON_RUN_AS_NODE ELECTRON_BASE_APP_PATH NODE_PATH
cd "$work"
ELECTRON_RUN_AS_NODE=1 timeout 45 "$install/electron/electron" "$root/test/runtime-smoke.js" "$install"
for action in open preview; do
  timeout 15 "$install/bin/wechat-devtools-cli" "$action" --help > help.txt
  grep -q "cli $action" help.txt
done
"$install/resources/app.asar.unpacked/node_modules/@vscode/ripgrep/bin/rg" 'cli preview' help.txt
