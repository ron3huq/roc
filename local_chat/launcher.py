"""Launch the local server and maintain explicit MuMu loopback mappings."""
from pathlib import Path
import re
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


def configured_ports(raw):
    # Explicit loopback ports only. Never enumerate or probe other devices.
    fields = re.split(r"[,;\s]+",raw.strip())
    if not fields or len(fields)>8 or any(not re.fullmatch(r"[0-9]{1,5}",x) for x in fields):
        raise ValueError()
    ports = tuple(dict.fromkeys(map(int,fields)))
    if any(not 1<=port<=65535 or port==server.PORT for port in ports):
        raise ValueError()
    return ports


def connections(adb, filename):
    try:
        ports = configured_ports(filename.read_text(encoding='utf-8-sig') if filename.exists() else '16384')
    except (ValueError, OSError):
        return ('Check mumu_port.txt. Use up to 8 local ADB ports separated by commas.',)
    statuses = []
    for port in ports:
        try:
            ok = bridge(adb,port)
            result = 'port ready' if ok else 'waiting for emulator or ADB authorization'
        except (OSError,subprocess.TimeoutExpired):
            result = 'ADB unavailable. Retrying.'
        statuses.append(f'MuMu {port}: {result}')
    return tuple(statuses)


def monitor():
    local = BASE / 'platform-tools' / 'adb.exe'
    adb = str(local) if local.is_file() else shutil.which('adb')
    if not adb:
        print('ADB missing. Put platform-tools beside Start_AI.bat. Chat test still available.')
        return
    filename = BASE / 'mumu_port.txt'
    previous = None
    while True:
        messages = connections(adb,filename)
        if messages != previous:
            print(*messages,sep="\n",flush=True)
            previous = messages
        time.sleep(12)


if __name__ == '__main__':
    threading.Thread(target=monitor, daemon=True).start()
    server.main()
