#!/usr/bin/env bash
# Runs the standalone script and assertions in one Luau scope. Roblox services,
# async scheduling and navigation endpoints are mocked. No live client required.
set -eu
cd "$(dirname "$0")/.."
luau-compile --null v5
casefile=$(mktemp --suffix=.luau)
trap 'rm -f "$casefile"' EXIT
cat tests/roblox_mock.luau v5 tests/v5_cases.luau > "$casefile"
timeout 15 luau "$casefile"
# The legacy recorder is a separate release. Test its own frozen controller,
# with the disk mock inserted immediately before its session code.
recorder_case() {
    python3 - "$@" <<'PYTHON'
from pathlib import Path
import sys
snapshot=Path("v5recordautohop").read_bytes()
session=Path("recorder/session.luau").read_bytes()
if not snapshot.endswith(session):
    raise RuntimeError("Legacy recorder session differs from the shipped artifact")
parts=[Path("tests/roblox_mock.luau").read_bytes(),snapshot[:-len(session)]]
if len(sys.argv)>2:
    parts.append(Path(sys.argv[2]).read_bytes())
parts.extend((session,Path(sys.argv[1]).read_bytes()))
sys.stdout.buffer.write(b"\n".join(parts))
PYTHON
}
recorder_case tests/recorder_cases.luau > "$casefile"
timeout 20 luau "$casefile"
python3 -B tests/log_analysis.py
node tests/replay.js
recorder_case tests/night.luau tests/night_setup.luau > "$casefile"
timeout 35 luau "$casefile"
python3 -B tests/run_transitions.py
python3 -B tests/regression51.py
python3 -B tests/regression52.py
python3 -B tests/regression53.py
python3 -B tests/regression54.py
python3 -B tests/regression56.py
python3 -B tests/regression57.py
python3 -B tests/regression58.py
python3 -B tests/nav_bench.py
python3 -B tests/policy_eval.py
python3 -B tests/bridge.py
python3 -B tests/bridge.py --receipt
(cd local_chat && python3 -B -m unittest)
