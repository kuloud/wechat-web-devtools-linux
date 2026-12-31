# WeChat DevTools for Linux

[简体中文](README.MD) · [Downloads](https://github.com/kuloud/wechat-web-devtools-linux/releases) · [Builds](https://github.com/kuloud/wechat-web-devtools-linux/actions/workflows/release.yml)

An unofficial Linux x86_64 port that retains the WeChat DevTools IDE and CLI. It uses Electron for Linux and rebuilt native modules. See the [build configuration](conf/config.json) for versions.

## Choose a package

| Format | How to run |
| --- | --- |
| Debian / Ubuntu | Download `wechat-devtools-linux_amd64.deb` and run `sudo apt install ./wechat-devtools-linux_amd64.deb`. |
| Flatpak | Verify the download and run `flatpak install --user ./io.github.kuloud.WeChatDevTools.flatpak`. The app can access Documents by default. |
| Snap | Verify `wechat-devtools-linux_amd64.snap` before using `sudo snap install --dangerous ./wechat-devtools-linux_amd64.snap`. This sideload skips Store signature verification. See [permissions](docs/Packaging.MD#snap). |
| AppImage | Run `chmod +x filename.AppImage`, then `./filename.AppImage`. |
| tar.gz | Extract the archive, enter its directory and run `./bin/wechat-devtools`. |

[Continuous builds](https://github.com/kuloud/wechat-web-devtools-linux/releases/tag/continuous) include recent changes and may have compatibility issues. For CLI help, run `./bin/wechat-devtools-cli --help` in the extracted directory or `./filename.AppImage cli --help`.

## Verify a download

Save the package, `SHA256SUMS` and `SHA256SUMS.asc` from the same release in one directory. Save the [build public key](res/keys/kuloud-ci.asc) as `kuloud-ci.asc` and check its fingerprint against `EC9A A02B 8904 D57A 4EBA 1AF2 D3EB D682 ED3E D08C`.

```bash
gpg --import kuloud-ci.asc
gpg --verify SHA256SUMS.asc SHA256SUMS
sha256sum --check --ignore-missing SHA256SUMS
```

## Build from source

Install Docker and run `./tools/build-with-docker.sh` from the repository root. Start the IDE with `./bin/wechat-devtools`.

[Packaging](docs/Packaging.MD) · [Changelog](CHANGELOG.MD) · [FAQ](docs/FAQ.MD) · [Contributing](CONTRIBUTING.MD)

Linux port scripts © 2022 [msojocs](https://github.com/msojocs/wechat-web-devtools-linux) and © 2026 kuloud, licensed under [MIT](license.md). Tencent holds the copyright to WeChat DevTools.
