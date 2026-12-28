import json
import random
import time
from urllib.request import Request
from server import http, PORT

print("Start_AI must show Ready. Test before entering the game.")
print("Type Alex: hello or Blair: yo. /bye exits.")
session = 'test'+str(time.time_ns())
while True:
    line=input('> ').strip()
    if line=='/bye':
        break
    if not line:
        continue
    name,sep,text=line.partition(':')
    if not sep:
        name,text='Alex',line
    payload=dict(session=session,player=name[:32],name=name[:32],text=text.strip(),role='lobby')
    started=time.monotonic()
    try:
        req=Request(f'http://127.0.0.1:{PORT}/chat',json.dumps(payload).encode(),
                    {'Content-Type':'application/json'})
        with http.open(req,timeout=10) as res:
            result=json.load(res)
        generated=time.monotonic()-started
        if not result['lines']:
            print('[silent]' if result['skip'] else '[fallback]')
        for i,part in enumerate(result['lines']):
            if i:
                time.sleep(2 + min(len(part),55)/55 + random.uniform(0,0.95))
            print(part,flush=True)
        print(f"{generated:.2f}s | {result.get('source','legacy')} | {result.get('model','')}")
    except OSError as e:
        print('Check Start_AI and Ollama:',e)
