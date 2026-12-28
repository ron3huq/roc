"""Replay multi-speaker chat with deterministic fake completions, no game needed."""
import json
import unittest
from unittest.mock import patch
import dialogue
import server


class Replay(unittest.TestCase):
    def setUp(self):
        self.room=server.Room()
        self.calls=[]
        self.turn=0
        self.last={}

    def ask(self,text,who='A',reply=None,heard=3,role="lobby"):
        self.turn+=1
        data=dict(session="chat",player=who,name=who,role=role,text=text,turn=self.turn,
                  heardTurn=self.last.get(who,0),heardCount=heard)
        def completion(messages):
            self.calls.append(messages)
            if reply is None:
                self.fail("unexpected model call on "+text)
            return reply
        result=self.room.reply(data,completion)
        self.last[who]=self.turn
        for line in result or []:
            self.assertRegex(line,r"^[\w ']+[?]?$")
            self.assertNotRegex(line,r"\bskip\b")
        return result

    def test_location_hypothetical(self):
        self.assertEqual(self.ask("if u could live anywhere where u going"),["Tokyo"])
        self.ask("coffee or boba","B")
        self.assertIn("Japan",self.ask("just tell me where")[0])
        for t in ("wait u actually believe that or u just talking",
                  "cuz what u just said doesnt even match what u said earlier",
                  "u literally switched up ur whole story in two seconds",
                  "so which one is it then pick a side",
                  "if ur so sure about it then explain why u changed ur mind",
                  "oh so u have no real reason u just felt like saying it"):
            lines=self.ask(t)
            self.assertTrue(lines)
            self.assertNotRegex(" ".join(lines),r"desert|oasis|camping|i live in|i'm in")
        self.assertIn("snack",self.ask("why","B")[0])
        self.assertNotIn("school tomorrow"," ".join(self.ask("u got school tomorrow?")))
        self.assertIn("Paramore"," ".join(self.ask("what kinda music u into")))
        self.ask("u into anime or nah")
        self.assertEqual(self.ask("what anime u like most"),["Haikyuu"])
        self.assertIn("team"," ".join(self.ask("why")))
        self.assertIn("Nekoma"," ".join(self.ask("name one")))

    def test_game_weather_movie(self):
        self.assertIn("round",self.ask("wyd tango")[0])
        self.assertIn("survivors",self.ask("wyd",role="beast")[0])
        self.assertIn("check"," ".join(self.ask("whats the weather like over there")))
        self.assertIn("Coco",self.ask("whats the last movie that actually hit")[0])
        self.assertIn("rematch"," ".join(self.ask("u ever get mad enough to rage quit")))
        self.assertIn("Tokyo",self.ask("if you could move to another country where would you go")[0])

    def test_choice_consistency(self):
        self.ask("cats or dogs?",reply="dogs tbh")
        self.ask("cats or dogs?", "B", "cats")
        self.assertEqual(self.ask("why", reply="i'd pick cats"),["still dogs"])
        self.assertEqual(self.ask("dogs or cats?","B"),["still cats"])
        self.assertEqual(self.ask("pick a side"),["still dogs"])
        self.ask("i like jazz",reply="favorite album?")
        self.ask("actually i prefer rock",reply="what band?")
        self.assertEqual(self.ask("what did i say i like?"),["you said rock"])
        self.assertNotIn("rock",self.ask("what do i like?","B")[0])

    def test_banter_vs_bad_day(self):
        self.ask("watch this")
        self.ask("i'm having a bad day","B","what happened?")
        self.assertIn("show"," ".join(self.ask("i fell")))
        self.assertIn("no rush",self.ask("i fell","B"))
        self.assertEqual(self.ask("YES FINALLY MADE IT","B"),["THERE YOU GO"])
        self.assertIn("actually"," ".join(self.ask("finally made it")))
        self.ask("he called me an idiot")
        self.assertEqual(self.room.people["A"]["strikes"],0)
        self.assertIn("scoreboard",self.ask("ur trash lol")[0])
        self.assertEqual(self.ask("my bad"),["we're good"])

    def test_context_not_delivered(self):
        self.ask("favorite anime?")
        self.ask("why",heard=0,reply="why what?")
        self.assertNotIn("Haikyuu",str(self.calls[-1]))
        self.ask("what is the best way to time a jump?",reply="jump at the edge")
        self.assertNotIn("your preference and reasons",str(self.calls[-1]))

    def test_facts(self):
        self.assertEqual(self.ask("what's the capital of vietnam?"),["Hanoi"])
        self.assertEqual(self.ask("where is it?"),["Vietnam"])
        self.assertEqual(self.ask("and Japan?"),["Tokyo"])
        self.assertEqual(self.ask("where is Manila?"),["in the Philippines"])
        self.assertEqual(self.ask("which continent?"),["Asia"])
        self.assertEqual(self.ask("where is Brazil?"),["South America"])
        self.assertEqual(self.ask("what's its capital?"),["Brasília"])

    def test_meaningful_split(self):
        self.assertEqual(server.clean("i get the pressure, but he still has to create that chance",[]),
                         ["i get the pressure","but he still has to create that chance"])
        self.assertEqual(server.clean("yeah, fair enough",[]),["yeah, fair enough"])
        self.assertEqual(self.ask("u changed ur mind",reply="i was just messing around"),[])
        self.assertFalse(self.ask("what do you think?",reply="cool | skip"))

    def test_new_subject(self):
        self.ask("if u could go anywhere where would u go")
        self.assertEqual(self.ask("what about school"),["nah no school for me"])
        self.ask("why",reply="no classes here")
        self.assertNotIn("your preference and reasons",json.loads(self.calls[-1][-1]["content"]))
        self.ask("u like anime?",reply="yeah")
        self.ask("what anime is Goku from?",reply="Dragon Ball")
        self.assertNotIn("Haikyuu",str(self.calls[-1]))

    def test_style(self):
        self.assertEqual(dialogue.style("i'd go for Tokyo, tbh!", "WHAT CITY"),"I'D GO FOR Tokyo TBH")
        self.assertEqual(dialogue.style("THAT'S MY PICK.", "why"),"that's my pick")
        self.assertEqual(dialogue.style("I'm from there?", "huh"),"i'm from there")
        self.assertEqual(self.ask("what's next?",reply="no clue | got any other topics?"),["no clue"])
        for raw in ("my number is 123 456 7890","try discord","example.com","add @alex","skip"):
            self.assertFalse(dialogue.style(raw,"ok"))
        self.assertFalse(self.ask("give me a hint",reply="https://example.com/"))
        self.assertFalse(self.ask("lol bro"))

    def test_model_selection(self):
        with patch.object(server,"MODEL","qwen2.5:3b"),patch.dict(server.os.environ,{"ROC_MODEL":""}),patch.object(server.http,"open") as op:
            stream=op.return_value.__enter__.return_value
            stream.read.side_effect=[json.dumps(dict(models=[dict(name="qwen2.5:3b"),dict(name="qwen3:4b")])).encode(),
                b'{"message":{"content":"yo"}}',json.dumps(dict(message=dict(content=json.dumps(dict(reply="hey"))))).encode()]
            server.warm_model()
            self.assertEqual(server.MODEL,"qwen3:4b")
            self.assertFalse(json.loads(op.call_args.args[0].data)["think"])
        with patch.object(server,"MODEL","qwen2.5:3b"),patch.dict(server.os.environ,{"ROC_MODEL":""}),patch.object(server.http,"open") as op,patch.object(server,"generate",side_effect=["yo",server.BadReply("invalid_json"),"yo","hey"]):
            op.return_value.__enter__.return_value.read.return_value=json.dumps(dict(models=[dict(name="qwen2.5:3b"),dict(name="qwen3:4b")])).encode()
            server.warm_model()
            self.assertEqual(server.MODEL,"qwen2.5:3b")
