"""Stream ROC JSONL parts locally. No network calls or external packages."""
import csv
import json
import math
import statistics
import sys
from collections import defaultdict, Counter, deque
from pathlib import Path


def rows(path):
    with path.open(encoding="utf-8-sig", errors="replace") as src:
        for i, line in enumerate(src, 1):
            try:
                item = json.loads(line)
                if not isinstance(item, dict) or not isinstance(item.get("t"), (float, int)):
                    raise ValueError
                yield i, item
            except (ValueError, RecursionError):
                yield i, None


def timeline(folder):
    parts = []
    for path in folder.glob("part_*.jsonl"):
        _, h = next(rows(path), (0, None))
        if h and h.get("k") == "header" and h.get("schema") == 1:
            parts.append((str(h["session"]), h["serial"], path, h))
    return sorted(parts)


def export(path, columns, records):
    with path.open("w", newline="", encoding="utf-8-sig") as out:
        writer = csv.writer(out)
        writer.writerow(columns.split())
        for rec in records:
            writer.writerow(["'"+x if isinstance(x,str) and x[:1] in ("=","+","-","@") else x for x in rec])


def analyze(folder):
    parts = timeline(folder)
    if not parts:
        raise ValueError("Không tìm thấy part_*.jsonl hợp lệ")
    summaries, issues = [], []
    sectors = defaultdict(Counter)
    prev, recent = {}, defaultdict(deque)
    previous = None
    mode = "lobby"
    last_input = zero_since = None
    for session, serial, path, header in parts:
        mapname = header.get("map") or "Lobby"
        group = (session, header.get("round"))
        stats = defaultdict(Counter)
        samples = defaultdict(list)
        if previous != (group, serial-1):
            prev.clear()
            recent.clear()
            mode = header.get("mode","lobby")
            last_input = zero_since = None
        previous = (group,serial)
        def issue(reason, who="me", p=(), detail=""):
            issues.append([path.name, serial, number, round(t-header["t"],2), round(t,2),
                           mapname, mode, who, reason, " ".join(str(round(x,1)) for x in p or []), detail])
        for number, row in rows(path):
            if not row:
                issue("invalid JSON line")
                continue
            k, t, d = row["k"], row["t"], row.get("d")
            if k == "frame":
                mode = d.get("mode",mode)
            elif k == "round" and isinstance(d,dict):
                mapname = d.get("map") or "Lobby"
                last_input = zero_since = None
                prev.clear()
                recent.clear()
            elif k == "cadence" and isinstance(d,list):
                for item in d:
                    if not isinstance(item,list) or len(item)<13 or not all(
                        isinstance(v,(int,float)) and math.isfinite(v) for v in item[:13]
                    ):
                        issue("bad cadence")
                        continue
                    clock,dt,x,z,vx,vy,vz,fx,fz,ax,az,air,change = item[:13]
                    if last_input and 0<clock-last_input[0]<.16 and not air:
                        _,px,pz=last_input
                        if x*px+z*pz < -.5:
                            issue("input reversed",detail=f"{clock:.4f}s")
                        if math.hypot(x,z)<.05 and math.hypot(px,pz)>.3:
                            zero_since=clock
                        elif zero_since is not None and math.hypot(x,z)>.3:
                            delay=clock-zero_since
                            if 0<delay<.22:
                                issue("brief input gap",detail=f"{delay*1000:.0f} ms at {zero_since:.4f}s")
                            zero_since=None
                    else:
                        zero_since=None
                    last_input=None if air else (clock,x,z)
            elif k == "decision" and d.get("k") in ("exit","hack","escalator","walk"):
                if any(word in str(d.get("v")) for word in ("blocked","reject","fail","retry","unconfirmed","lost","shut","loop-replan","no-progress","out-of-reach")):
                    issue(d["k"], detail=d["v"])
            elif k in ("marker","stall","gap","error","hop"):
                issue(k,d.get("who","me"),d.get("p"),d.get("reason",d.get("status",d.get("at",""))))
            elif k == "action" and d["act"] == "capture-result" and d.get("result") != "captured":
                issue("capture",d.get("who"),detail=d.get("result"))
            elif k == "tracks":
                for r in d:
                    if not isinstance(r,list) or len(r)<15 or not all(isinstance(v,(float,int)) and math.isfinite(v) for v in r[2:5]):
                        issue("bad track")
                        continue
                    who,role = r[:2]
                    p, act = r[2:5], r[14]
                    lobby = len(r)>15 and r[15]=="lobby"
                    area = "Lobby" if lobby else mapname
                    key = (who,role,("lobby" if lobby else mode) if who=="me" else "peer",area)
                    acc = stats[key]
                    acc["points"] += 1
                    last = prev.get(who)
                    prev[who] = (t,p,key)
                    window = recent[who]
                    if not last or key!=last[2] or t-last[0] > .8 or t<=last[0] or act in ("start","discontinuity"):
                        window.clear()
                        if act=="discontinuity":
                            acc["breaks"] += 1
                        continue
                    dt = t-last[0]
                    dist = math.dist([p[0],p[2]],[last[1][0],last[1][2]])
                    speed = dist/dt
                    if speed>75:
                        window.clear()
                        acc["breaks"] += 1
                        continue
                    acc["time"] += dt
                    acc["distance"] += dist
                    if speed>1.5:
                        samples[key].append(speed)
                        acc["moving"] += dt
                    if act:
                        acc[act] += 1
                    if not lobby and role not in ("survivor","beast"):
                        continue
                    cell = (area,role,*(math.floor(v/12) for v in p),key[2])
                    zone = sectors[cell]
                    zone["time"] += dt
                    zone["distance"] += dist
                    if act:
                        zone[act] += 1
                    window.append((t,p,dist,act))
                    while window and t-window[0][0]>3.5:
                        window.popleft()
                    if who=="me" and len(window)>=6:
                        counts = Counter(z[3] for z in window)
                        if counts["reverse"]>=3 or counts["stop"]>=3:
                            travel = sum(z[2] for z in window)
                            if travel>1 and math.dist(window[0][1],p)<max(3,travel*.4):
                                issue("check oscillation",who,p,"stops %d turns %d"%(counts["stop"],counts["reverse"]))
                                window.clear()
        for key,a in stats.items():
            v = samples[key]
            summaries.append([path.name,serial,header.get("round"),key[3],*key[:3],a["points"],round(a["time"],2),
                round(a["distance"],1),round(statistics.median(v),1) if v else 0,
                round(100*a["moving"]/max(a["time"],.001),1),a["stop"],a["turn"],a["reverse"],a["takeoff"],a["land"],a["breaks"]])
    export(folder/"movement.csv","file serial round map player role mode points seconds studs median_moving_speed moving_pct stops turns reversals takeoffs landings gaps",summaries)
    export(folder/"review.csv","file serial line replay_s clock_s map bot_mode player reason xyz detail",issues)
    export(folder/"zones.csv","map role cell_x cell_y cell_z group seconds studs stops turns reversals takeoffs",
        ([*k,round(v["time"],1),round(v["distance"],1),v["stop"],v["turn"],v["reverse"],v["takeoff"]] for k,v in sorted(sectors.items())))
    return len(parts),len(issues)


if __name__ == "__main__":
    try:
        n,m=analyze(Path(sys.argv[1]) if len(sys.argv)>1 else Path("ROC_Logs"))
        print(f"{n} parts, {m} review points. See movement.csv, review.csv, zones.csv")
    except (ValueError,OSError) as exc:
        sys.exit(str(exc))
