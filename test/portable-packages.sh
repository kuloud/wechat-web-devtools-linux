#!/bin/bash
# Install into a temporary Flatpak user directory or unpack SquashFS. Never run the IDE.
set -euo pipefail
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
file=$(realpath "${1:?Expected a .flatpak or .snap file}")
id=io.github.kuloud.WeChatDevTools
case "$file" in
*.flatpak)
    # Exercise the user install path without modifying the runner's remotes or apps.
    export HOME="$work/home" FLATPAK_USER_DIR="$work/user"
    export XDG_DATA_HOME="$work/data" XDG_CONFIG_HOME="$work/config" XDG_CACHE_HOME="$work/cache"
    mkdir -p "$HOME"
    flatpak install --user --noninteractive --no-deps --no-related --bundle "$file"
    tree=$(flatpak info --user --show-location "$id/x86_64/stable")
    [[ $tree == "$FLATPAK_USER_DIR/app/$id/x86_64/stable/"* ]]
    grep -Fxq 'command=wechat-devtools' "$tree/metadata"
    root=$tree/files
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
    test -s "$root/etc/fonts.conf"
    test -s "$root/fonts/DroidSansFallbackFull.ttf"
    test -s "$root/fonts/copyright"
    test -s "$root/meta/gui/icon.png"
    test -s "$root/meta/gui/wechat-devtools-linux.desktop"
    bash -n "$root/bin/launch"
    # RUNPATH alone is insufficient for the compiler's transitive dependencies.
    readelf -d "$root/devtools/electron/electron" > "$work/dynamic"
    grep -F '(RPATH)' "$work/dynamic" > "$work/rpath"
    for dir in gnome-platform gpu-2404; do
        grep -Fq "\$ORIGIN/../../$dir/usr/lib/x86_64-linux-gnu" "$work/rpath"
    done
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
