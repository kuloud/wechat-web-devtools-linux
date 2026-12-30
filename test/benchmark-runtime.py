"""Compare two extracted Linux packages. Requires Xvfb, xwininfo and psutil.

Run with independent copies of both application trees. Running a desktop
instance from the same inode would reduce the PSS attributed to one group.
Print CSV to stdout. Only isolated temporary profiles are created.
"""
import argparse
import csv
import json
import os
from pathlib import Path
import re
import signal
import subprocess
import sys
import tempfile
import time

import psutil


def measure(app, home, display):
    env = dict(HOME=home, XDG_RUNTIME_DIR=home, XDG_CONFIG_HOME=home + '/.config',
               XDG_CACHE_HOME=home + '/.cache', XDG_DATA_HOME=home + '/.local/share',
               PATH='/usr/bin:/bin', LANG='C.UTF-8', GDK_BACKEND='x11', DISPLAY=display)
    start = time.monotonic()
    proc = subprocess.Popen([app / 'bin/wechat-devtools'], env=env, start_new_session=True,
                            stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    try:
        mapped = None
        while time.monotonic() - start < 8:
            if proc.poll() is not None:
                raise RuntimeError(f'{app} exited early ({proc.returncode})')
            if mapped is None:
                tree = subprocess.check_output(['xwininfo', '-root', '-tree'], env=env, timeout=2)
                if re.search(rb'wechat-devtools.*?\b[3-9]\d\dx[3-9]\d\d', tree):
                    mapped = round((time.monotonic() - start) * 1000)
            time.sleep(0.04)
        if mapped is None or proc.poll() is not None:
            raise RuntimeError(f'{app} missing live window at 8s')
        root = psutil.Process(proc.pid)
        pss, cpu, count = 0, 0, 0
        for child in [root, *root.children(recursive=True)]:
            try:
                memory = child.memory_full_info().pss
                times = child.cpu_times()
            except psutil.NoSuchProcess:
                continue
            pss += memory
            cpu += times.user + times.system
            count += 1
        return mapped, round(pss / 2**20, 2), round(cpu, 3), count
    finally:
        for sig in (signal.SIGTERM, signal.SIGKILL):
            try:
                os.killpg(proc.pid, sig)
            except ProcessLookupError:
                break
            time.sleep(0.35)
        proc.wait()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('baseline', type=Path)
    parser.add_argument('candidate', type=Path)
    parser.add_argument('--xvfb', default='Xvfb')
    parser.add_argument('--pairs', type=int, default=3)
    args = parser.parse_args()
    apps = [args.baseline.resolve(), args.candidate.resolve()]
    versions = [json.loads((a / 'resources/app.asar.unpacked/package.json').read_text())['version']
                for a in apps]
    if versions[0] != versions[1] or args.pairs < 1:
        parser.error('Use the same official IDE version and a positive pair count')
    writer = csv.writer(sys.stdout)
    writer.writerow(['pair', 'group', 'ide', 'electron', 'profile', 'map_ms', 'pss_mib',
                     'live_cpu_s', 'processes'])
    server = subprocess.Popen([args.xvfb, '-displayfd', '1', '-screen', '0', '1440x960x24',
                               '-nolisten', 'tcp'], stdout=subprocess.PIPE)
    try:
        display = ':' + str(int(server.stdout.readline()))
        for pair in range(args.pairs):
            for i in ([0, 1] if pair % 2 == 0 else [1, 0]):
                app = apps[i]
                version = (app / 'electron/version').read_text().strip()
                with tempfile.TemporaryDirectory() as home:
                    for mode in ('fresh', 'repeat'):
                        writer.writerow([pair + 1, 'AB'[i], versions[i], version, mode,
                                         *measure(app, home, display)])
                        sys.stdout.flush()
    finally:
        server.terminate()
        server.wait()


if __name__ == '__main__':
    main()
