"""Offline regression tests for the live generation path. No real game traffic."""
from http.server import ThreadingHTTPServer
import json
import threading
import unittest
from unittest.mock import patch
from urllib.request import Request
from urllib.error import HTTPError

import live


def turn(text, uid="A", **kw):
    return dict(text=text, player=uid, name=uid, session="studio", role="survivor", **kw)


class DialogueTest(unittest.TestCase):
    def setUp(self):
        self.room=live.Room()
        self.seen=[]

    def reply(self,data,raw):
        def model(messages,timeout):
            self.assertGreater(timeout,0)
            self.seen.append(messages)
            return raw
        return self.room.reply(data,model=model)

    def test_role_and_activity(self):
        data=turn("where are you")
        data.update(role="beast",freeRound=True,guiding=True,gate="powered",pcs=0)
        self.assertEqual(self.reply(data,"i'm by the PC"),["i'm by the PC"])
        rules=self.seen[0][0]['content']
        for fragment in ('Beast','free round','guiding','powered','0 PCs'):
            self.assertIn(fragment,rules)
        self.assertNotIn("Ronaldo",rules)
        self.assertNotIn("boba",rules)

    def test_only_acknowledged_bubbles(self):
        self.reply(turn("any ideas",turn=5),"left door | wait for Sam")
        self.reply(turn("how",turn=6),"timing")
        self.assertEqual(len(self.seen[-1]),2)
        self.reply(turn("why",turn=7,heardTurn=5,heardCount=1),"it's closer")
        self.assertIn("left door",str(self.seen[-1]))
        self.assertNotIn("wait for Sam",str(self.seen[-1]))
        self.assertNotIn("timing",str(self.seen[-1]))
        self.reply(turn("why",uid="B",turn=8,lastSpeaker="A",lastTurn=5,lastCount=2),"about what?")
        self.assertNotIn("left door",str(self.seen[-1]))
        self.reply(turn("what",turn=9,heardTurn=5,heardCount=1),"over there")
        self.assertIn("wait for Sam",str(self.seen[-1]))

    def test_speaker_recall(self):
        self.reply(turn("my goat is Messi",turn=1),"i'm sticking with Ronaldo")
        self.reply(turn("who did i pick?",turn=2,heardTurn=1,heardCount=1),"Messi")
        self.assertIn("my goat is Messi",self.seen[-1][-1]["content"])
        self.assertNotIn("your football goat",self.seen[-1][0]['content'].lower())
        self.reply(turn("and yours?",turn=3,heardTurn=2,heardCount=1),"Ronaldo")
        self.assertIn("Ronaldo",self.seen[-1][0]['content'])

    def test_dispute_and_quotes(self):
        data=turn("i was finishing the last pc",dispute=True,
                  nearby=[dict(speaker="p1",text="you left me"),dict(speaker="game",text="https://example.org")])
        self.assertEqual(self.reply(data,"[skip]"),[])
        self.assertIn("you left me",self.seen[0][-1]["content"])
        self.assertNotIn("you left me",self.seen[0][0]["content"])
        self.assertNotIn("https",str(self.seen[0]))

    def test_context_routing(self):
        for msg,category in (("ur favorite band?", "music"),("coffee or tea?", "drink"),
                             ("best anime?", "anime"),("cr7 or Messi", "football"),("where is Hanoi?", "other")):
            self.assertEqual(live.topic(msg),category,msg)

    def test_emphasis(self):
        for message in ("RUN","BEHIND YOU RUN","WE MADE IT","HELP ME"):
            self.assertTrue(live.emphasis(message,{},99,0),message)
        for message in ("help","WHAT","who won","SHUT UP","I NEED HELP WITH HOMEWORK","PC"):
            self.assertFalse(live.emphasis(message,{},99,0),message)
        self.assertEqual(self.reply(turn("BEHIND YOU RUN",turn=2),"go now!"),["GO NOW"])
        self.assertEqual(self.reply(turn("HELP ME",turn=3,heardTurn=2,heardCount=1),"ON MY WAY"),["on my way"])

    def test_contextual_opinion(self):
        self.reply(turn("where is Hanoi?",turn=1),"Hanoi is in Vietnam")
        answer=self.reply(turn("do u love it?",turn=2,heardTurn=1,heardCount=1),
                          "i don't have feelings but Hanoi looks fun")
        self.assertEqual(answer,["Hanoi looks fun"])
        self.assertIn("Hanoi is in Vietnam",str(self.seen[-1]))
        self.assertNotIn("Ronaldo",str(self.seen[-1]))

    def test_role_correction(self):
        lines=iter(["i'm the beast","you got me there"])
        self.assertEqual(self.room.reply(turn("really?"),model=lambda *a,**kw:next(lines)),["you got me there"])
        self.assertTrue(live.mismatch(["i'm not even in the game"],dict(role="lobby")))
        self.assertFalse(live.mismatch(["i'm in the lobby"],dict(role="lobby")))
        self.assertTrue(live.mismatch(["Tango been playing this game since it launched"],dict(role="lobby")))
        self.assertTrue(live.mismatch(["i'm already behind you"],dict(role="survivor")))
        self.assertTrue(live.mismatch(["going to the pod now"],dict(role="beast",action="capture_self")))

    def test_irony(self):
        self.reply(turn("someone take his keyboard",turn=1),"you type more than him")
        self.reply(turn("look who's talking",turn=2,heardTurn=1,heardCount=1),"ok fair")
        self.assertIn("irony",self.seen[-1][0]["content"])
        self.assertIn("you type more than him",str(self.seen[-1]))

    def test_correct_subject(self):
        self.reply(turn("my brother unplugged my keyboard",turn=1),"mid round?")
        self.reply(turn("i meant my friend",turn=2,heardTurn=1,heardCount=1),"did your friend fix it?")
        self.assertIn("my friend unplugged my keyboard",self.seen[-1][-1]['content'])
        self.reply(turn("i meant my cousin",uid="B",turn=3),"what happened?")
        self.assertNotIn("keyboard",str(self.seen[-1]))

    def test_nickname_grounding(self):
        for candidate in ("just a friend checking on you","Tango been playing since launch","Sam"):
            self.assertEqual(self.reply(turn("who are u?"),candidate),[live.NICKNAME])
        self.assertEqual(self.reply(turn("what's ur name?"),"i'm Tango"),["i'm Tango"])
        self.assertEqual(self.reply(turn("who are u following?"),"Alex"),["alex"])
        self.assertEqual(self.reply(turn("are you a bot?"),"yeah i'm automated"),["yeah i'm automated"])

    def test_constraints(self):
        for raw in ("call 555 123 4567","@alex","/e wave","ok | !command","www.example.com","hey\n/dance"):
            self.assertIsNone(live.format_reply(raw,[],False),raw)
        self.assertEqual(live.format_reply("i’m IN! | Messi or Ronaldo?",[],False),["i'm in","Messi or Ronaldo?"])
        self.assertIsNone(live.format_reply("GOOD ONE!",["good one"],False))
        self.assertEqual(self.reply(turn("add me on discord"),"anything"),[])
        self.assertFalse(self.seen)

    def test_no_phrase_fallback(self):
        with self.assertRaises(TimeoutError):
            self.room.reply(turn("hey"),model=lambda *a,**k: (_ for _ in ()).throw(TimeoutError()))
        self.assertEqual(self.reply(turn("hey"),"/dance"),[])
        self.assertEqual(len(self.seen),2)
        self.assertFalse(self.room.pending)

    def test_bound_sessions(self):
        for i in range(95):
            self.reply(turn("hey",uid=str(i),turn=i+1),"hey")
            self.room.delivered(str(i),i+1,1,live.time.monotonic())
        self.assertEqual(len(self.room.people),32)
        self.assertEqual(len(self.room.pending),64)

    def test_http_bridge(self):
        with ThreadingHTTPServer(('127.0.0.1',0),live.Handler) as http:
            with patch.object(live,"PORT",http.server_port), patch.object(live,"generate",return_value="go left") as model:
                thread=threading.Thread(target=http.serve_forever,daemon=True)
                thread.start()
                def post(data):
                    req=Request(f'http://127.0.0.1:{live.PORT}/chat',json.dumps(data).encode(),{'Content-Type':'application/json'})
                    with live.http.open(req,timeout=3) as res:
                        return json.load(res)
                try:
                    result=post(turn("which way?",turn=1))
                    self.assertEqual(result['protocol'],2)
                    self.assertEqual(result['lines'],['go left'])
                    model.assert_called_once()
                    with self.assertRaises(HTTPError) as err:
                        post(turn("ok",nearby=[{'speaker':None}]))
                    self.assertEqual(err.exception.code,400)
                finally:
                    http.shutdown()
                    thread.join()


if __name__=="__main__":
    unittest.main()
