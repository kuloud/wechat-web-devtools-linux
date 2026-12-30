#!/bin/bash

set -ex

# ─────────────────────────────────────────
# 工具函数
# ─────────────────────────────────────────

notice() {
  echo -e "\033[36m $1 \033[0m "
}

# 判断是否为 x86_64 → loongarch64 交叉编译
is_loong64_cross() {
  [ "$arch" == "loongarch64" ] && [ "$(uname -m)" == "x86_64" ]
}

# 判断是否为 x86_64 → arm64 交叉编译
is_arm64_cross() {
  [ "$arch" == "arm64" ] && [ "$(uname -m)" == "x86_64" ]
}

# 判断是否处于任意交叉编译模式（在 setup_cross_compile 之后调用才有效）
is_cross_compile() {
  [ -n "${GNU_TRIPLET:-}" ]
}

# 初始化交叉编译工具链环境变量
# 成功后会设置全局变量：GNU_TRIPLET, CROSS_SYSROOT
setup_cross_compile() {
  GNU_TRIPLET=""
  CROSS_SYSROOT=""
  local cross_inc cross_ldflags

  if is_loong64_cross; then
    notice "在x86构建龙架构，准备交叉编译"
    GNU_TRIPLET="loongarch64-unknown-linux-gnu"
    CROSS_SYSROOT="$root_dir/cache/cross-tools/target"
    cross_inc="-I${CROSS_SYSROOT}/usr/include -I${CROSS_SYSROOT}/usr/include/loongarch64-linux-gnu"
    cross_ldflags="-L${CROSS_SYSROOT}/usr/lib64 -L${CROSS_SYSROOT}/usr/lib/loongarch64-linux-gnu"
    export PATH="${CROSS_SYSROOT}/usr/bin:$root_dir/cache/cross-tools/${GNU_TRIPLET}/bin:$root_dir/cache/cross-tools/bin:$PATH"
    "$root_dir/tools/cross/toolchain-prepare-loong64.sh"
  elif is_arm64_cross; then
    notice "在x86构建arm64，准备交叉编译"
    GNU_TRIPLET="aarch64-linux-gnu"
    CROSS_SYSROOT="$root_dir/cache/cross-tools-arm64/target"
    cross_inc="-I${CROSS_SYSROOT}/usr/include -I${CROSS_SYSROOT}/usr/include/aarch64-linux-gnu"
    cross_ldflags="-L${CROSS_SYSROOT}/usr/lib/aarch64-linux-gnu"
    export PATH="${CROSS_SYSROOT}/usr/bin:$PATH"
    "$root_dir/tools/cross/toolchain-prepare-arm64.sh"
  fi

  if is_cross_compile; then
    export CC="${GNU_TRIPLET}-gcc"
    export CXX="${GNU_TRIPLET}-g++"
    export AR="${GNU_TRIPLET}-ar"
    export LINK="${GNU_TRIPLET}-g++"
    export RANLIB="${GNU_TRIPLET}-ranlib"
    export CFLAGS="$cross_inc"
    export CXXFLAGS="$cross_inc"
    export LDFLAGS="$cross_ldflags"
  fi
}

# ─────────────────────────────────────────
# 主流程
# ─────────────────────────────────────────

root_dir=$(cd "$(dirname "$0")/.." && pwd -P)

"$root_dir/tools/asar-helper.sh" unpack
package_dir="$root_dir/resources/app"

arch=$(node "$root_dir/tools/parse-config.js" --get-arch "$@")
setup_cross_compile

echo -e "\033[42;37m ######## 版本信息 $(date '+%Y-%m-%d %H:%M:%S') ########\033[0m"
echo "arch:             $arch"
echo "node version:     $(node --version)"
echo "npm version:      $(npm --version)"
python3 --version

# ── Windows 专属模块清理 ──────────────────
cd "${package_dir}/node_modules"
rm -fr vscode-windows-ca-certs \
     vscode-windows-registry \
     vscode-windows-registry-node \
     windows-process-tree
