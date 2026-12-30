"""Summarize synthetic benchmark output. No game traces or raw server logs."""
import json
import statistics
import sys
from pathlib import Path

sys.path.insert(0,str(Path(__file__).resolve().parents[1]/"local_chat"))
from try_chat import CHECKS, SCREEN_CHECKS, MEMORY_CHECKS

def counts(rows):
    speakers=[["Alex","Sam","Sam","Sam","Alex","Blair","Alex","Sam","Blair"]]
    speakers.extend([[name for name,_,_ in group] for group in (SCREEN_CHECKS,CHECKS,MEMORY_CHECKS)])
    history={}
    repeated=comparable=0
    for row in rows:
        group,i=row["group"],row["i"]
        speaker=speakers[group][i]
        row["speaker"]=speaker
        recent=history.setdefault((group,speaker),[])
        answer=" ".join(row["lines"]).casefold().strip()
        if not answer:
            continue
        if recent:
            comparable+=1
            repeated+=int(answer in recent[-3:])
        recent.append(answer)
    return {"repeated":repeated,"comparable":comparable}

def load(path):
    lines=Path(path).read_text(encoding="utf-8").splitlines()
    rows=[json.loads(line) for line in lines if line.startswith("{")]
    assert len(rows)==64 and lines[-1].startswith("checks 64")
    warm=next(float(line.split()[1]) for line in lines if line.startswith("warmup "))
    ms=sorted(row["ms"] for row in rows)
    metrics=[row.get("metrics",{}) for row in rows]
    repeat=counts(rows)
    keys=("speaker","group","i","q","ok","ms","lines","source","error","intent","decision","metrics")
    return dict(exact_repeat_window3=repeat,model=rows[0].get("model"),warmup_s=round(warm,3),
                properties_passed=sum(bool(x['ok']) for x in rows),
                errors=sum("error" in x for x in rows),silent=sum(not x["lines"] for x in rows),
                p50_ms=statistics.median(ms),p95_ms=ms[int(len(ms)*.95)],max_ms=max(ms),
                token_count=sum(x['tokens'] for x in metrics) if all('tokens' in x for x in metrics) else None,
                turns=[{k:x[k] for k in keys if k in x} for x in rows])

if __name__=="__main__":
    runs={name:load(path) for name,path in (arg.split("=",1) for arg in sys.argv[1:])}
    assert len({tuple((t["group"],t["i"],t["q"]) for t in run["turns"]) for run in runs.values()})==1
    print(json.dumps(runs,ensure_ascii=False,indent=1))
