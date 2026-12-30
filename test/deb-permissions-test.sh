#!/bin/bash
# Inspect actual distribution files in a temporary directory, never install them.
set -euo pipefail
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cd "${1:-tmp/build}"
shopt -s nullglob
debs=(*.deb)
[[ ${#debs[@]} == 2 ]]
for deb in "${debs[@]}"; do
  package=$(dpkg-deb -f "$deb" Package)
  [[ $(dpkg-deb -f "$deb" Architecture) == amd64 ]]
  deps=$(dpkg-deb -f "$deb" Depends)
  [[ "$deps" == *libgtk-3* && "$deps" == *libc6* && "$deps" == *libnss3* ]]
  target="$work/$package"
  dpkg-deb --raw-extract "$deb" "$target"
  dpkg-deb --contents "$deb" > "$work/contents"
  awk '$2 != "root/root" {print; bad=1} END {exit bad}' "$work/contents"
  (cd "$target" && md5sum --quiet -c DEBIAN/md5sums)
  case "$package" in
    wechat-devtools-linux)
      [[ ! -e "$target/opt" ]]
      runtime="$target/usr/lib/$package"
      desktop="$target/usr/share/applications/io.github.kuloud.WeChatDevTools.desktop"
      appstreamcli validate --no-net "$target/usr/share/metainfo/io.github.kuloud.WeChatDevTools.metainfo.xml"
      grep -q 'kuloud' "$target/usr/share/doc/$package/copyright"
      grep -q '^-rwsr-xr-x root/root .*/electron/chrome-sandbox$' "$work/contents"
      ;;
    io.github.kuloud.wechat-devtools)
      base="$target/opt/apps/$package"
      runtime="$base/files"
      desktop="$base/entries/applications/$package.desktop"
      [[ ! -e "$runtime/electron/chrome-sandbox" ]]
      ! grep -Eq '^...s|^......s' "$work/contents" || exit 1
      python3 - "$base/info" "$package" "$(dpkg-deb -f "$deb" Version)" <<'PY'
import json, pathlib, re, sys
info = json.loads(pathlib.Path(sys.argv[1]).read_text())
assert info['appid'] == sys.argv[2] and info['arch'] == ['amd64']
assert info['version'] == sys.argv[3] and re.fullmatch(r'\d+\.\d+\.\d+\.\d+', info['version'])
PY
      [[ -z $(find "$target" -type f ! -path "$base/*" ! -path "$target/DEBIAN/control" ! -path "$target/DEBIAN/md5sums" -print -quit) ]]
      ;;
    *) echo "Unexpected package: $package" >&2; exit 1 ;;
  esac
  desktop-file-validate "$desktop"
  grep -Fxq "Exec=${runtime#"$target"}/bin/wechat-devtools %u" "$desktop"
  [[ -s "$runtime/resources/app.asar" && -L "$runtime/electron/resources" ]]
  [[ $(readlink -f "$runtime/electron/resources") == "$runtime/resources" ]]
  [[ $(stat -c %a "$runtime/electron/electron") == 755 ]]
  [[ ! -d "$runtime/resources/app.asar.unpacked/bin/adb-win" ]]
  for exe in bin/wechat-devtools bin/wechat-devtools-cli bin/node bin/wechatide \
    resources/app.asar.unpacked/node_modules/{wcc-exec/wcc,wcc-exec/wcsc,@vscode/ripgrep/bin/rg}; do
    test -x "$runtime/$exe"
  done
  echo "Verified $deb"
done
test -d "$work/wechat-devtools-linux"
test -d "$work/io.github.kuloud.wechat-devtools"
