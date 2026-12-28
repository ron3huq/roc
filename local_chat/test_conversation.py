"""Conversation regressions. The scripted completions include adversarial bad outputs."""
import json
import re
import unittest
from unittest.mock import patch

import conversation
import dialogue
import server


class Conversation(unittest.TestCase):
    def setUp(self):
        self.room=server.Room()
        self.calls=[]

    def ask(self, text, fake=None, who="A", rows=(), **kw):
        def generate(messages):
            self.calls.append(messages)
            self.assertIsNotNone(fake, "unexpected Ollama call on "+text)
            return fake
        data=dict(text=text, player=who, name="Test"+who, role="lobby",
                  nearby=[dict(speaker=tag,text=msg) for tag,msg in rows], **kw)
        result=self.room.reply(data,generate)
        self.assertLessEqual(len(result or []),3)
        for line in result or []:
            self.assertRegex(line,r"^[\w ']+\??$")
            self.assertNotRegex(line,r"\bskip\b")
        return result

    def test_anime_conversation(self):
        self.ask("my fav anime is Naruto","nice")
        self.ask("my favorite anime is Bleach","which arc?","B")
        self.assertEqual(self.ask("what anime do i like"),["you said Naruto"])
        self.assertEqual(self.ask("no i meant yours"),["Haikyuu"])
        self.assertIn("Tsukishima",self.ask("what about ur favorite character"))
        self.assertIn("block"," ".join(self.ask("why him")))
        self.assertEqual(self.ask("which team"),["Karasuno"])
        self.assertEqual(self.ask("which one did u say u liked"),["Tsukishima"])
        self.assertEqual(self.ask("what's my fav anime again",who="B"),["you said Bleach"])
        self.ask("what's your favorite movie?")
        self.assertEqual(self.ask("and what anime was it again"),["Haikyuu"])

    def test_speaker_changed_their_mind(self):
        self.ask("my favorite game is Minecraft","creative or survival?")
        self.ask("nah i meant Roblox","which game on there?")
        self.assertEqual(self.ask("what game did i say i liked"),["you said Roblox"])
        self.assertEqual(self.ask("what do i like"),["you said Roblox"])
        self.ask("i don't like Roblox","oh")
        self.assertIn("don't think",self.ask("what was my fav game again")[0])
        self.assertEqual(self.ask("what's your favorite game"),["Minecraft"])

    def test_counterfactual(self):
        self.ask("coffee or boba")
        self.assertIn("milk tea",self.ask("what if there were no pearls")[0])
        for prompt in ("ok but why tho","what kind","why"):
            answer=self.ask(prompt)
            self.assertNotRegex(" ".join(answer),r"pearl|snack")
        self.assertIn("bitter",self.ask("what about the other one")[0])
        self.assertIn("Paramore"," ".join(self.ask("what kinda music u into")))
        self.ask("what song")
        self.assertEqual(self.ask("which one"),["Hard Times"])
        self.assertIn("lyrics",self.ask("why this song")[0])

    def test_burst_correction(self):
        self.assertEqual(self.ask("hey / tango what's the capital of France? / wait i meant Italy / lol"),["Rome"])
        self.assertEqual(self.ask("where exactly is that"),["Italy"])
        self.assertEqual(self.ask("no i meant what continent is Tokyo in"),["Asia"])
        self.assertEqual(self.ask("tango coffee / or boba / be honest / lol"),["boba tbh"])
        self.assertEqual(self.ask("what city would u live in"),["Tokyo"])
        self.assertEqual(self.ask("name the country"),["Japan"])
        self.assertNotIn("i live in"," ".join(self.ask("do you actually live there")))

    def test_new_message_with_correction(self):
        self.ask("where is Paris?")
        self.assertIn("Philippines"," ".join(self.ask("wait i meant Cebu")))
        self.assertEqual(self.ask("what is its capital"),["Manila"])

    def test_game_window(self):
        setup=[("p1","u always leak ur hiding spot in global"),("speaker","i do not")]
        self.assertIn("whole lobby", self.ask("hiding behind double door btw",rows=setup)[0])
        self.assertEqual(self.ask("hiding behind double door btw","[skip]","B",rows=[("p1","i do not")]),[])
        self.ask("why is she mad","what happened?",rows=[
            ("p1","you left me there"),("p2","i was stuck"),("p3","add me @xx"),
            ("p4","my number is 555555555"),("p1","/help"),("p5","####")])
        context=json.loads(self.calls[-1][-1]["content"])
        self.assertEqual([x["speaker"] for x in context["room"]],["p1","p2"])
        self.assertNotIn("@xx",str(self.calls))
        self.assertNotIn("55555",str(self.calls))

    def test_game_context_switch(self):
        self.ask("what's your favorite movie?")
        self.ask("why","i couldn't reach the door",rows=[("game","i'm stuck")])
        user=json.loads(self.calls[-1][-1]["content"])
        self.assertEqual(user["last line you sent in game"],"i'm stuck")
        self.assertNotIn("Coco",str(self.calls[-1]))
        self.ask("what's your favorite anime?")
        self.assertIn("team",self.ask("why",rows=[("reply","Haikyuu"),("self","in France")])[0])

    def test_situational_banter(self):
        rows=[("speaker","i was lagging"),("p2","fr?")]
        self.assertIn("cat",self.ask("my cat bumped my mouse",rows=rows)[0])
        self.assertIn("BLAMING"," ".join(self.ask("I DONT EVEN HAVE A CAT")))
        self.assertRegex(self.ask("i meant my dog")[0],"cat.*dog")
        self.assertEqual(self.ask("i meant my dog","[skip]","B"),[])
        self.assertIn("words",self.ask("counts as starting",rows=[("speaker","i opened the tab")])[0])
        self.assertEqual(self.ask("counts as starting","[skip]","C",rows=[("p2","i opened the tab")]),[])
        self.assertIn("last round",self.ask("run it back",rows=[("speaker","last one fr")])[0])

    def test_empathy_over_joke(self):
        self.ask("my cat bumped my mouse","ouch")
        self.assertIn("sorry",self.ask("my bad i just lost my cat")[0])
        self.assertEqual(self.ask("i miss him"),["what were they like?"])
        self.ask("i had a rough day lol","wanna talk about it?")
        self.assertIn("gentle",str(self.calls[-1]))
        self.assertNotIn("cat bumped",str(self.calls[-1]))

    def test_five_player_speaker_memory(self):
        for who,topic in zip("ABCDE",["Naruto","Bleach","Haikyuu","One Piece","Death Note"]):
            self.ask("my fav anime is "+topic,"any favorite characters?",who)
        for who,topic in zip("DBAEC",["One Piece","Bleach","Naruto","Death Note","Haikyuu"]):
            self.assertEqual(self.ask("what anime do i like",who=who),["you said "+topic])

    def test_stance_and_arguments(self):
        self.assertEqual(self.ask("messi or ronaldo","messi tbh"),["Messi tbh"])
        self.assertIn("Messi"," ".join(self.ask("NAHH / ronaldo clears")))
        self.assertIn("goal"," ".join(self.ask("goals win games bro")))
        self.assertIn("knockouts"," ".join(self.ask("ucl knockouts tho 5 trophies")))
        self.assertEqual(len(self.ask("u sound like a wiki page ngl")),1)
        self.assertIn("Messi"," ".join(self.ask("ronaldo still my goat")))
        self.assertEqual(self.ask("do u prefer Naruto or Haikyuu"),["Haikyuu"])
        self.ask("cats or dogs","dogs")
        self.assertEqual(self.ask("why","dogs are cute but i'd pick cats"),["still dogs"])

    def test_clipped_or_generated_cringe(self):
        self.assertEqual(self.ask("where would u go next","i'd probably | head to the beach"),["i'd probably head to the beach"])
        self.assertFalse(self.ask("wanna join","got any"))
        for fake in ["i'm a real person","i got school in the morning","glad to have you along for the ride",
                     "keep up the great work","wanna play pictionary","lowkey bro ngl fr","p1 is wrong","i'm following you","my ping is 54"]:
            self.assertFalse(self.ask("wdym",fake),fake)
        self.assertEqual(self.ask("why'd u leave", "gotcha, i had to go | what else is on the agenda"),["i had to go"])
        self.assertEqual(self.ask("hey","i dont think thats it"),["i don't think that's it"])
        self.assertEqual(self.ask("hey","what do you mean"),["what do you mean?"])

    def test_quick_repair(self):
        data=dict(text="how do cats land on their feet?",name="A",role="lobby",player="1")
        with patch.object(server,"generate",side_effect=["great question", "they twist in the air"]) as gen:
            self.assertEqual(self.room.reply(data),["they twist in the air"])
            self.assertEqual(self.room.source,"qwen/retry")
            self.assertEqual(gen.call_count,2)
        for raw in ("[skip]", "www.example.com"):
            with patch.object(server,"generate",return_value=raw) as gen:
                self.assertEqual(self.room.reply(data),[])
                self.assertEqual(gen.call_count,1)

    def test_no_personal_details_or_stale_recall(self):
        self.ask("my favorite game is example.com")
        self.assertNotIn("example.com",str(self.room.people))
        self.assertNotIn("example.com",str(self.room.log))
        with patch.object(server.time,"monotonic",return_value=10):
            self.ask("my favorite game is Minecraft","nice")
        with patch.object(server.time,"monotonic",return_value=620):
            self.assertNotIn("Minecraft",self.ask("what was my fav game again")[0])

    def test_no_unearned_agreement(self):
        lines=self.ask("my favorite anime is Naruto","same | love that shippuden")
        self.assertNotIn("same",lines)
        self.assertEqual(self.ask("what anime do i like"),["you said Naruto"])
        self.assertEqual(self.ask("i meant yours"),["Haikyuu"])
        self.assertIn("rivalries"," ".join(self.ask("would u recommend it even if i hate sports")))

    def test_public_choices_follow_receipts(self):
        self.ask("cats or dogs","dogs | i like walks",turn=1)
        self.assertFalse(self.room.public_choices)
        self.assertEqual(self.ask("dogs or cats",who="B",lastSpeaker="A",lastTurn=1,lastCount=1),["dogs"])
        self.assertEqual(self.room.people["A"]["turns"][-1],("assistant","dogs"))
        self.ask("why","i like a walking buddy",turn=3)
        self.ask("whats up","waiting for the next round",who="C",lastSpeaker="A",lastTurn=1,lastCount=2)
        self.assertEqual(self.room.people["A"]["pending"][0],3)

    def test_stat_claims(self):
        self.assertEqual(self.ask("who said that","there are 2 PCs left"),[])
        self.assertFalse(self.ask("what happened","we have three survivors"))
        self.assertFalse(self.ask("why are u here","i'm checking my phone"))
        self.assertIn("beast"," ".join(self.ask("the beast is camping the last pod")))
        self.assertIn("freeze"," ".join(self.ask("would u take the risk or finish the last pc")))

    def test_local_knowledge(self):
        self.assertEqual(len(dialogue.NOTES),100)
        self.assertIn("gravity",self.ask("what's a black hole")[0])
        self.assertIn("glow",self.ask("tell me more")[0])
        self.assertIn("stressed"," ".join(self.ask("why do cats purr")))
        self.assertFalse(self.ask("what is your bank account number","[skip]"))

    def test_separate_overall_and_specific(self):
        self.assertEqual(self.ask("messi or ronaldo","i think Ronaldo scores more from the spot compared to Messi"),["Messi tbh"])
        self.assertEqual(self.ask("what if it's a header in the last minute"),["for a header?","Ronaldo"])
        self.assertEqual(self.ask("so u switched teams now?"),["Messi overall","Ronaldo for that one chance"])
        self.assertIn("Messi",self.ask("which one did you pick at the start")[0])

    def test_ranker_memory_and_rejection(self):
        import response_ranker as net
        self.assertIsNotNone(net.load())
        self.assertEqual(len(net.load()["layers"]),3)
        for i,(s,act) in enumerate([("im starving","hungry"),("i gotta go now","goodbye"),
                                     ("wanna run it back","rematch"),("anyone wanna trade","trade"),
                                     ("i got stuck on a chair","stuck"),("how long yall playing","playtime")]):
            answer=self.ask(s,who=str(i),turn=i+1)
            self.assertTrue(answer)
            self.assertEqual(self.room.source,"ranker/"+act)
            self.assertNotIn("last_act",self.room.people[str(i)])
            self.ask("wow",who=str(i),heardTurn=i+1,heardCount=1)
            self.assertEqual(self.room.people[str(i)]["last_act"][0],act)
            if act=="stuck":
                self.assertNotIn("stuck on?",answer[0])
        for text in ("my friend got stuck","im stuck at home","you should go to sleep","why are you back",
                     "my dog is hungry","my cat is sick","you wanna help me","i don't wanna trade",
                     "what is lag","i missed you","i hate myself","im not playing again","i need to go to the exit"):
            self.assertIsNone(net.choose(dialogue.key(text),[],"chat",True),text)

    def test_render_real_model_prompt(self):
        self.ask("my favorite map is Airport","why that one?")
        self.ask("is this map fair","depends which side")
        rendered=server.model_messages(self.calls[-1])
        self.assertIn("speaker favorite map = airport",rendered[-1]["content"])
        self.assertTrue(rendered[-1]["content"].endswith("is this map fair"))
        self.assertEqual(json.loads(rendered[-2]["content"]),{"reply":"why that one?"})
        self.assertNotIn("TestA",str(rendered))

    def test_unavailable_generation(self):
        data=dict(text="what do u think of this?",name="A",role="lobby",player="1")
        with patch.object(server,"generate",side_effect=TimeoutError):
            self.assertEqual(self.room.reply(data),[])
            self.assertEqual(self.room.source,"fallback/ollama")

    def test_no_conflicting_second_line(self):
        self.assertEqual(self.ask("is cereal soup?","nope | just soup"),["nope"])
        self.ask("why do you think that?","i'd call it breakfast")
        self.assertIn("is cereal soup?",str(self.calls[-1]))
        self.assertEqual(self.ask("is coffee tea?","no | yep"),["no"])
        self.assertNotIn("cereal",str(self.calls[-1]))

    def test_what_changes_the_choice(self):
        prompt="if you could only bring one thing to a desert island what would it be"
        self.ask(prompt,"i'd bring a book",turn=1)
        self.ask(prompt,"i'd take a phone","B",turn=2)
        self.assertIn("wifi",self.ask("what if there's no signal",heardTurn=1,heardCount=1)[0])
        self.assertEqual(self.ask("would that still be ur pick"),["still a book"])
        self.ask("what if there's no signal","then i'd take a compass","B",heardTurn=2,heardCount=1)
        self.assertEqual(json.loads(self.calls[-1][-1]["content"])["your earlier pick"],"a phone")
        self.assertEqual(self.ask("would that still be your pick",who="B"),["still a compass"])
        self.ask(prompt,"i'd take a book","C",turn=3)
        self.ask("would that still be your pick","which one?","C",heardTurn=3,heardCount=0)
        self.assertNotIn("a book",str(self.calls[-1]))

    def test_specific_corrections(self):
        self.ask("i got stuck on a desk","ugh")
        self.assertIn("door"," ".join(self.ask("not the desk i meant the door")))
        self.assertEqual(self.ask("i finally got out"),["about time"])
        self.ask("i stayed up finishing the essay","ouch")
        self.assertIn("sleep"," ".join(self.ask("i got it done tho")))
        self.assertIn("slept"," ".join(self.ask("and it wasn't even due today")))
        self.assertEqual(self.ask("pick a season"),["weather or a show?"])
        self.assertIn("haven't picked"," ".join(self.ask("why that one")))
        self.assertEqual(self.ask("i meant a season of a show"),["which show?"])
