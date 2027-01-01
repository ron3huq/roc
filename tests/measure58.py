"""Read user-provided recording folders locally. Emit anonymous counts only."""
import bisect
from collections import Counter
import itertools
import json
import math
from pathlib import Path
import sys


def measure(base):
    counts=Counter()
    stationary=[]
    reject_times=[]
    for source in ("auto","manual"):
        for path in sorted((base/f"ROC_Classic57_{source}").glob("part_*.jsonl")):
            counts[source+"_parts"]+=1
            with path.open(encoding="utf-8-sig") as data:
                rows=[json.loads(line) for line in data if line.strip()]
            counts["rows"]+=len(rows)
            header=rows[0]
            frames=[(r["t"],r["d"]) for r in rows if r["k"]=="frame"]
            counts[source+"_frames"]+=len(frames)
            ft=[t for t,d in frames]
            if not ft: continue
            if source=="auto" and header.get("map","").startswith("Haunted Mansion"):
                for t,d in frames:
                    if d["mode"]=="beast":
                        counts["mansion_beast"]+=1
                        if d["hunt"]["phase"]=="search":counts["mansion_search"]+=1
                        if d["nav"]["owner"]=="none" and d["nav"]["v"]<.9:
                            stationary.append(t)
            if source=="auto" and header.get("map","").startswith("Nuclear Power Plant"):
                both=False
                for r in rows:
                    if r["k"]=="landmarks":
                        exits=[v for v in r["d"] if v["kind"]=="exit"]
                        both=len(exits)==2 and all(v.get("open") and not v["levers"] for v in exits)
                    if both and r["k"]=="frame":
                        s=r["d"]["nav"]
                        if s["phase"]=="exit.select" and s["v"]<.9 and not s["motionActive"]:
                            counts["plant_idle_samples"]+=1
            zero=None
            for r in rows:
                if r["k"]=="decision" and r["d"]["k"]=="move" and r["d"]["v"]=="into-rejected-lane":
                    if source=="auto" and header.get("map","").startswith("Airport") and 2246<r["t"]<2252.5:
                        reject_times.append(r["t"])
                if r["k"]!="cadence": continue
                for sample in r["d"]:
                    clock=sample[0]
                    if math.hypot(*sample[2:4])<.05:
                        if zero is None: zero=clock
                        continue
                    if zero is None: continue
                    elapsed=clock-zero
                    i=bisect.bisect_left(ft,zero)
                    zero=None
                    if not 0<elapsed<.22 or not 0<i<len(frames): continue
                    older,frame=frames[i-1],frames[i]
                    if frame[0]-older[0]>.4: continue
                    def running(frame):
                        data=frame[1]
                        me,s=data['me'],data['nav']
                        return (me["role"]=="survivor" and data["mode"] in ("farm","manual")
                                and not any((me.get("down"),me.get("pod"),s.get("working"),s.get("held"))))
                    if running(older) and running(frame):
                        counts[source+"_neutral"]+=1
                        if elapsed<.026:counts[source+"_under26ms"]+=1
    longest=length=0
    for left,right in itertools.pairwise(stationary):
        length=length+right-left if 0<right-left<.4 else 0
        longest=max(length,longest)
    counts["mansion_idle_seconds"]=round(longest,2)
    counts["airport_repeated_rejections"]=len(reject_times)
    if not counts["rows"]:raise ValueError("No recordings found")
    return dict(sorted(counts.items()))


if __name__=="__main__":
    print(json.dumps(measure(Path(sys.argv[1])),indent=2))
