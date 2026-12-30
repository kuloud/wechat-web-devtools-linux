"""Normalize modes on private application files after dh_fixperms."""
from pathlib import Path
import sys

root = Path(sys.argv[1])
programs = {
    'electron/electron', 'electron/chrome-sandbox', 'electron/chrome_crashpad_handler',
    'resources/app.asar.unpacked/node_modules/@vscode/ripgrep/bin/rg',
    'resources/app.asar.unpacked/node_modules/wcc-exec/wcc',
    'resources/app.asar.unpacked/node_modules/wcc-exec/wcsc',
}
for path in root.rglob('*'):
    if path.is_symlink() or not path.is_file():
        continue
    with path.open('rb') as stream:
        executable = stream.read(2) == b'#!' or str(path.relative_to(root)) in programs
    path.chmod(0o755 if executable else 0o644)
