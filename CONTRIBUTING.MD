# 参与贡献

本项目在 Linux 上适配官方微信开发者工具。提交改动时请说明影响的官方版本、复现步骤和验证结果。

## 构建与适配

- 在仓库根目录运行 `./tools/build-with-docker.sh`。本机构建使用 `./tools/setup-wechat-devtools.sh`，依赖见 [Dockerfile](docker/Dockerfile.electron)。
- 升级版本时检查 [构建配置](conf/config.json) 中的下载地址、校验值、Electron ABI 和内置 Node 版本。使用目标 Electron 头文件重编译原生模块。
- 补丁放在 `res/scripts/`，由 `tools/fix-*` 应用。按模块导出和代码特征定位，避免依赖带哈希的文件名。匹配数量异常时终止构建。重复应用补丁应得到相同结果。
- 保持提交可单独回退。请勿提交下载缓存、打包产物、密钥或真实项目数据。

## 验证

根据改动选择测试。后两项需要先完成构建。

```bash
node --test test/webview-touch-focus-test.js
bash test/cli-patch-test.sh
bash test/asar-roundtrip.sh
bash test/runtime-smoke.sh
```

涉及模拟器时，请记录桌面环境、Wayland 或 XWayland、系统缩放、设备型号和页面视口。涉及编译时，请固定项目版本、基础库和缓存状态，分别记录编译、加载和页面就绪时间。

## 对比启动性能

准备两个独立的构建目录，使用相同的官方 IDE 版本。安装 Python 3、psutil、Xvfb 和 xwininfo 后运行以下命令。

```bash
python3 test/benchmark-runtime.py /path/to/baseline /path/to/candidate --pairs 3 > startup.csv
```

按 `fresh` 和 `repeat` 分组比较窗口出现时间、进程树 PSS 和 CPU 时间。这个测试不登录或打开真实项目，编译耗时需另测。
