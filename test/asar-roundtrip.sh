#!/bin/bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/tools" "$work/resources/app"
cp "$root/tools/asar-helper.sh" "$work/tools/"
ln -s "$root/tools/runtime" "$work/tools/runtime"
cd "$work/resources"
printf '{}\n' > app/package.json
printf 'test\n' > app/main.js
programs=(wcc-exec/wcc wcc-exec/wcsc @vscode/ripgrep/bin/rg)
for program in "${programs[@]}"; do
  mkdir -p "app/node_modules/$(dirname "$program")"
  printf 'test\n' > "app/node_modules/$program"
done
bash ../tools/asar-helper.sh pack
bash ../tools/asar-helper.sh unpack
grep -qx test app/main.js
bash ../tools/asar-helper.sh pack
test -f app.asar.unpacked/package.json
for program in "${programs[@]}"; do
  test -x "app.asar.unpacked/node_modules/$program"
done
