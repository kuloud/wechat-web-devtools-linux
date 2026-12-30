# Linux x86_64 分发包

两份 DEB 使用同一份 IDE。按目标系统选择一种安装。旧包名 `io.github.msojocs.wechat-devtools-linux` 不会自动迁移，保留旧包可能使菜单出现两个入口。

| 项目 | Debian / Ubuntu | deepin / UOS 商店候选包 |
| --- | --- | --- |
| 包名 | `wechat-devtools-linux` | `io.github.kuloud.wechat-devtools` |
| 主目录 | `/usr/lib/wechat-devtools-linux` | `/opt/apps/io.github.kuloud.wechat-devtools` |
| 桌面集成 | AppStream、desktop 文件和 hicolor 图标 | `info`、`entries` 和 `files` |
| Chromium 沙箱 | 保留 root 所有的 4755 辅助程序 | 无提权辅助程序，需要系统允许非特权用户命名空间 |

连续构建的下载文件名固定，版本信息以 `dpkg-deb -f 文件名.deb Version` 为准。发布前先用目标发行版的 `apt install --simulate ./文件名.deb` 检查依赖，尤其留意 glibc、libstdc++ 和 t64 库。目录结构通过检查不代表所有系统版本都能运行。

## 构建和检查

在完成 [基础构建](../README.MD#从源码构建) 的 Linux 工作区，按 [CI 配置](../.github/workflows/build-deb.yml) 安装打包工具与运行库，然后运行以下命令。

```bash
tools/build-deepin.sh continuous
bash test/deb-permissions-test.sh
lintian --show-overrides --fail-on error tmp/build/wechat-devtools-linux_*.deb
```

- 测试解包到临时目录，检查所有者、权限、依赖、MD5 清单、桌面入口、元数据和 deepin 目录边界。
- 通用包通过 debhelper 计算动态库依赖。Lintian 检查通用包，deepin 的专用路径和权限另行检查。
- [例外清单](../res/deb/debian/wechat-devtools-linux.lintian-overrides) 仅覆盖指定二进制中的静态嵌入库。用 `lintian --no-override tmp/build/wechat-devtools-linux_*.deb` 复查原始结果。系统升级不会替换这些副本，更新 Electron、Flutter、nodegit 或 SWC 时需要重新核对。
- 发布清单的 GPG 签名用于校验下载。商店资质、腾讯组件再分发许可、实际目标系统测试、截图和内容分级仍需单独核实。仓库不会自动提交商店。

## 规范

[Debian 文档与版权文件](https://www.debian.org/doc/debian-policy/ch-docs) · [AppStream 桌面应用](https://www.freedesktop.org/software/appstream/docs/sect-Metadata-Application.html) · [deepin 商店打包规范](https://docs.deepin.org/info/开发进阶/应用商店/应用打包规范/相关规范/商店打包规范) · [Lintian 嵌入库说明](https://lintian.debian.org/tags/embedded-library.html)

[Flathub](https://docs.flathub.org/docs/for-app-authors/submission) 和 [Snap Store](https://documentation.ubuntu.com/security/security-features/privilege-restriction/snap-confinement/) 使用各自的打包和权限模型。本流程只生成 DEB、AppImage 和 tar.gz。
