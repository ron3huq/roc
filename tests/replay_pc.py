"""Replay selected keyboard telemetry through the standalone Luau contact loop.

Run python3 tests/replay_pc.py <directory of part*.jsonl> [--script /path/to/v5].
Only elapsed time, bar values and local input flags enter the mock. The end
of a trace is the test stop point, not proof the PC finished in the game.
"""
import argparse
import json
import math
from pathlib import Path
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]


def segments(directory):
    current = []
    pos = None
    for path in sorted(directory.glob("part*.jsonl")):
        with path.open(encoding="utf-8") as handle:
            for line in handle:
                if '"computer"' not in line:
                    continue
                frame = json.loads(line)
                if frame.get("k") != "frame":
                    continue
                data, time = frame["d"], float(frame["t"])
                contact = data.get("nav", {}).get("contact", {})
                me = data["me"]
                at = contact.get("at")
                if contact.get("kind") != "computer" or not at or math.dist(at, me["p"]) > 6:
                    continue
                if current and (pos != at or not 0 <= time-current[-1][0] <= 0.85):
                    yield current
                    current = []
                pos = at
                current.append((time, me.get("bar"), int(bool(me.get("e"))), contact.get("selected")))
    if current:
        yield current


def traces(directory):
    for run in segments(directory):
        samples = [row for row in run if row[3] and row[1] is not None]
        for i, (time, bar, pressed, _) in enumerate(samples[:-1]):
            if pressed and samples[i+1][1] > bar:
                if samples[-1][0]-time >= 4:
                    yield [[round(t-time, 4), float(b), e] for t,b,e,_ in samples[i:]]
                break


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path)
    parser.add_argument("--script", type=Path, default=ROOT/"v5")
    args = parser.parse_args()
    samples = list(traces(args.directory))
    if not samples:
        parser.error("No selected progress series of at least 4 s found")
    rows = json.dumps(samples, allow_nan=False).replace("[", "{").replace("]", "}")
    template = (ROOT/"tests/v5_cases.luau").read_text()
    # Only borrow the vector and keyboard fixture. Assertions for later
    # features (e.g. chat) must not prevent replaying an older controller.
    def extract(name):
        return template.split("-- BEGIN replay "+name, 1)[1].split("-- END replay "+name, 1)[0]

    setup='''
local function replayKeyboard()
    local p=node({Name="Alex",UserId=2,Parent=Players})
    local actualTrue=FH.True
''' + extract('vectors') + extract('keyboard')
    replay = """
        do
            local reached,smooth=0,0
            local traces=TRACES
            for i,trace in ipairs(traces) do
                clock,presses,held=0,0,false
                local cursor=1
                os={clock=function()clock+=0.000002 return clock end}
                task.wait=function(dt)
                    clock+=dt
                    while trace[cursor+1] and trace[cursor+1][1]<=clock do cursor+=1 end
                end
                FH.Done=function()return clock>=trace[#trace][1]end
                FH.Stat=function(_,k)
                    if k==FH.HACK_EVENT then return {Value=first} end
                    if k==FH.HACK_PROGRESS then return {Value=trace[cursor][2]} end
                    if k==FH.HACK_INPUT then return {Value=held and trace[cursor][3]==1} end
                end
                local result=FH.ComputerContact(77,comp,first,none)
                if result=="done" then
                    reached+=1
                    if presses==1 then smooth+=1 end
                else print("DROP",i,clock,trace[#trace][1],result) end
            end
            print("REPLAY",#traces,reached,smooth)
        end
""".replace("TRACES", rows)
    with tempfile.TemporaryDirectory() as temp:
        fixture = Path(temp)/"contacts.luau"
        fixture.write_text("\n".join([(ROOT/"tests/roblox_mock.luau").read_text(), args.script.read_text(),
                                       setup, replay, "end\nreplayKeyboard()"]))
        result = subprocess.run(["luau", str(fixture)], check=True, text=True, stdout=subprocess.PIPE, timeout=60)
        for line in result.stdout.splitlines():
            if line.startswith(("DROP", "REPLAY")):
                print(line)
        if "REPLAY\t" not in result.stdout:
            raise RuntimeError("Contact fixture did not run")


if __name__ == "__main__":
    main()
