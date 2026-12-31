#!/bin/bash
# Reuse the validated DEB without installing it or running its maintainer scripts.
set -euo pipefail
umask 022
format=${1:?Expected flatpak or snap}
deb=$(realpath "${2:?Expected a Debian package}")
out=$(realpath -m "${3:-tmp/build}")
cd "$(dirname "$0")/.."
[[ $(dpkg-deb -f "$deb" Package) == wechat-devtools-linux ]]
[[ $(dpkg-deb -f "$deb" Architecture) == amd64 && $(uname -m) == x86_64 ]]
mkdir -p "$out"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
dpkg-deb -x "$deb" "$work/deb"
id=io.github.kuloud.WeChatDevTools
usr=$work/deb/usr
app=$usr/lib/wechat-devtools-linux
launcher=$app/bin/wechat-devtools
rm "$app/electron/chrome-sandbox"
cp "$usr/share/doc/wechat-devtools-linux/copyright" "$app/copyright"
[[ -s $app/resources/app.asar && -x $launcher ]]
[[ -z $(find "$app" -type f -perm /6000 -print -quit) ]]
desktop=$usr/share/applications/$id.desktop
grep -q '^exec "\$root_dir/electron/electron" ' "$launcher"
version=$(dpkg-deb -f "$deb" Version)
case "$format" in
flatpak)
    branch=26.08
    export FLATPAK_USER_DIR=${FLATPAK_USER_DIR:-$work/flatpak-user}
    flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
    base=org.electronjs.Electron2.BaseApp//$branch
    flatpak install --noninteractive --user --no-deps --no-related flathub "$base"
    tree=$work/tree
    files=$tree/files
    mkdir -p "$tree/var"
    cp -a "$(flatpak info --user -l "$base")/files" "$files"
    chmod -R u+w "$files"
    test -x "$files/bin/zypak-wrapper.sh"
    # nodegit needs Kerberos, which is absent from Freedesktop 26.08.
    cp -L /usr/lib/x86_64-linux-gnu/{libgssapi_krb5.so.2,libkrb5.so.3,libk5crypto.so.3,libkrb5support.so.0,libkeyutils.so.1} "$files/lib/"
    for pkg in libgssapi-krb5-2 libkrb5-3 libk5crypto3 libkrb5support0 libkeyutils1; do
        install -Dm644 "/usr/share/doc/$pkg/copyright" "$files/share/licenses/$pkg/copyright"
    done
    sed -i 's|^exec "\$root_dir/electron/electron" |exec /app/bin/zypak-wrapper "$root_dir/electron/electron" |' "$launcher"
    sed -i 's|^Exec=.*|Exec=wechat-devtools %u|' "$desktop"
    desktop-file-validate "$desktop"
    cp -a "$usr/share/"{applications,metainfo,icons} "$files/share/"
    mv "$app" "$files/devtools"
    ln -s ../devtools/bin/wechat-devtools "$files/bin/wechat-devtools"
    cat > "$tree/metadata" <<META
[Application]
name=$id
runtime=org.freedesktop.Platform/x86_64/$branch
sdk=org.freedesktop.Sdk/x86_64/$branch
META
    flatpak build-finish --command=wechat-devtools --share=ipc --share=network \
      --socket=wayland --socket=fallback-x11 --socket=pulseaudio --device=dri \
      --filesystem=xdg-documents --talk-name=org.freedesktop.Notifications "$tree"
    flatpak build-export "$work/repo" "$tree" stable
    flatpak build-bundle --runtime-repo=https://dl.flathub.org/repo/flathub.flatpakrepo \
      "$work/repo" "$out/$id.flatpak" "$id" stable
    ;;
snap)
    tree=$work/snap
    mkdir -p "$tree"/{bin,meta/gui,gnome-platform,gpu-2404,lib}
    # Strict snap confinement supplies the outer sandbox. Do not ship a setuid helper.
    sed -i 's|^exec "\$root_dir/electron/electron" |exec "$root_dir/electron/electron" --no-sandbox |' "$launcher"
    # Compiler workers launch Electron with a minimal environment. DT_RPATH
    # covers indirect dependencies too, even when LD_LIBRARY_PATH is absent.
    patchelf --force-rpath --set-rpath '$ORIGIN:$ORIGIN/../../lib:$ORIGIN/../../gnome-platform/usr/lib/x86_64-linux-gnu:$ORIGIN/../../gnome-platform/usr/lib/x86_64-linux-gnu/libproxy:$ORIGIN/../../gpu-2404/usr/lib/x86_64-linux-gnu' \
      "$app/electron/electron"
    mv "$app" "$tree/devtools"
    install -m755 res/snap/launch "$tree/bin/launch"
    install -Dm644 res/snap/fonts.conf "$tree/etc/fonts.conf"
    install -Dm644 /usr/share/fonts/truetype/droid/DroidSansFallbackFull.ttf "$tree/fonts/DroidSansFallbackFull.ttf"
    install -Dm644 /usr/share/doc/fonts-droid-fallback/copyright "$tree/fonts/copyright"
    cp -L /usr/lib/x86_64-linux-gnu/libxkbfile.so.1 "$tree/lib/"
    cp /usr/share/doc/libxkbfile1/copyright "$tree/lib/libxkbfile.copyright"
    sed "s/@VERSION@/${version//\~/-}/" res/snap/snap.yaml > "$tree/meta/snap.yaml"
    cp res/icons/256x256.png "$tree/meta/gui/icon.png"
    sed -e 's|^Exec=.*|Exec=wechat-devtools-linux %u|' -e 's|^Icon=.*|Icon=${SNAP}/meta/gui/icon.png|' \
      "$desktop" > "$tree/meta/gui/wechat-devtools-linux.desktop"
    sed 's@${SNAP}@/snap/wechat-devtools-linux/current@g' "$tree/meta/gui/wechat-devtools-linux.desktop" > "$work/installed.desktop"
    desktop-file-validate "$work/installed.desktop"
    snap pack --check-skeleton "$tree"
    snap pack --filename=wechat-devtools-linux_amd64.snap "$tree" "$out"
    ;;
*)
    echo "Unknown format: $format" >&2
    exit 1
    ;;
esac
