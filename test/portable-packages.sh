#!/bin/bash
# Import to a temporary OSTree repository or unpack SquashFS. Never run the IDE.
set -euo pipefail
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
file=$(realpath "${1:?Expected a .flatpak or .snap file}")
id=io.github.kuloud.WeChatDevTools
case "$file" in
*.flatpak)
    repo=$work/repo
    ostree init --repo="$repo" --mode=archive-z2
    flatpak build-import-bundle "$repo" "$file"
    ostree checkout --repo="$repo" --user-mode "app/$id/x86_64/stable" "$work/tree"
    grep -Fxq 'command=wechat-devtools' "$work/tree/metadata"
    root=$work/tree/files
    desktop-file-validate "$root/share/applications/$id.desktop"
    test -s "$root/share/metainfo/$id.metainfo.xml"
    test -x "$root/bin/wechat-devtools"
    test -x "$root/bin/zypak-wrapper.sh"
    for lib in libgssapi_krb5.so.2 libkrb5.so.3 libk5crypto.so.3 libkrb5support.so.0 libkeyutils.so.1; do
        test -s "$root/lib/$lib"
    done
    grep -Fq 'exec /app/bin/zypak-wrapper ' "$root/bin/wechat-devtools"
    ;;
*.snap)
    root=$work/snap
    unsquashfs -no-progress -d "$root" "$file"
    snap pack --check-skeleton "$root"
    grep -Fxq 'confinement: strict' "$root/meta/snap.yaml"
    test -x "$root/bin/launch"
    test -s "$root/meta/gui/icon.png"
    test -s "$root/meta/gui/wechat-devtools-linux.desktop"
    bash -n "$root/bin/launch"
    ;;
*) exit 1 ;;
esac
app=$root/devtools
test -s "$app/resources/app.asar"
test -x "$app/bin/wechat-devtools"
test -x "$app/electron/electron"
test "$(readlink -f "$app/electron/resources")" = "$app/resources"
test ! -e "$app/electron/chrome-sandbox"
test -z "$(find "$root" -type f -perm /6000 -print -quit)"
echo "Verified $file"
