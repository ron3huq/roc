"""Launch the local server and maintain one MuMu loopback mapping."""
from pathlib import Path
import shutil
import subprocess
import threading
import time

import live as server

BASE = Path(__file__).resolve().parent


def bridge(adb, port):
    device = f'127.0.0.1:{port}'
    endpoint = f'tcp:{server.PORT}'

    def run(*args):
        result = subprocess.run([adb, *args], capture_output=True, text=True,
                                errors='replace', timeout=8, check=False)
        return result.stdout.strip() if result.returncode == 0 else ''

    if run('-s', device, 'get-state') != 'device':
        run('connect', device)
        if run('-s', device, 'get-state') != 'device':
            return False

    def mapped():
        return any(row.split()[-2:] == [endpoint, endpoint]
                   for row in run('-s', device, 'reverse', '--list').splitlines())

    if mapped():
        return True
    run("-s", device, "reverse", "--no-rebind", endpoint, endpoint)
    return mapped()


def monitor():
    local = BASE / 'platform-tools' / 'adb.exe'
    adb = str(local) if local.is_file() else shutil.which('adb')
    if not adb:
        print('ADB missing. Put platform-tools beside Start_AI.bat. Chat test still available.')
        return
    filename = BASE / 'mumu_port.txt'
    previous = None
    while True:
        try:
            port = int(filename.read_text(encoding='utf-8-sig').strip()) if filename.exists() else 16384
            if not 1 <= port <= 65535:
                raise ValueError()
            ok = bridge(adb, port)
            message = f'MuMu {port}: ' + ('port ready' if ok else 'waiting for emulator or ADB authorization')
        except ValueError:
            message = 'Check mumu_port.txt. Enter a port number only.'
        except (OSError, subprocess.TimeoutExpired):
            message = 'ADB unavailable. Retrying.'
        if message != previous:
            print(message, flush=True)
            previous = message
        time.sleep(12)


if __name__ == '__main__':
    threading.Thread(target=monitor, daemon=True).start()
    server.main()
