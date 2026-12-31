# 更新记录

## 2.02.2612020 · Linux x86_64 连续构建

- 升级到 Electron 45.8.3，按 ABI 150 重编译原生模块，统一 IDE 和 CLI 使用的运行时。
- 修复模拟器在 390 像素宽设备上按 980 像素布局、页面内容异常缩小的问题。
- 增加 ASAR、原生模块和 CLI 检查，以及新旧版本启动性能对比脚本。
- 为 Debian / Ubuntu 增加 AppStream 元数据、依赖检查和 Lintian 检查。
- 新增 Flatpak 和 Snap，自动检查安装包并随 GitHub Release 发布。
- 支持为 DEB 构建和发布文件的 SHA-256 清单配置 GPG 签名。

[查看分叉前的更新记录](https://github.com/kuloud/wechat-web-devtools-linux/blob/a60c0ea1e93e72d64a2e84145639bb8f65188260/CHANGELOG.MD)
