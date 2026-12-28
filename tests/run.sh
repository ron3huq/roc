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
cat tests/roblox_mock.luau v5 recorder/session.luau tests/recorder_cases.luau > "$casefile"
timeout 20 luau "$casefile"
python3 -B tests/log_analysis.py
node tests/replay.js
cat tests/roblox_mock.luau v5 tests/night_setup.luau recorder/session.luau tests/night.luau > "$casefile"
timeout 35 luau "$casefile"
