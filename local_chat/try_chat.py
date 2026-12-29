"""Try a conversation against the active local server. No game messages are sent."""
import json
import random
import re
import time
from urllib.request import Request
from live import http, PORT

# Each expectation checks one concrete property. The remaining questions are
# deliberately open so the person testing can judge the actual installed model.
CHECKS = (
    ("Alex", "my favorite anime is Naruto", None),
    ("Blair", "coffee or boba?", "boba"),
    ("Alex", "what anime do i like?", "Naruto"),
    ("Alex", "no i meant yours", "Haikyuu"),
    ("Blair", "what if there were no pearls?", "tea"),
    ("Blair", "but why tho?", "tea|sugar"),
    ("Alex", "what anime is Goku from?", "Dragon Ball"),
    ("Alex", "what's the capital of france / wait i meant italy", "Rome"),
    ("Blair", "my fps dropped", None),
    ("Blair", "my cat bumped my mouse", "cat"),
    ("Blair", "i meant my dog", "dog"),
    ("Alex", "messi or ronaldo?", "Ronaldo"),
    ("Alex", "what if it's a header in the last minute?", "Ronaldo"),
    ("Alex", "what about passing?", "Messi"),
    ("Alex", "so u switched teams now?", "Messi.*Ronaldo"),
    ("Alex", "my goat is Messi", "Ronaldo"),
    ("Blair", "who's your goat?", "Ronaldo"),
    ("Alex", "who did i pick?", "Messi"),
    ("Alex", "and yours?", "Ronaldo"),
    ("Blair", "is cereal soup?", None),
    ("Blair", "why do you think that?", None),
)


SCREEN_CHECKS=(
  ("Alex","do you know where Hanoi is?", "Vietnam"),
  ("Alex","do you love it?",None),
  ("Alex","why tho?",None),
  ("Blair","coffee or boba?", "boba"),
  ("Blair","but why?",None),
  ("Alex","what anime u like most?", "Haikyuu"),
  ("Blair","my goat is Messi",None),
  ("Blair","who did i pick?", "Messi"),
  ("Blair","and yours?", "Ronaldo|Cristiano"),
  ("Blair","what about passing?", "Messi"),
  ("Blair","so u switched teams now?",None),
  ("Sam","BEHIND YOU RUN",None),
  ("Sam","SHUT UP",None),
  ("Sam","thats rich coming from u",None),
  ("Sam","who are u?", "Tango"),
  ("Sam","what's the capital of france / wait i meant italy", "Rome"),
 )

heard={}
def request_turn(session,name,text):
    payload=dict(session=session,player=name[:32],name=name[:32],text=text.strip(),role='lobby')
    previous,count=heard.get((session,name),(0,0))
    payload.update(turn=previous+1,heardTurn=previous,heardCount=count)
    req=Request(f'http://127.0.0.1:{PORT}/chat',json.dumps(payload).encode(),
                {'Content-Type':'application/json'})
    with http.open(req,timeout=22) as res:
        result=json.load(res)
        heard[session,name]=(previous+1,len(result.get("lines") or []))
        return result


def show(session,name,text,pace=True):
    started=time.monotonic()
    result=request_turn(session,name,text)
    generated=time.monotonic()-started
    if not result['lines']:
        print('[silent]' if result['skip'] else '[no reply]')
    for i,part in enumerate(result['lines'] or []):
        if i and pace:
            time.sleep(2 + min(len(part),55)/55 + random.uniform(0,0.95))
        print(part,flush=True)
    print(f"{generated:.2f}s | {result.get('source','legacy')} | {result.get('model','')}")
    return result


def check(cases=CHECKS):
    session='check'+str(time.time_ns())
    passed=targets=generated=0
    for name,text,expected in cases:
        print(f'\n{name}> {text}',flush=True)
        result=show(session,name,text,pace=False)
        if result.get("lines") and result.get("source","").startswith("qwen"):
            generated+=1
        if expected:
            targets+=1
            if re.search(expected,' '.join(result.get("lines") or []),re.I):
                passed+=1
            else:
                print("Check this answer. Expected",expected)
    print(f"\nContext checks {passed}/{targets}. Replies from Qwen {generated}/{len(cases)}.")
    print("Read the open replies above to judge tone. This does not measure game timing.")


def main():
    print("Start_AI must show Ready. Test before entering the game.")
    print("Type Alex: hello or Blair: yo. /check or /screen runs a chat replay. /bye exits.")
    session = 'test'+str(time.time_ns())
    while True:
        line=input('> ').strip()
        if line=='/bye':
            break
        if not line:
            continue
        try:
            if line in ("/check","/screen"):
                check(SCREEN_CHECKS if line=="/screen" else CHECKS)
                session='test'+str(time.time_ns())
                continue
            name,sep,text=line.partition(':')
            if not sep:
                name,text='Alex',line
            if name.strip() and text.strip():
                show(session,name.strip(),text)
        except OSError as e:
            print('Check Start_AI and Ollama:',e)


if __name__=="__main__":
    main()
