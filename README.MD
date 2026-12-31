# 微信开发者工具 Linux 版

[English](README_EN.MD) · [下载](https://github.com/kuloud/wechat-web-devtools-linux/releases) · [构建记录](https://github.com/kuloud/wechat-web-devtools-linux/actions/workflows/release.yml)

面向 Linux x86_64 的非官方移植版。保留微信开发者工具的 IDE 界面和 CLI，使用 Linux 版 Electron 和重新编译的原生模块。版本信息见 [构建配置](conf/config.json)。

## 选择安装包

| 格式 | 使用方法 |
| --- | --- |
| Debian / Ubuntu | 选择 `wechat-devtools-linux_amd64.deb`，运行 `sudo apt install ./wechat-devtools-linux_amd64.deb`。 |
| Flatpak | 校验后运行 `flatpak install --user ./io.github.kuloud.WeChatDevTools.flatpak`。默认可访问文档目录。 |
| Snap | 下载 `wechat-devtools-linux_amd64.snap`，先阅读[本地安装与权限](docs/Packaging.MD#snap)。 |
| AppImage | 运行 `chmod +x 文件名.AppImage`，再执行 `./文件名.AppImage`。 |
| tar.gz | 解压后进入目录，运行 `./bin/wechat-devtools`。 |

[连续构建](https://github.com/kuloud/wechat-web-devtools-linux/releases/tag/continuous)包含近期改动，可能存在兼容性问题。CLI 可通过解压目录下的 `./bin/wechat-devtools-cli --help` 或 `./文件名.AppImage cli --help` 查看。

## 校验下载

将安装包、同一发布页的 `SHA256SUMS` 和 `SHA256SUMS.asc` 放在同一目录。确认[构建公钥](res/keys/kuloud-ci.asc)的指纹为 `EC9A A02B 8904 D57A 4EBA 1AF2 D3EB D682 ED3E D08C`，将公钥保存为 `kuloud-ci.asc`，然后运行以下命令。

```bash
gpg --import kuloud-ci.asc
gpg --verify SHA256SUMS.asc SHA256SUMS
sha256sum --check --ignore-missing SHA256SUMS
```

## 从源码构建

安装 Docker 后，在仓库根目录运行 `./tools/build-with-docker.sh`。构建完成后执行 `./bin/wechat-devtools`。

[打包与兼容性](docs/Packaging.MD) · [更新记录](CHANGELOG.MD) · [常见问题](docs/FAQ.MD) · [参与贡献](CONTRIBUTING.MD)

Linux 移植脚本 © 2022 [msojocs](https://github.com/msojocs/wechat-web-devtools-linux)，© 2026 kuloud，采用 [MIT 许可](license.md)。微信开发者工具版权归腾讯所有。
