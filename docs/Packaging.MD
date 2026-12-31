# Linux x86_64 分发包

Debian / Ubuntu 包名为 `wechat-devtools-linux`，主目录为 `/usr/lib/wechat-devtools-linux`，保留 root 所有的 4755 Chromium 沙箱辅助程序。旧包名 `io.github.msojocs.wechat-devtools-linux` 不会自动迁移，保留旧包可能使菜单出现两个入口。

连续构建的下载文件名固定，版本信息以 `dpkg-deb -f 文件名.deb Version` 为准。发布前先用目标发行版的 `apt install --simulate ./文件名.deb` 检查依赖，尤其留意 glibc、libstdc++ 和 t64 库。目录结构通过检查不代表所有系统版本都能运行。

## 构建和检查

在完成 [基础构建](../README.MD#从源码构建) 的 Linux 工作区，按 [CI 配置](../.github/workflows/build-deb.yml) 安装打包工具与运行库，然后运行以下命令。

```bash
tools/build-deb.sh continuous
bash test/deb-permissions-test.sh
lintian --show-overrides --fail-on error tmp/build/wechat-devtools-linux_*.deb
```

- 测试解包到临时目录，检查所有者、权限、依赖、MD5 清单、桌面入口和元数据。
- 通用包通过 debhelper 计算动态库依赖。Lintian 检查通用包。
- [例外清单](../res/deb/debian/wechat-devtools-linux.lintian-overrides) 仅覆盖指定二进制中的静态嵌入库。用 `lintian --no-override tmp/build/wechat-devtools-linux_*.deb` 复查原始结果。系统升级不会替换这些副本，更新 Electron、Flutter、nodegit 或 SWC 时需要重新核对。
- 发布清单的 GPG 签名用于校验下载。商店资质、腾讯组件再分发许可、实际目标系统测试、截图和内容分级仍需单独核实。仓库不会自动提交商店。

## 规范

[Debian 文档与版权文件](https://www.debian.org/doc/debian-policy/ch-docs) · [AppStream 桌面应用](https://www.freedesktop.org/software/appstream/docs/sect-Metadata-Application.html) · [Lintian 嵌入库说明](https://lintian.debian.org/tags/embedded-library.html)

[Flathub](https://docs.flathub.org/docs/for-app-authors/submission) 和 [Snap Store](https://documentation.ubuntu.com/security/security-features/privilege-restriction/snap-confinement/) 使用各自的打包和权限模型。本流程只生成 DEB、AppImage 和 tar.gz。
