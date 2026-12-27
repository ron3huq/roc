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

    def test_topics(self):
        self.assertEqual(self.ask("messi or ronaldo","messi|how about you?"),['messi','how about you?'])
        self.ask("why","passing")
        self.assertIn("Messi",self.context()['guide'])
        self.assertEqual(self.calls[-1][-2]['role'],'assistant')
        self.ask("nah","why tho","2")
        self.assertEqual(len(self.calls[-1]),2)
        self.assertTrue(self.context()['room'])

    def test_conversation(self):
        self.ask("camping is unfair","depends on the situation")
        self.ask("what if theres one pc left","i'd check the last pc")
        self.assertIn("rescue",self.context()["guide"])
        self.ask("u sound like a wikipedia page","my bad, lecture over")
        self.assertIn("joke",self.context()["guide"])
        self.ask("where is italy","southern europe")
        self.assertIn("factual",self.context()["guide"])
        self.assertNotIn("rescue",self.context()["guide"])
        self.ask("my fav map is airport","got it")
        self.ask("my fav map is homestead","fair pick")
        self.ask("what is my favorite map","homestead")
        self.assertEqual(self.context()['speaker favorite map'],'homestead')
        self.ask("what is my favorite map","not sure","2")
        self.assertNotIn('speaker favorite map',self.context())
        self.assertIsNone(server.clean("A: yo|B: hey",[]))

    def test_tone(self):
        self.ask('ur trash lol')
        self.assertIn("light",self.context()['guide'])
        self.ask('u suck')
        self.ask('shut up')
        self.assertIn("end the argument",self.context()['guide'])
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
        self.assertEqual(server.clean('one|two|three',[]),['one','two'])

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
