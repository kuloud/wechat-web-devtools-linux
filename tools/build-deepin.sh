#!/bin/bash
# Build the conventional DEB first, then the separate deepin store payload.
set -euo pipefail
umask 022
cd "$(dirname "$0")/.."
version=$(node -p "require('./resources/app.asar.unpacked/package.json').version")
tag=${1:-${BUILD_VERSION:-continuous}}
export SOURCE_DATE_EPOCH=${SOURCE_DATE_EPOCH:-$(date +%s)}
if [[ $tag == continuous || $tag == "v$version-continuous" ]]; then
    revision=${GITHUB_RUN_NUMBER:-0}
    deb_version="$version~ci$revision.${GITHUB_RUN_ATTEMPT:-1}"
elif [[ ${tag#v} == "$version" ]]; then
    revision=0
    deb_version=$version
elif [[ ${tag#v} == "$version-"* ]]; then
    revision=${tag##*-}
    [[ ${tag#v} == "$version-$revision" ]] || exit 1
    deb_version="$version+$revision"
else
    echo "Expected v$version, v$version-N or continuous" >&2
    exit 1
fi
[[ $revision =~ ^[0-9]+$ ]]
dpkg --validate-version "$deb_version"
mkdir -p tmp/build
python3 tools/stage-deb.py stage "$deb_version"
args=(-b -us -uc)
if [[ ${SIGN_DEB:-false} == true ]]; then
    args=(-b --force-sign "-k${DEB_SIGN_KEYID:?Missing signing key fingerprint}")
fi
(
    cd tmp/wechat-devtools-linux
    dpkg-buildpackage "${args[@]}"
)
deb="wechat-devtools-linux_${deb_version}_amd64.deb"
mv "tmp/$deb" "tmp/build/$deb"
python3 tools/stage-deb.py deepin "tmp/build/$deb" "$revision"
