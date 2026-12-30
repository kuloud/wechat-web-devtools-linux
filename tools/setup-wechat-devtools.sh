#!/bin/bash
#
# 指定版本：
# 格式：version=xxxx
# version: latest - 最新
#          x.xx.xxxxx - 指定版本号
# 

root_dir=$(cd `dirname $0`/.. && pwd -P)

export PATH="$root_dir/tools:$PATH"

success() {
    echo -e "\033[42;37m 成功 \033[0m $1"
}
fail() {
    echo -e "\033[41;37m 失败 \033[0m $1"
}
notice() {
    echo -e "\033[36m $1 \033[0m "
}

source "$root_dir/tools/error-handler.sh"
DEVTOOLS_SUPPRESS_CHILD_SCRIPT_ERROR=true
devtools_enable_error_trap # 捕获错误情况
set -ex

# 使用构建环境提供的 Node.js，npm 构建工具安装到项目缓存。
for command in node npm; do
  if ! command -v "$command" >/dev/null 2>&1; then
    fail "缺少构建依赖 $command，请安装 Node.js（推荐 24 LTS ≥ 24.15，含 npm）或使用 tools/build-with-docker.sh"
    exit 1
  fi
done

export npm_config_cache="${npm_config_cache:-$root_dir/cache/npm/node_cache}"
export PATH="$root_dir/tools/runtime/node_modules/.bin:$PATH"
notice "使用环境 Node.js: $(command -v node)"
node --version
npm --version

mkdir -p "$root_dir/tmp"
# 步骤
source "step.sh"

# 资源补丁可能中途失败。续建时从原始安装包恢复，避免混用不同 ABI。
target_electron=$(node "$root_dir/tools/parse-config.js" --get-electron-version "$@")
runtime_matches() {
  [[ -x "$root_dir/electron/electron" && -f "$root_dir/electron/version" &&
     $(cat "$root_dir/electron/version") == "$target_electron" ]]
}
case "$CURRENT_STEP" in
  "$INSTALL_START"|"$INSTALL_NPM_CONFIG_SUCCESS") ;;
  *)
    if [[ ! -x "$root_dir/tools/runtime/node_modules/.bin/asar" ]] || ! runtime_matches; then
      CURRENT_STEP=$INSTALL_START
    else
      CURRENT_STEP=$INSTALL_ELECTRON_SUCCESS
    fi
    ;;
esac

if [ $CURRENT_STEP == $INSTALL_START ];then
  rm -rf "$root_dir"/{electron,resources}
  step_switch $INSTALL_NPM_CONFIG_SUCCESS
fi

if [[ -z "$HOME" || "$HOME" = "/" ]]; then
  # 部分环境HOME定义异常，导致权限问题
  export HOME="/tmp/home"
  mkdir -p /tmp/home
fi

if [ $CURRENT_STEP == $INSTALL_NPM_CONFIG_SUCCESS ];then
  npm ci --prefix "$root_dir/tools/runtime" --ignore-scripts --engine-strict --no-audit --no-fund
  node-gyp --version
  asar --version
  step_switch $INSTALL_GYP_SUCCESS
fi

if [ $CURRENT_STEP == $INSTALL_GYP_SUCCESS ];then
  echo "==========Initializing electron=========="
  "$root_dir/tools/update-electron.sh" "$@"
  step_switch $INSTALL_ELECTRON_SUCCESS
fi

if [ $CURRENT_STEP == $INSTALL_ELECTRON_SUCCESS ];then
  notice "==========Initializing wechat-devtools package=========="
  "$root_dir/tools/update-wechat-devtools.sh" "$@"
  step_switch "$INSTALL_WECHAT_SUCCESS"
fi

if [ $CURRENT_STEP == $INSTALL_WECHAT_SUCCESS ];then
  notice "Patching wechat-devtools editor selection autocopy"
  "$root_dir/tools/fix-selection-copy-node.js"
  step_switch $INSTALL_FIX_SUCCESS
fi
if [ $CURRENT_STEP == $INSTALL_FIX_SUCCESS ];then
  notice "Rebuilding wechat-devtools node modules"
  "$root_dir/tools/rebuild-node-modules.sh" "$@"
  step_switch $INSTALL_REBUILD_SUCCESS
fi

if [ $CURRENT_STEP == $INSTALL_REBUILD_SUCCESS ];then
  notice "Patching package name"
  "$root_dir/tools/fix-package-name.js"

  notice "Patching CLI supports"
  "$root_dir/tools/fix-cli.sh"

  notice "Patching skill supports"
  "$root_dir/tools/fix-skill.sh"

  notice "Patching compiler supports"
  "$root_dir/tools/fix-compiler.sh"

  notice "Patching data path"
  "$root_dir/tools/fix-data-path.sh"

  notice "Patching lazyImport compatibility"
  "$root_dir/tools/fix-lazy-import.sh"

  notice "Patching Other"
  "$root_dir/tools/fix-other.sh" $@

  notice "Patch Skyline"
  "$root_dir/tools/patch-skyline.sh"
fi

success "微信开发者工具安装完毕"

step_over