find -name "*.pdb" | xargs -I{} rm -rf {}
find -name "*.lib" | xargs -I{} rm -rf {}
find -name "*.dll" | xargs -I{} rm -rf {}
find -name "*.exe" | xargs -I{} rm -rf {}

# ── ripgrep 二进制替换 ────────────────────
# https://github.com/microsoft/ripgrep-prebuilt
ripgrep_version="15.0.0"
case "$arch" in
  arm64)
    ripgrep_triple="aarch64-unknown-linux-musl" ;;
  loongarch64)
    # TODO: 等待上游提供 loongarch64 预编译版本，暂用 x86_64
    ripgrep_triple="x86_64-unknown-linux-musl" ;;
  *)
    ripgrep_triple="x86_64-unknown-linux-musl" ;;
esac
ripgrep_tarball="ripgrep-v${ripgrep_version}-${ripgrep_triple}.tar.gz"
ripgrep_path="$root_dir/cache/$ripgrep_tarball"
mkdir -p "$root_dir/cache"

if [ ! -f "$ripgrep_path" ]; then
  wget "https://github.com/microsoft/ripgrep-prebuilt/releases/download/v${ripgrep_version}/${ripgrep_tarball}" \
    -O "${ripgrep_path}.tmp"
  mv "${ripgrep_path}.tmp" "$ripgrep_path"
fi

rm -fr "${package_dir}/node_modules/@vscode/ripgrep/bin/"*
mkdir -p "${package_dir}/node_modules/@vscode/ripgrep/tmp"
tar xvf "$ripgrep_path" -C "${package_dir}/node_modules/@vscode/ripgrep/bin"
rm -rf "${package_dir}/node_modules/@vscode/ripgrep/tmp"

# ── 安装待重编译的模块源码 ───────────────
rm -fr "${package_dir}/node_modules_tmp"
mkdir -p "${package_dir}/node_modules_tmp/node_modules"

notice "install modules"
export JOBS="${JOBS:-$(nproc)}"
tmp_modules="$package_dir/node_modules_tmp"
cp "$root_dir"/tools/runtime/native/package*.json "$tmp_modules/"
npm ci --prefix "$tmp_modules" --ignore-scripts --no-audit --no-fund
node "$root_dir/tools/runtime/patch-nodegit.js" "$tmp_modules/node_modules/nodegit"

# SWC 必须与官方应用的 JS 包版本一致，单独安装以免改写原生模块锁文件。
swc_core_dir="${package_dir}/node_modules/@swc/core"
case "$arch" in
  x64)   swc_triple="linux-x64-gnu" ;;
  arm64) swc_triple="linux-arm64-gnu" ;;
  *)     swc_triple="" ;;
esac
if [ -n "$swc_triple" ] && [ -d "$swc_core_dir" ]; then
  swc_version=$(node -p "require('${swc_core_dir}/package.json').version")
  npm install --prefix "$tmp_modules/swc" --ignore-scripts --no-audit --no-fund \
    --no-save --cpu="$arch" "@swc/core-${swc_triple}@${swc_version}"
  cp "$tmp_modules/swc/node_modules/@swc/core-$swc_triple/swc.$swc_triple.node" "$swc_core_dir/"
fi

# bin/node 与 GUI 使用同一个 Electron，所有扩展共享目标头文件。
cd "$tmp_modules/node_modules"
for addon in nodegit extract-file-icon native-keymap node-pty native-watchdog @vscode/spdlog @vscode/sqlite3; do
  "$root_dir/tools/runtime/build-addon.sh" "$addon" --arch "$arch"
  mkdir -p "$package_dir/node_modules/$addon/build/Release"
  cp "$addon"/build/Release/*.node "$package_dir/node_modules/$addon/build/Release/"
done

cd "$root_dir"
rm -rf "$tmp_modules"
"$root_dir/tools/asar-helper.sh" pack
