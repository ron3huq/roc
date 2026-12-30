"""Try a conversation against the active local server. No game messages are sent."""
import json
import random
import os
import re
import time
from urllib.request import Request
from live import http, PORT, consistent_pick

# Each expectation checks one concrete property. The remaining questions are
# deliberately open so the person testing can judge the actual installed model.
ACCOUNT=os.getenv("ROC_TEST_NAME","Nova")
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
    ("Alex", "so u switched teams now?", consistent_pick),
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
  ("Sam","who are u?", ACCOUNT),
  ("Sam","what's the capital of france / wait i meant italy", "Rome"),
 )

MEMORY_CHECKS=(
 ("Blair","my cat bumped my mouse",None),
 ("Blair","wait i meant my dog","dog"),
 ("Alex","my dog stole my sandwich",None),
 ("Blair","coffee or boba","boba"),
 ("Blair","who bumped my mouse?","dog"),
 ("Alex","what did my dog take?","sandwich"),
 ("Blair","what did my dog do?","mouse"),
 ("Alex","who are u?",ACCOUNT),
 ("Alex","i prefer tea over coffee",None),
 ("Alex","my favorite sport is volleyball",None),
 ("Alex","what drink did i pick?","tea"),
 ("Alex","what sport did i tell u i like?","volleyball"),
 ("Blair","what is 12 times 17?","204|two hundred"),
 ("Alex","shut up",None),
 ("Alex","hey are u still here",None),
 ("Alex","i said it twice and u still forgot",None),
 ("Alex","what's the capital of vietnam?","Hanoi"),
 ("Alex","why do you like it?",None),
 )

SITUATIONS=(("Alex","who are you",ACCOUNT),("Sam","are you a bot","automated"),
            ("Alex","can you save me","lobby"),("Sam","no the other one",r"\?"))
heard={}
def request_turn(session,name,text):
    uid=str(list(dict.fromkeys([key[1] for key in heard if key[0]==session]+[name])).index(name)+10)
    payload=dict(session=session,sessionId=session,player=uid,name=name[:32],text=text.strip(),role='lobby',
                 selfDisplayName=ACCOUNT,selfUsername="TestAccount",selfUserId="1",channel="RBXGeneral",
                 roundId="1",address="direct",messageId=str(time.time_ns()))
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
            lines=result.get("lines") or []
            matches=expected(lines) if callable(expected) else re.search(expected," ".join(lines),re.I)
            if matches:
                passed+=1
            else:
                print("Check this answer. Expected",getattr(expected,"__name__",expected))
    print(f"\nContext checks {passed}/{targets}. Replies from Qwen {generated}/{len(cases)}.")
    print("Read the open replies above to judge tone. This does not measure game timing.")


def main():
    print("Start_AI must show Ready. Test before entering the game.")
    print("Type Alex: hello or Blair: yo. /situations, /check, /screen or /memory runs a chat replay. /bye exits.")
    session = 'test'+str(time.time_ns())
    suites={"/situations":SITUATIONS,"/screen":SCREEN_CHECKS,"/check":CHECKS,"/memory":MEMORY_CHECKS}
    while True:
        line=input('> ').strip()
        if line=='/bye':
            break
        if not line:
            continue
        try:
            if line in suites:
                check(suites[line])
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
