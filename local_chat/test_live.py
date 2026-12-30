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
    return dict(text=text, player=uid, name=uid, session="studio",sessionId="studio",roundId="1",
                channel="RBXGeneral",address="direct",selfUserId="555",selfUsername="Mira_7",
                selfDisplayName="Mira",messageId="test",role="survivor", **kw)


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
        self.assertEqual(self.reply(turn("why",uid="B",turn=8,lastSpeaker="A",lastTurn=5,lastCount=2),"about what?"),["why what?"])
        self.reply(turn("why did that happen",uid="B"),"about what?")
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

    def test_story_corrections_stay_with_the_speaker(self):
        history=[("my cat bumped my mouse","is the cat ok"),
                 ("wait i meant my dog","right"),
                 ("coffee or boba","boba")]
        for compact in (True,False):
            msg=live.prompt(turn("who bumped my mouse?"),history,False,compact)
            self.assertIn("my dog bumped my mouse",msg[-1]["content"])
            self.assertNotIn("cat",msg[-1]["content"])
            self.assertNotIn("boba",str(msg))
        self.reply(turn("my cat bumped my mouse",turn=1),"ouch")
        self.reply(turn("i meant my dog",turn=2,heardTurn=1,heardCount=1),"your dog?")
        self.reply(turn("who bumped my mouse?",uid="B",lastSpeaker="A",lastTurn=2,lastCount=1),"who?")
        self.assertNotIn("my dog",str(self.seen[-1]))
        self.reply(turn("who bumped my mouse?",turn=3),"your dog")
        self.assertIn("my dog bumped my mouse",str(self.seen[-1]))

    def test_merged_correction_and_repeated_fact(self):
        merged="my cat moved my mouse / wait i meant my dog"
        for text in [merged,merged+" / who moved my mouse?"]:
            msg=live.prompt(turn(text),[],False,True)
            self.assertIn("my dog moved my mouse",msg[-1]["content"])
            self.assertNotIn("cat",msg[-1]["content"])
        self.reply(turn("my goat is Messi",turn=1),"Messi")
        self.assertEqual(self.reply(turn("who did i pick?",turn=2,heardTurn=1,heardCount=1),"Messi"),["Messi"])

    def test_claims_ignore_answers_questions_and_unrelated_topics(self):
        history=[("i prefer tea over coffee","boba"),("my favorite sport is tennis","same"),
                 ("my sport is hockey?","yeah"),("what did i say","my goat is Ronaldo")]
        self.assertEqual(live.relevant_claim("what sport did i pick",history),"my favorite sport is tennis")
        self.assertEqual(live.relevant_claim("what drink did i pick",history),"i prefer tea over coffee")
        self.assertIsNone(live.relevant_claim("who is my goat",history))
        self.assertEqual(live.speaker_claims([("my dog went home / wait i meant my cat","")]),["my cat went home"])

    def test_skill_does_not_change_favorite(self):
        data=turn("so u switched teams now?")
        self.assertTrue(live.passing_followup(data,[("what about passing","Messi")]))
        self.assertFalse(live.passing_followup(data,[("who passed the test","Sam")]))
        self.assertFalse(live.consistent_pick(["Messi first Ronaldo second"]))
        self.assertFalse(live.consistent_pick(["Ronaldo passes better but Messi is my goat"]))
        self.assertTrue(live.consistent_pick(["i said Messi passes better i still pick Ronaldo"]))
        self.assertTrue(live.consistent_pick(["no i still root for Ronaldo"]))
        self.assertTrue(live.consistent_pick(["Ronaldo's still my pick"]))
        self.assertFalse(live.consistent_pick(["Ronaldo still has better passing"]))
        self.assertFalse(live.consistent_pick(["Ronaldo's passing is better"]))
        self.reply(turn("what about passing?",turn=1),"Messi passes better")
        answers=iter(["Messi first Ronaldo second","Messi for passing but Ronaldo overall"])
        result=self.room.reply(turn("so u switched teams now?",turn=2,heardTurn=1,heardCount=1),
                               lambda *_args,**_kw:next(answers))
        self.assertEqual(result,["Messi for passing but Ronaldo overall"])

    def test_consistent_personal_choice_under_fallback(self):
        for msg,wrong,right in (("coffee or boba?", "coffee please decaf", "boba"),
                                 ("boba or tea", "tea not boba", "boba"),
                                 ("Messi or Ronaldo?", "Messi", "Ronaldo")):
            replies=iter((wrong,right))
            self.assertEqual(self.room.reply(turn(msg),model=lambda *a,**kw:next(replies),compact=True),[right])
        self.assertEqual(self.reply(turn("coffee or boba"),"boba again as usual 奶茶太好喝了"),["boba"])
        self.assertEqual(self.reply(turn("coffee or boba"),"got myself some boba today yum"),["boba"])
        for msg in ("which did i pick coffee or boba?", "who passes better Messi or Ronaldo?",
                    "coffee or tea?", "my pick is coffee", "what about boba?"):
            self.assertIsNone(live.personal_choice(turn(msg)))
        self.assertIsNone(live.personal_choice(turn("boba or coffee",dispute=True)))
        self.reply(turn("i prefer coffee over boba",turn=1),"black or with milk?")
        self.assertEqual(self.reply(turn("what did i pick?",turn=2,heardTurn=1,heardCount=1),"coffee"),["coffee"])

    def test_dispute_and_quotes(self):
        data=turn("i was finishing the last pc",dispute=True,
                  nearby=[dict(speaker="p1",text="you left me"),dict(speaker="game",text="https://example.org")])
        self.assertEqual(self.reply(data,"[skip]"),[])
        self.assertIn("you left me",self.seen[0][-1]["content"])
        self.assertNotIn("you left me",self.seen[0][0]["content"])
        self.assertNotIn("https",str(self.seen[0]))

    def test_my_choice_and_your_choice(self):
        for compact in (True,False):
            room=live.Room()
            def talk(q,n,raw,user="A"):
                return room.reply(turn(q,uid=user,turn=n,heardTurn=n-1,heardCount=1),compact=compact,
                                  model=lambda *a,**kw:raw)
            talk("pizza or pasta?",1,"pasta")
            talk("i prefer pizza",2,"with what toppings?")
            talk("where is Hanoi",3,"Vietnam")
            replies=iter(["pizza","pasta"])
            self.assertEqual(room.reply(turn("and what did you pick earlier?",turn=4,heardTurn=3,heardCount=1),
                compact=compact,model=lambda *a,**kw:next(replies)),["pasta"])
            self.assertEqual(talk("what did i pick?",5,"pizza"),["pizza"])
            self.assertEqual(talk("what did you pick?",6,"which one?",user="B"),["which one?"])
        self.assertIsNone(live.own_choice(turn("what did u pick?"),[("cats or dogs","you said cats")]))
        self.assertIsNone(live.own_choice(turn("what did u pick?"),[("cats or dogs","both")]))
        self.assertIsNone(live.own_choice(turn("what did i pick?"),[("cats or dogs","cats")]))

    def test_personal_topic_stays_off_the_map(self):
        self.reply(turn("what anime do you like most?",turn=1),"Haikyuu")
        self.assertEqual(self.reply(turn("why that one",turn=2,heardTurn=1,heardCount=1),
            "every rally feels intense reminds me of surviving in the facility"),["every rally feels intense"])
        self.assertNotIn("playing as a survivor",self.seen[-1][0]["content"])
        self.assertIn("Haikyuu",str(self.seen[-1]))
        self.reply(turn("what map is this",turn=3,heardTurn=2,heardCount=1),"which room are you in?")
        self.assertNotIn("no game analogies",self.seen[-1][0]["content"])

    def test_followup_after_a_new_joke(self):
        previous=[("what anime do you like most?", "Haikyuu"),("why that one","every rally feels intense")]
        joke=("bro is fighting the wall","the wall won")
        for compact in (False,True):
            prompt=live.prompt(turn(joke[0]),previous,False,compact)
            self.assertNotIn("Haikyuu",str(prompt))
            history=previous+[joke]
            for follow in ("why that one","you said something else before"):
                msg=live.prompt(turn(follow),history,False,compact)
                self.assertEqual(str(msg).count("the wall won"),1)
                self.assertNotIn("Haikyuu",str(msg))
                self.assertNotIn("survivor",msg[0]["content"])
            self.assertIn("Haikyuu",str(live.prompt(turn("best anime?"),history,False,compact)))
        self.reply(turn(joke[0],turn=1),joke[1])
        attempts=iter(["nope that was the first reply","wait what did i say?"])
        answer=self.room.reply(turn("you said something else before",turn=2,heardTurn=1,heardCount=1),
                               model=lambda *a,**kw:next(attempts))
        self.assertEqual(answer,["wait what did i say?"])

    def test_context_routing(self):
        for msg,category in (("ur favorite band?", "music"),("coffee or tea?", "drink"),
                             ("best anime?", "anime"),("cr7 or Messi", "football"),("where is Hanoi?", "other")):
            self.assertEqual(live.topic(msg),category,msg)

    def test_emphasis(self):
        for message in ("RUN","BEHIND YOU RUN","WE MADE IT","HELP ME"):
            self.assertTrue(live.emphasis(message,{},99,0),message)
        for message in ("help","WHAT","who won","SHUT UP","I NEED HELP WITH HOMEWORK","PC"):
            self.assertFalse(live.emphasis(message,{},99,0),message)
        self.assertEqual(self.reply(turn("BEHIND YOU RUN",turn=2),"go now!"),["TY"])
        self.assertEqual(self.reply(turn("HELP ME",turn=3,heardTurn=2,heardCount=1),"WHICH POD?"),["which pod?"])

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
            self.assertEqual(self.reply(turn("who are u?"),candidate),["Mira"])
        self.assertEqual(self.reply(turn("what's ur name?"),"i'm Tango"),["Mira"])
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

    def test_neural_turn_hints(self):
        for text,kind in [('wdym by that','clarify'),('but why tho','reason'),
                          ('i meant my dog','correction'),('who did i pick','recall'),
                          ('skill issue bro','tease'),('','neutral')]:
            self.assertEqual(live.turn_type(text),kind,text)
        self.assertTrue(live.mismatch(['i just ran from a ghost in the lobby'],turn('really')))
        before=[("what's your pick","boba"),("where is Hanoi","Vietnam"),("what about passing","Messi")]
        compact=live.prompt(turn("why tho"),before,False,True)
        self.assertLess(len(compact),len(live.prompt(turn("why tho"),before,False)))
        self.assertIn("Messi",str(compact))
        self.assertIn("reason",compact[0]["content"])

    def test_recovery_without_restart(self):
        calls=[]
        def model(msgs,timeout):
            calls.append((msgs,timeout))
            if len(calls)<3:
                raise TimeoutError("late response")
            return "back now"
        queue=live.InferenceQueue()
        with ThreadingHTTPServer(("127.0.0.1",0),live.Handler) as http, \
            patch.object(live,"PORT",http.server_port),patch.object(live,"queue",queue), \
            patch.object(live,"generate",model),patch.object(live,"MODEL","qwen3:4b"), \
            patch.object(live,"INSTALLED",{"qwen2.5:3b"}),patch.dict(live.os.environ,{"ROC_MODEL":""}):
            thread=threading.Thread(target=http.serve_forever,daemon=True)
            thread.start()
            def send(n):
                pkt=turn("still here?",turn=n)
                req=Request(f'http://127.0.0.1:{live.PORT}/chat',json.dumps(dict(pkt,player="1")).encode(),{'Content-Type':'application/json'})
                with live.http.open(req,timeout=4) as res:
                    return json.load(res)
            try:
                for n in (1,2):
                    with self.assertRaises(HTTPError) as err:
                        send(n)
                    self.assertEqual(err.exception.code,504)
                    self.assertFalse(queue.active)
                    self.assertGreater(queue.resume,live.time.monotonic())
                    queue.resume=0
                self.assertEqual(send(3)["lines"],["back now"])
                self.assertEqual(live.MODEL,"qwen2.5:3b")
                self.assertEqual(queue.failures,0)
                self.assertGreater(calls[0][1],12)
                self.assertIn("One short sentence.",str(calls[2][0]))
            finally:
                http.shutdown()
                thread.join()

    def test_queue_order_and_coalescing(self):
        q=live.InferenceQueue()
        def deadline():return live.time.monotonic()+3
        self.assertIsNone(q.enter("active",deadline()))
        order=[]
        def enter(key,n):
            result=q.enter(key,deadline())
            order.append((n,result))
            if result is None:
                q.leave(.1,False)
        threads=[]
        try:
            for n,key in enumerate(["a","b","a","c","d","e","f"]):
                t=threading.Thread(target=enter,args=(key,n),daemon=True)
                t.start()
                threads.append(t)
                with q.condition:
                    self.assertTrue(q.condition.wait_for(lambda:key in q.waiting,1))
                if n==2:
                    threads[0].join(1)
                    self.assertEqual(order,[(0,"superseded")])
            self.assertEqual(q.enter("overflow",deadline()),"busy")
        finally:
            q.leave(.1,False)
            for t in threads:t.join(2)
        self.assertEqual(order[1:],[(i,None) for i in [2,1,3,4,5,6]])
        self.assertFalse(q.waiting or q.active)

    def test_long_run_no_pending_growth(self):
        q=live.InferenceQueue()
        for i in range(5000):
            self.assertIsNone(q.enter(i,live.time.monotonic()+1))
            q.leave(.1,i%63==0)
            q.resume=0
        self.assertFalse(q.waiting or q.active)
        self.assertLessEqual(q.failures,4)

    def test_http_bridge(self):
        with ThreadingHTTPServer(('127.0.0.1',0),live.Handler) as http:
            with patch.object(live,"PORT",http.server_port), patch.object(live,"generate",return_value="go left") as model:
                thread=threading.Thread(target=http.serve_forever,daemon=True)
                thread.start()
                def post(data):
                    req=Request(f'http://127.0.0.1:{live.PORT}/chat',json.dumps(dict(data,player="1")).encode(),{'Content-Type':'application/json'})
                    with live.http.open(req,timeout=3) as res:
                        return json.load(res)
                try:
                    url=f'http://127.0.0.1:{live.PORT}/health'
                    with live.http.open(url,timeout=3) as response:
                        self.assertEqual(json.load(response),dict(service="ROC",release="5.3",protocol=2,scoped=True))
                    for headers in ({"Origin":"https://example.invalid"},{"Host":"other"}):
                        with self.assertRaises(HTTPError) as error:
                            live.http.open(Request(url,headers=headers),timeout=3)
                        self.assertEqual(error.exception.code,403)
                    with patch.object(live.queue,'enter',return_value="superseded"):
                        skipped=post(turn("which way?",turn=1))
                        self.assertTrue(skipped["skip"])
                        self.assertEqual(skipped["target"],"1")
                        self.assertEqual(skipped["messageId"],"test")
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
