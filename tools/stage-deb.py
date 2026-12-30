"""Generate Debian and deepin payloads from the Linux runtime, never an installed IDE."""
from datetime import datetime, timezone
from email.utils import format_datetime
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
PACKAGE = 'wechat-devtools-linux'
ID = 'io.github.kuloud.WeChatDevTools'
DEB = ROOT / 'res/deb'
WORK = ROOT / 'tmp' / PACKAGE
RUNTIME = Path('usr/lib') / PACKAGE
NOW = datetime.fromtimestamp(int(os.environ['SOURCE_DATE_EPOCH']), timezone.utc)
VERSION = json.loads((ROOT / 'resources/app.asar.unpacked/package.json').read_text())['version']


def write(path, text):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text)
    path.chmod(0o644)


def desktop(entries, appid, path):
    template = (DEB / 'devtools.desktop').read_text()
    write(entries / f'applications/{appid}.desktop',
          template.replace('@ID@', appid).replace('@ROOT@', path))
    for size in (16, 32, 64, 128, 256, 512):
        name = f'{size}x{size}'
        target = entries / f'icons/hicolor/{name}/apps/{appid}.png'
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(ROOT / f'res/icons/{name}.png', target)
        target.chmod(0o644)


def linux_runtime(dest):
    for name in ('electron', 'resources', 'bin'):
        shutil.copytree(ROOT / name, dest / name, symlinks=True)
    unpacked = dest / 'resources/app.asar.unpacked'
    if (unpacked / "bin/adb-win").exists():
        shutil.rmtree(unpacked / "bin/adb-win")
    for name in ('node', 'node.exe', 'node-18.exe'):
        (dest / 'electron' / name).unlink(missing_ok=True)
    for path in (dest / 'resources').rglob('*'):
        if path.is_symlink() or not path.is_file():
            continue
        with path.open('rb') as binary:
            magic = binary.read(4)
        # Exclude PE and Mach-O binaries, including platform-specific .node addons.
        if (magic[:2] == b'MZ' and path.suffix in ('.node', '.dll', '.exe')) or (
                magic in (bytes.fromhex('cafebabe'), bytes.fromhex('cffaedfe')) and
                (path.suffix == '.node' or path.name in ('ios-deploy', 'macos-trash'))):
            path.unlink()
    # Avoid fetching remote images in bundled help and welcome views.
    extensions = dest / 'resources/vsextensions'
    for page in extensions.glob('eamodio.gitlens-*/dist/webviews/welcome.html'):
        write(page, re.sub(r'<img\b[^>]*\bsrc="https?://[^"]+"[^>]*>', '', page.read_text(), flags=re.I))
    for page in extensions.glob('wxml-language-features/server/dist/node/htmlServerMain.js'):
        data = re.sub(r'<img src="(https://res\.wx\.qq\.com/op_res/[-\w]+)"[^>]*>',
                      r'[示例图片](\1)', page.read_text())
        write(page, data)
    launcher = dest / 'bin/wechat-devtools'
    old = '--no-sandbox $root_dir/resources/app $@'
    data = launcher.read_text()
    if data.count(old) != 1:
        raise ValueError('Check DEB sandbox and URL handling after launcher changes')
    launcher.write_text(data.replace(old, '"$root_dir/resources/app" "$@"'))


def stage(version):
    if WORK.exists():
        shutil.rmtree(WORK)
    shutil.copytree(DEB / 'debian', WORK / 'debian')
    changelog = WORK / 'debian/changelog'
    write(changelog, changelog.read_text().replace('BUILD_VERSION', version)
          .replace('BUILD_DATE', format_datetime(NOW)))
    copyright_text = """Linux port: https://github.com/kuloud/wechat-web-devtools-linux
Based on https://github.com/msojocs/wechat-web-devtools-linux

WeChat DevTools is proprietary software, copyright Tencent.
Source: https://developers.weixin.qq.com/miniprogram/dev/devtools/download.html
The MIT license below covers the Linux port scripts only.
Electron and Chromium notices are included under electron/LICENSE and
electron/LICENSES.chromium.html in the private application directory.
Third-party extensions retain their own license notices.

"""
    write(WORK / 'debian/copyright', copyright_text + (ROOT / 'license.md').read_text())
    linux_runtime(WORK / RUNTIME)
    desktop(WORK / 'usr/share', ID, f'/{RUNTIME}')
    meta = (DEB / 'devtools.metainfo.xml').read_text()
    write(WORK / f'usr/share/metainfo/{ID}.metainfo.xml',
          meta.replace('@VERSION@', version).replace('@DATE@', NOW.date().isoformat()))


def deepin(deb, revision):
    # Reuse the normalized payload and the ELF dependencies calculated by debhelper.
    info = json.loads((ROOT / 'res/deepin/info.json').read_text())
    appid = info['appid']
    version = info['version'] = f'{VERSION}.{revision}'
    target = ROOT / 'tmp' / appid
    if target.exists():
        shutil.rmtree(target)
    base = target / 'opt/apps' / appid
    write(base / 'info', json.dumps(info, indent=2) + '\n')
    desktop(base / 'entries', appid, f'/opt/apps/{appid}/files')
    files = base / 'files'
    shutil.copytree(WORK / 'debian' / PACKAGE / RUNTIME, files, symlinks=True)
    # Store apps must not ship a privileged helper. Chromium uses user namespaces.
    (files / 'electron/chrome-sandbox').unlink()
    write(files / 'doc/copyright', (WORK / 'debian/copyright').read_text())
    deps = subprocess.check_output(['dpkg-deb', '-f', deb, 'Depends'], text=True).strip()
    control = (DEB / 'debian/control').read_text().split('\n\nPackage: ')[1]
    description = control[control.index('Description:'):]
    write(target / 'DEBIAN/control', f"""Package: {appid}
Version: {version}
Architecture: amd64
Maintainer: kuloud <kuloud@outlook.com>
Section: non-free/devel
Priority: optional
Depends: {deps}
{description}""")
    with (target / 'DEBIAN/md5sums').open('wb') as sums:
        subprocess.run(['bash', '-o', 'pipefail', '-c',
                        'find opt -type f -print0 | LC_ALL=C sort -z | xargs -0 md5sum'],
                       cwd=target, stdout=sums, check=True)
    subprocess.run(['dpkg-deb', '--root-owner-group', '-Zxz', '-z3', '--build', target,
                    ROOT / 'tmp/build' / f'{appid}_{version}_amd64.deb'], check=True)


if __name__ == '__main__':
    if not re.fullmatch(r'[0-9]+\.[0-9]+\.[0-9]+', VERSION):
        raise ValueError('Expected a three-part WeChat DevTools version')
    if sys.argv[1] == 'stage':
        stage(sys.argv[2])
    elif sys.argv[1] == 'deepin':
        deepin(*sys.argv[2:])
    else:
        raise ValueError('Expected stage or deepin')
