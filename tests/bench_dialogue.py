"""Replay synthetic turns on isolated loopback with a real installed Ollama model."""
import json, time, threading, sys, pathlib, os, statistics, re
from urllib.request import Request
sys.path.insert(0,str(pathlib.Path(sys.argv[1] if len(sys.argv)>1 else ".").resolve()/"local_chat"))
import live
from try_chat import CHECKS, SCREEN_CHECKS, MEMORY_CHECKS
from http.server import ThreadingHTTPServer
rows=[]
tests=(("Alex","who are you","Nova"),("Sam","are you a bot",r"\b(ai|bot|automated)\b"),
 ("Sam","where's the last pc",r"not sure|don't know|no idea|haven't|didn't|can't see"),
 ("Sam","did you escape",r"not yet|nope|haven't|still in|not out"),
 ("Alex","you camped me",r"not sure|when|where|which|what|can't tell"),
 ("Blair","save me pls",r"lobby|can't"),
 ("Alex","no the other one",r"\?"),
 ("Sam","nvm","^$"),("Blair","###","^$"))
live.MODEL=os.getenv("ROC_MODEL","qwen3:4b-instruct-2507")
with ThreadingHTTPServer(("127.0.0.1",live.PORT),live.Handler) as server:
    threading.Thread(target=server.serve_forever,daemon=True).start()
    start=time.monotonic()
    live.generate([dict(role="user",content="hi")],warm=True)
    print('warmup',time.monotonic()-start,flush=True)
    for n,group in enumerate((tests, SCREEN_CHECKS,CHECKS,MEMORY_CHECKS)):
        heard={}
        for i,(name,q,expect) in enumerate(group):
            uid=str(10+["Alex","Sam","Blair"].index(name))
            last,count=heard.get(uid,(0,0))
            session="benchmark"+str(n)
            p=dict(player=uid,name=name,text=q,role="lobby" if "save me" in q or n else "survivor",
                   session=session,sessionId=session,channel="RBXGeneral",roundId="3",selfUserId="77",selfDisplayName="Nova",
                   selfUsername="Nova_77",turn=i+1,heardTurn=last,heardCount=count,address="direct",messageId=f"m{i}")
            start=time.monotonic()
            try:
                r=json.load(live.http.open(Request(f"http://127.0.0.1:{live.PORT}/chat",json.dumps(p).encode(),{"Content-Type":"application/json"}),timeout=24))
            except OSError as exc:
                r=dict(lines=[],error=str(exc))
            lines=r['lines']
            heard[uid]=i+1,len(lines)
            if expect=="Tango":expect="Nova"
            ok=bool(expect(lines) if callable(expect) else re.search(expect or ".", " ".join(lines),re.I)) and not r.get('error')
            row=dict(group=n,i=i,q=q,ok=ok,ms=round((time.monotonic()-start)*1000),**r)
            rows.append(row)
            print(json.dumps(row,ensure_ascii=False),flush=True)
    server.shutdown()
ms=sorted(x['ms'] for x in rows)
print('checks',len(rows),'pass',sum(x['ok'] for x in rows),'p50',statistics.median(ms),'p95',ms[int(len(ms)*.95)],'errors',sum('error' in x for x in rows))
