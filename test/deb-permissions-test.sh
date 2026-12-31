#!/bin/bash
# Inspect actual distribution files in a temporary directory, never install them.
set -euo pipefail
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cd "${1:-tmp/build}"
shopt -s nullglob
debs=(*.deb)
[[ ${#debs[@]} == 1 ]]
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
  [[ $package == wechat-devtools-linux ]]
  [[ ! -e "$target/opt" ]]
  runtime="$target/usr/lib/$package"
  desktop="$target/usr/share/applications/io.github.kuloud.WeChatDevTools.desktop"
  appstreamcli validate --no-net "$target/usr/share/metainfo/io.github.kuloud.WeChatDevTools.metainfo.xml"
  grep -q 'kuloud' "$target/usr/share/doc/$package/copyright"
  grep -q '^-rwsr-xr-x root/root .*/electron/chrome-sandbox$' "$work/contents"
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
