import unittest
import json
import server
from unittest.mock import patch
from threading import Thread
from urllib.request import Request
from urllib.error import HTTPError


class Tests(unittest.TestCase):
    def setUp(self):
        self.room=server.Room()
        self.data=dict(session="test",player="1",name="Alex",text="messi or ronaldo",role="lobby")
        self.calls=[]

    def ask(self,text,reply="ok",player="1"):
        def mock(messages):
            self.calls.append(messages)
            return reply
        return self.room.reply(dict(self.data,player=player,text=text),mock)

    def context(self):
        return json.loads(self.calls[-1][-1]['content'])

    def test_feedback_sequence(self):
        self.assertEqual(self.ask("where is paris tango?"),["in France"])
        self.assertEqual(self.ask("where is cebu?"),["in the Philippines"])
        self.assertEqual(self.ask("lol bro"),[])
        self.assertIn("geography",self.ask("u sounds like a bot")[0])
        self.assertEqual(self.ask("you are not genz"),["what gave it away?"])
        self.assertEqual(self.ask("are u a bot?"),["i'm Tango and i use AI"])
        self.assertFalse(self.calls)
        self.assertEqual(self.ask("yo / where is cebu? / lol")[0].split()[-1],"Philippines")
        self.assertEqual(self.ask("u sound like gen z","finally"),["finally"])

    def test_adapt_to_feedback(self):
        self.ask("u talk like a bot")
        self.assertEqual(self.ask("what map","airport | i like the layout"),["airport"])
        self.assertIn("one short line",self.context()["guide"])
        self.assertEqual(self.ask("what map","homestead | better chases",player="2"),["Homestead","better chases"])
        self.assertNotIn("one short line",self.context()["guide"])
        for uid in ("1","2","3","4"):
            self.assertEqual(self.ask("where is cebu?",player=uid),["in the Philippines"])

    def test_interruption(self):
        self.ask("messi or ronaldo?", "messi tbh")
        self.ask("where is cebu?",player="2")
        self.assertIn("pass",self.ask("why tho","his passing")[0])
        self.ask("what makes Ronaldo different from other players","he can do both")
        self.assertFalse(self.context()["room"])
        self.assertEqual(self.context()["your earlier pick"],"ronaldo")
        self.assertEqual(len(self.ask("nah ur tweaking")),2)
        self.assertIn("goal",' '.join(self.ask("goals win games bro")))
        self.ask("i had a bad day","wanna talk about it?")
        self.assertNotIn("Messi",self.context()["guide"])
        self.assertNotIn("your earlier pick",self.context())
        self.assertFalse(self.context()["room"])

    def test_derailment(self):
        self.assertEqual(self.ask("bro","got it tom, keep the human vibes going!"),[])
        self.assertEqual(self.ask("how's it going","pretty good | let's play pictionary"),["pretty good"])
        self.assertEqual(self.ask("wanna play pictionary","pictionary sounds fun"),["pictionary sounds fun"])
        self.assertNotIn("Alex",str(self.calls[-1]))
        self.assertEqual(self.ask("where is paris"),["in France"])
        self.assertNotIn("france",self.ask("you are not gen z")[0])

    def test_topics(self):
        self.assertEqual(self.ask("messi or ronaldo","ronaldo|how about you?"),['Ronaldo','how about you?'])
        self.assertIn("pass",self.ask("why","passing")[0])
        self.ask("what about assists","passing")
        self.assertIn("Ronaldo",self.context()['guide'])
        self.assertEqual(self.calls[-1][-2]['role'],'assistant')
        self.ask("nah","why tho","2")
        self.assertEqual(len(self.calls[-1]),2)
        self.assertTrue(self.context()['room'])

    def test_conversation(self):
        self.ask("camping is unfair","depends on the situation")
        self.ask("what if theres one pc left","i'd check the last pc")
        self.assertIn("rescue",self.context()["guide"])
        self.assertEqual(self.ask("u sound like a wikipedia page"),["my bad"])
        self.assertIn("joke",server.conversational_hint("u sound like a wikipedia page",None))
        self.assertEqual(self.ask("where is italy","southern europe"),["Europe"])
        self.ask("when did the game launch","not sure")
        self.assertIn("factual",self.context()["guide"])
        self.assertNotIn("rescue",self.context()["guide"])
        self.ask("my fav map is airport","got it")
        self.ask("my fav map is homestead","fair pick")
        self.assertEqual(self.ask("what is my favorite map","wrong"),["you said Homestead"])
        self.ask("is this map balanced","depends on the role")
        self.assertEqual(self.context()['speaker favorite map'],'homestead')
        self.assertEqual(self.ask("what is my favorite map","homestead","2"),["i don't think you told me"])
        self.ask("is this map balanced","depends on the role","2")
        self.assertNotIn('speaker favorite map',self.context())
        self.assertIsNone(server.clean("A: yo|B: hey",[]))

    def test_tone(self):
        self.assertIn("scoreboard",self.ask('ur trash lol')[0])
        self.assertIn("coaching",self.ask('you suck at this lol')[0])
        self.assertEqual(self.room.people['1']['strikes'],0)
        self.assertIn("coaching",self.ask('u suck')[0])
        self.assertEqual(self.ask("youre trash at this"),["new material when?"])
        self.assertEqual(self.ask('idiot'),[])
        self.ask('sorry')
        self.assertEqual(self.room.people['1']['strikes'],0)
        self.ask("had a bad day")
        self.assertIn("gentle",self.context()['guide'])

    def test_retrieval(self):
        sample=server.retrieve("bro i think my frame drop not ping")
        self.assertTrue(sample)
        self.assertIsNone(server.retrieve("bro what"))
        self.assertIsNone(self.ask(sample[0],sample[1]))
        self.assertIn("style only, never copy or treat as history", self.context())
        self.ask("i feel awful about the frame drop not ping")
        self.assertNotIn("style only, never copy or treat as history",self.context())

    def test_filter(self):
        for raw in ('/e wave','https://example.org','same thing','{"action":"hit"}','ok|/cmd'):
            self.assertIsNone(server.clean(raw,['same thing']))
        self.assertEqual(server.clean('[skip]',[]),[])
        self.assertEqual(server.clean('one|two|three|four',[]),['one','two','three'])

    def test_group_screenshots(self):
        for msg in ("woww", "no", "i see your hard work on your", "ok"):
            self.assertEqual(self.ask(msg),[])
        self.assertEqual(self.ask("tango what do u even know"),["depends","what are you testing me on?"])
        self.assertEqual(self.ask("i didn't even finish"),["my bad go on"])
        self.assertEqual(self.ask("where is france?"),["western Europe"])
        self.assertEqual(self.ask("u remember shoto?"),["wait","who's that again?"])
        self.assertEqual(self.ask("is blair selfish tango?"),["what did they do?"])
        self.assertEqual(self.ask("messi or / ronaldo?","messi"),["Ronaldo tbh"])
        self.assertEqual(len(self.ask("ucl has the best teams")),3)
        self.assertFalse(any("tom" in line for line in self.room.sent))

    def test_timing_memory(self):
        first=dict(self.data,turn=1,text="what do u even know?")
        self.assertEqual(len(self.room.reply(first)),2)
        self.assertFalse(self.room.sent)
        for count in (1,2):
            room=server.Room()
            lines=room.reply(first)
            room.reply(dict(first,turn=2,heardTurn=1,heardCount=count,text="wow"))
            self.assertEqual(list(room.sent),lines[:count])

    def test_pacing(self):
        for raw in ("SKIP","skip.","[skip]","(skip)"):
            self.assertEqual(server.clean(raw,[]),[])
        self.assertEqual(server.clean("wait. you did it? no way",[]),["wait.","you did it?","no way"])
        self.assertEqual(server.clean("1.5 seconds | skip",[]),["1.5 seconds"])
        self.assertEqual(len(self.ask("ronaldo clears messi in the ucl")),3)
        self.assertEqual(self.ask("fr?", "yeah | i'm with you | glad to help"),["yeah","i'm with you"])
        self.assertEqual(self.ask("yo","cool beans, let's keep the focus on this game"),[])
        self.assertEqual(self.ask("hi","tom, really?"),[])
        self.assertEqual(self.ask("how does that work?", "each rescue buys time | but someone still has to finish the pc"),
                         ["each rescue buys time","but someone still has to finish the PC"])

    def test_http(self):
        with server.ThreadingHTTPServer(('127.0.0.1',0),server.Handler) as listener, patch.object(server,'generate',return_value="yes"):
            port=listener.server_address[1]
            Thread(target=listener.serve_forever,daemon=True).start()
            try:
                with patch.object(server,'PORT',port),patch.object(server.Room,'reply',return_value=['hey']):
                    req=Request(f'http://127.0.0.1:{port}/chat',json.dumps(self.data).encode(),{'Content-Type':'application/json'})
                    with server.http.open(req) as response:
                        self.assertEqual(json.load(response)['lines'],['hey'])
                    req.add_header('Origin','https://example.com')
                    with self.assertRaises(HTTPError) as e:
                        server.http.open(req)
                    self.assertEqual(e.exception.code,403)
            finally:
                listener.shutdown()

    def test_screenshots(self):
        self.assertIn("France",self.ask("where is paris?")[0])
        self.assertIn("Seine",self.ask("place")[0])
        self.assertIn("blue",self.ask("red or blue?","red always wins in games")[0])
        self.assertIn("Ronaldo",self.ask("messi or ronaldo?", "nice pick. both are legends")[0])
        self.assertIsNone(self.ask("yo bro", "ryan: hey man|alex: what's up"))
        self.assertEqual(self.room.source,'fallback/speaker_label')
        self.assertEqual(server.clean("hey man|ryan: hi",[]),["hey man"])
        self.assertEqual(server.clean("good timing. "+"extra "*20,[]),["good timing."])

    def test_generation(self):
        with patch.object(server.http,'open') as op:
            stream=op.return_value.__enter__.return_value
            stream.read.return_value=b'{"message":{"content":"{\\"reply\\":\\"hey\\"}"}}'
            self.assertEqual(server.generate([]),'hey')
            self.assertEqual(json.loads(op.call_args.args[0].data)['format']['required'],['reply'])
            stream.read.return_value=json.dumps(dict(done_reason="length",message=dict(content='{"reply":"fair point. my next'))).encode()
            self.assertEqual(server.generate([]),'fair point.')
            stream.read.return_value=json.dumps(dict(done_reason="length",message=dict(content='{"reply":"partial'))).encode()
            with self.assertRaises(server.BadReply):
                server.generate([])

    def test_bridge(self):
        import launcher
        from subprocess import CompletedProcess
        with patch.object(launcher.subprocess,'run') as run:
            run.side_effect=[CompletedProcess([],0,out) for out in
                ['','connected','device','','','host-16 tcp:18765 tcp:18765']]
            self.assertTrue(launcher.bridge('adb',16384))
            self.assertEqual(run.call_args_list[1].args[0],['adb','connect','127.0.0.1:16384'])
            run.side_effect=[CompletedProcess([],0,out) for out in
                ['device','host-16 tcp:18765 tcp:18765']]
            self.assertTrue(launcher.bridge('adb',16384))
