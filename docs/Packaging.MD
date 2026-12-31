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

## Flatpak 与 Snap 构建

[Actions](../.github/workflows/build-portable.yml) 在 Ubuntu 24.04 amd64 上复用已通过检查的 DEB，移除 SUID 辅助程序，分别生成两个包。Flatpak 检查安装到临时用户目录，Snap 检查解包到临时目录。两者都不启动 IDE。使用工作流列出的系统依赖，本地复现步骤如下。

```bash
tools/build-portable.sh flatpak tmp/build/wechat-devtools-linux_*.deb
tools/build-portable.sh snap tmp/build/wechat-devtools-linux_*.deb
test/portable-packages.sh tmp/build/io.github.kuloud.WeChatDevTools.flatpak
test/portable-packages.sh tmp/build/wechat-devtools-linux_amd64.snap
```

两种格式通过检查后，GitHub Release 将它们纳入同一份 SHA256SUMS。下载后先[核对签名和摘要](../README.MD#校验下载)。这里发布的是供本地安装的文件，未提交到 [Flathub](https://docs.flathub.org/docs/for-app-authors/submission) 或 Snap Store。更新时需重新下载并校验。

## Flatpak

采用 Freedesktop 26.08、Electron2 BaseApp 和 Zypak，补充 nodegit 所需的 Kerberos 库。安装[单文件包](https://docs.flatpak.org/en/latest/single-file-bundles.html)时可能需要联网获取运行时。

```bash
flatpak install --user ./io.github.kuloud.WeChatDevTools.flatpak
flatpak run io.github.kuloud.WeChatDevTools
```

默认授予文档目录读写权限。项目位于其他目录时，可以只在这次启动时[授权指定目录](https://docs.flatpak.org/en/latest/sandbox-permissions.html)。请将路径替换为实际项目路径。

```bash
flatpak run --filesystem="$HOME/Dev/my-project" io.github.kuloud.WeChatDevTools
```

## Snap

采用 core24 和 [strict 隔离](https://documentation.ubuntu.com/security/security-features/privilege-restriction/snap-confinement/)，使用 gnome-46-2404 和 mesa-2404 提供桌面与图形库。为避免嵌套沙箱冲突，此包启动时传入 `--no-sandbox`，不提供 Electron 内层沙箱保护。只打开可信项目。

GitHub 提供的本地包没有 Snap Store 断言。`--dangerous` 跳过商店签名检查，务必先校验发布清单。安装后检查内容接口是否连接。

```bash
sudo snap install --dangerous ./wechat-devtools-linux_amd64.snap
snap connections wechat-devtools-linux
```

如内容接口未连接，先安装相应提供包，再连接缺失的接口。

```bash
sudo snap install gnome-46-2404 mesa-2404
sudo snap connect wechat-devtools-linux:gnome-46-2404 gnome-46-2404:gnome-46-2404
sudo snap connect wechat-devtools-linux:gpu-2404 mesa-2404:gpu-2404
```

两种沙箱包的宿主机命令、隐藏目录和 USB 设备访问均有限制。自动检查覆盖包结构和入口，图形界面需要单独回归。

## 隔离环境回归

Ubuntu 24.04 x86_64 虚拟机使用 Xvfb 和独立用户目录。游客模式下，两种包均已验证项目导入、WXML 和 WXSS 编译、模拟器点击与滚动，以及版本管理面板的差异、暂存和本地提交。未验证 Wayland、硬件加速、登录、远程 Git 或真机预览。

- Flatpak 的 CI 检查使用临时用户安装。运行时若看不到项目目录，检查 `xdg-user-dir DOCUMENTS`，或按上文单独授权项目路径。
- Snap 自带中文后备字体。若项目窗口打开后模拟器白屏，先检查两个内容接口，再检查编译进程能否在干净的环境中加载 GNOME 和 Mesa 的动态库。在 `snap run --shell wechat-devtools-linux` 内执行下列命令，正常时会输出 Node 版本。

```bash
env -i ELECTRON_RUN_AS_NODE=1 "$SNAP/devtools/electron/electron" -p process.version
```

每次升级 Electron 或切换运行时后，使用新用户导入本地测试项目，修改页面文案和样式，再重新编译。确认页面更新且按钮可交互，最后在临时 Git 仓库中检查差异并提交。测试本地预览无需上传项目。
