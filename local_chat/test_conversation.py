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
        data=dict(text=text, player=who, name="Test"+who, role=kw.pop("role","lobby"),
                  nearby=[dict(speaker=tag,text=msg) for tag,msg in rows], **kw)
        result=self.room.reply(data,generate)
        self.assertLessEqual(len(result or []),3)
        for line in result or []:
            self.assertRegex(line,r"^[\w ']+\??$")
            self.assertNotRegex(line,r"\bskip\b")
        return result

    def test_hit_only_in_survivor_role(self):
        self.ask("whos ur goat",role="survivor")
        prior=list(self.room.people["A"]["turns"])
        for message in ("hit", "tango HIT!!", "hittt tango", "bro hit", "i got hit", "yo / hit hit"):
            self.assertEqual(self.ask(message,role="survivor"),[])
            self.assertEqual(self.room.source,"skip")
        self.assertEqual(list(self.room.people["A"]["turns"]),prior)
        self.assertFalse(self.calls)
        for message in ("hit me", "come hit me", "you hit air", "hit / help me", "what movie hit hard"):
            self.assertFalse(conversation.hit_call(message))
        self.assertIn("Ronaldo"," ".join(self.ask("whos ur goat",role="survivor",who="B")))
        self.assertTrue(self.ask("hit","who?",role="beast"))
        self.assertTrue(self.ask("hit","what happened?",role="lobby",who="C"))

    def test_creator_repeated_shush_and_reopening(self):
        self.assertEqual(self.ask("who created u tango"),["you mean the account or the chat?"])
        self.assertEqual(self.ask("the chat"),["it's a custom chat setup"])
        self.assertTrue(self.ask("shut up"))
        self.assertFalse(self.ask("shut up"))
        self.assertFalse(self.ask("shut up"))
        self.assertIn("quiet"," ".join(self.ask("how are u")))
        self.assertNotIn("quiet"," ".join(self.ask("how are u")))
        self.assertNotIn("quiet"," ".join(self.ask("how are u",who="B")))
        self.assertIn("private"," ".join(self.ask("where are u from")))
        self.assertEqual(self.ask("why"),["it's public chat"])

    def test_callback_and_role_aware_retort(self):
        self.assertIn("Ronaldo"," ".join(self.ask("whos ur goat")))
        self.assertIn("penalty"," ".join(self.ask("ask me something")))
        self.assertIn("Ronaldo"," ".join(self.ask("messi")))
        self.assertIn("chase"," ".join(self.ask("you suck",role="beast",chasing=True)))

    def test_ronaldo_with_two_friends_and_mid_turn_correction(self):
        self.assertIn("Ronaldo", " ".join(self.ask("who's ur goat")))
        self.ask("my goat is Messi")
        self.ask("i prefer CR7",who="B")
        self.assertIn("Messi",self.ask("who did i pick")[0])
        self.assertIn("Ronaldo",self.ask("who did i pick",who="B")[0])
        self.assertIn("Ronaldo",self.ask("and yours")[0])
        self.ask("actually i meant CR7")
        self.assertIn("Ronaldo",self.ask("who did i pick")[0])
        self.assertNotIn("2018",str(self.ask("why do u rate ronaldo over messi")))
        self.assertIn("marker"," ".join(self.ask("why him")))
        self.assertIn("tap it in"," ".join(self.ask("isnt he just a tap in merchant")))

    def test_no_invented_tournament_or_stats(self):
        self.assertIn("France"," ".join(self.ask("did Ronaldo score in the 2018 world cup final")))
        self.assertIn("Sporting",self.ask("what club did Ronaldo start at")[0])
        self.assertIn("2002"," ".join(self.ask("what year")))
        self.assertIn("check"," ".join(self.ask("how many goals did Ronaldo score this season","he scored 957 goals in one season")))
        self.assertIn("check"," ".join(self.ask("who's gonna win the game tonight")))
        self.assertIn("can't"," ".join(self.ask("how many subs do i have")))
        self.assertIn("sub count"," ".join(self.ask("what was i talking about earlier")))

    def test_speaker_is_saved_and_not_the_rescuer(self):
        self.ask("my duo left me in a pod")
        self.assertIn("PC",self.ask("she went for the last pc instead")[0])
        self.ask("i won the game","gg",who="B")
        self.assertIn("save first",self.ask("was that the right play")[0])
        self.assertIn("stick",self.ask("there was someone closer")[0])
        self.assertIn("both"," ".join(self.ask("she came back for me tho")))
        self.assertIn("risky"," ".join(self.ask("was it the right play")))
        self.assertNotIn("rescue"," ".join(self.ask("what's your favorite band")))

    def test_argument_without_prior_choice(self):
        self.assertIn("Ronaldo",self.ask("why do u rate ronaldo over messi")[0])
        self.assertIn("tap it in",self.ask("isnt he just a tap in merchant")[0])
        self.assertIn("Sporting",self.ask("what club did he start at")[0])
        self.assertIn("United"," ".join(self.ask("what year")))
        self.assertIn("when",self.ask("wait didn't u say you loved that")[0])

    def test_other_side_of_dispute(self):
        self.assertIn("alone"," ".join(self.ask("i didn't save her cause the beast was camping")))
        self.assertIn("caught"," ".join(self.ask("shes saying i threw on purpose")))
        self.assertIn("right call"," ".join(self.ask("was i supposed to die too")))
        self.assertIn("cool"," ".join(self.ask("nvm she said sorry")))
        self.assertNotIn("story",self.room.people["A"])

    def test_late_and_interleaved_payoffs(self):
        self.ask("i have a group project and im doing everything")
        self.ask("i have an exam tomorrow",who="B")
        self.ask("they keep saying theyre busy")
        self.assertIn("busy"," ".join(self.ask("theyre literally playing roblox rn")))
        self.assertIn("taking"," ".join(self.ask("should i say smth")))
        self.assertIn("exam"," ".join(self.ask("im actually leaving this time",who="B")))
        self.assertIn("close",self.ask("i finally beat my friend")[0])
        self.assertIn("win",self.ask("by one point")[0])
        self.assertIn("rematch",self.ask("she wants a rematch")[0])
        self.assertIn("another shot"," ".join(self.ask("should i do it")))

    def test_tastes_not_fake_biography(self):
        self.assertIn("football",self.ask("what do you do for fun")[0])
        self.assertIn("Paramore"," ".join(self.ask("what do u usually listen to")))
        self.assertIn("Hard Times",self.ask("whats ur fav song by them")[0])
        self.assertIn("Misery Business"," ".join(self.ask("what about when ur mad")))
        self.assertIn("Riot",self.ask("which album")[0])
        self.assertIn("Misery Business",self.ask("why that album")[0])
        self.assertNotIn("bot",self.ask("you sound like a bot")[0])
        self.assertEqual(self.ask("are u a bot?"),["i'm Tango and i use AI"])

    def test_no_scripted_progress_broadcasts(self):
        for message in ("going to the pod now","im heading to the pc","going for the capture","i'm taking you to a pod"):
            self.assertFalse(self.ask("what are you thinking about",message))
        self.ask("tell me a story","once upon a time",who="B")
        rendered=server.model_messages(self.calls[-1])
        self.assertEqual([m["role"] for m in rendered],["system","user"])
        self.assertNotIn("last round",str(rendered))

    def test_knowledge_followups(self):
        self.assertIn("gravity",self.ask("what's a black hole")[0])
        self.assertIn("event horizon"," ".join(self.ask("why cant light get out")))
        self.assertIn("closer"," ".join(self.ask("what happens if i fall in")))
        self.assertIn("fusion"," ".join(self.ask("whats the difference between a planet and a star")))
        self.assertIn("closest"," ".join(self.ask("is the sun a star then")))
        self.assertIn("sunlight"," ".join(self.ask("how do we see the moon")))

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
        self.assertEqual(self.ask("messi or ronaldo","messi tbh"),["Ronaldo tbh"])
        self.assertIn("Ronaldo"," ".join(self.ask("NAHH / ronaldo clears")))
        self.assertIn("goal"," ".join(self.ask("goals win games bro")))
        self.assertIn("knockouts"," ".join(self.ask("ucl knockouts tho 5 trophies")))
        self.assertEqual(len(self.ask("u sound like a wiki page ngl")),1)
        self.assertIn("Ronaldo"," ".join(self.ask("ronaldo still my goat")))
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

    def test_short_reaction_and_specific_follow_up(self):
        self.assertEqual(self.ask("my fav anime is Naruto"),["Lee dropping those weights tho"])
        self.assertEqual(self.ask("which fight?"),["Rock Lee vs Gaara"])
        self.assertEqual(self.ask("what anime do i like"),["you said Naruto"])
        self.assertEqual(self.ask("i meant yours"),["Haikyuu"])
        self.assertEqual(conversation.tighten(["i see what you mean","the openings go hard"],
                                               "i like bleach","chat",False,[]),["the openings go hard"])

    def test_no_unearned_agreement(self):
        lines=self.ask("my favorite anime is Frieren","same | mine too")
        self.assertTrue(self.calls)
        self.assertNotIn("same",lines)
        self.assertEqual(self.ask("what anime do i like"),["you said Frieren"])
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
        self.assertGreaterEqual(len(dialogue.NOTES),124)
        self.assertIn("gravity",self.ask("what's a black hole")[0])
        self.assertIn("glow",self.ask("tell me more")[0])
        self.assertIn("stressed"," ".join(self.ask("why do cats purr")))
        self.assertFalse(self.ask("what is your bank account number","[skip]"))

    def test_separate_overall_and_specific(self):
        self.assertEqual(self.ask("messi or ronaldo","i think Ronaldo scores more from the spot compared to Messi"),["Ronaldo tbh"])
        self.assertEqual(self.ask("what if it's a header in the last minute"),["Ronaldo","especially in the air"])
        self.assertIn("Messi",self.ask("what about passing")[0])
        self.assertEqual(self.ask("so u switched teams now?"),["i said Messi could pass","i'm still a Ronaldo fan"])
        self.assertIn("Ronaldo",self.ask("which one did you pick at the start")[0])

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

    def test_category_debate_and_followup(self):
        self.assertIn("milk"," ".join(self.ask("is cereal soup?")))
        self.assertIn("ice cream"," ".join(self.ask("why do you think that?")))
        self.assertIn("bread"," ".join(self.ask("does a hot dog count as a sandwich?")))
        self.assertIn("tortilla"," ".join(self.ask("what about tacos?")))

    def test_no_conflicting_second_line(self):
        self.assertEqual(self.ask("is yogurt soup?","nope | just soup"),["nope"])
        self.ask("why do you think that?","i'd call it breakfast")
        self.assertIn("is yogurt soup?",str(self.calls[-1]))
        self.assertEqual(self.ask("is coffee tea?","no | yep"),["no"])
        self.assertNotIn("yogurt",str(self.calls[-1]))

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

    def test_screenshot_followups_between_two_people(self):
        self.assertEqual(self.ask("do you know where is hanoi?"),["Hanoi's in Vietnam"])
        self.assertEqual(self.ask("do u love it?",who="B"),["which part?"])
        self.ask("where is Paris?",who="B")
        self.assertIn("Old Quarter",self.ask("do u love it?")[0])
        self.assertIn("Louvre",self.ask("do you like it?",who="B")[0])
        self.assertIn("egg coffee",self.ask("why?")[0])
        self.assertEqual(self.ask("do u love hanoi?")[-1],"what do you like about it?")
        self.assertNotIn("?"," ".join(self.ask("do you love Tokyo?")))
        self.assertIn("Old Quarter",self.ask("where is Hanoi / do u love it?",who="C")[0])

    def test_joke_interruption_and_context(self):
        joke=self.ask("just tell me some jokes",turn=1)
        self.assertEqual(len(joke),2)
        self.assertEqual(self.ask("why",heardTurn=1,heardCount=1),[joke[1]])
        another=self.ask("another one")
        self.assertEqual(len(another),2)
        self.assertNotEqual(joke[0],another[0])
        self.assertIn("good one",self.ask("that was bad")[-1])

    def test_roles_and_timing(self):
        self.assertIn("next round",self.ask("tango u are beast next")[-1])
        self.assertIn("called it",self.ask("u are beast now",role="beast")[-1])
        self.assertIn("map",self.ask("i already knew it",role="beast")[0])
        self.assertIn("map",self.ask("i already knew it",role="beast",who="B",rows=[("game","yep that's me")])[0])
        self.assertIn("survivor",self.ask("you beast now?",role="survivor")[0])
        self.assertIn("pod",self.ask("need a save?",role="survivor",captured=True)[0])
        self.assertIn("clear",self.ask("should i save u?",role="survivor",captured=True)[0])
        self.assertIn("jump",self.ask("why didnt u use q",role="beast")[0])

    def test_banter_and_knowledge(self):
        self.assertIn("stopping to type",self.ask("u r too slow",role="beast")[0])
        self.assertIn("hammer",self.ask("your aim is trash",role="survivor")[-1])
        self.assertNotIn("owner"," ".join(self.ask("are you my owner",who="B")))
        self.assertIn("evidence",self.ask("what is confirmation bias")[0])
        self.assertIn("losses",self.ask("give me an example")[0])
        self.assertIn("vote",self.ask("everyone prefers Messi")[0])
        self.assertIn("Madrid",self.ask("Ronaldo is mid",who="C")[0])

    def test_chat_openings_respect_delivery_and_situation(self):
        self.ask("do u like music",turn=1)
        self.assertEqual(len(self.ask("i like rock",heardTurn=1,heardCount=0)),1)
        self.ask("what song do you like", "Hard Times")
        self.assertEqual(len(self.ask("i like pop",guiding=True)),1)
        self.assertIn("repeat?",self.ask("i like rap")[-1])
        self.assertIn("bass",self.ask("Hard Times")[0])
        self.assertEqual(len(self.ask("i like metal")),1)

    def test_ranker_new_labels_and_near_misses(self):
        import response_ranker as net
        for s,act in (("you hit air","whiff"),("i sold","throw"),("i barely escaped","close_call")):
            self.assertTrue(self.ask(s,who=act))
            self.assertEqual(self.room.source,"ranker/"+act)
        for s in ("you missed my point","brb means what","is my fit ugly","i sold my bike"):
            self.assertIsNone(net.choose(s,[],"chat",True),s)

    def test_school_life_and_game_explanations(self):
        prompts=[
            ("can u explain DNA in simple terms","genetic","acid"),
            ("what are atoms","element","nucleus"),
            ("what does pH mean","acidic","lemon"),
            ("what are prime numbers","factors","even"),
            ("what is kinetic energy","moving","four times"),
            ("how does spaced repetition work","gaps","tomorrow"),
            ("what is the difference between weight and mass","gravity","Moon"),
            ("speed vs velocity","direction","turning"),
            ("what's a free round","lets survivors","ask first"),
        ]
        for i,(prompt,term,example) in enumerate(prompts):
            with self.subTest(prompt=prompt):
                self.assertIn(term," ".join(self.ask(prompt,who=str(i))))
                self.assertIn(example," ".join(self.ask("give me an example",who=str(i))))
        self.assertIn("first question",self.ask("how do i stop procrastinating")[-1])

    def test_credit_and_accountability(self):
        self.assertEqual(self.ask("ty for saving me"),["anytime"])
        self.assertIn("coming back",self.ask("i saved you")[0])
        self.assertIn("side quest",self.ask("i saved u twice")[0])
        self.assertIn("group project",self.ask("i did all the pcs")[0])
        self.assertIn("carried",self.ask("i just saved everyone")[0])
        self.assertIn("turn",self.ask("you left me in a pod",role="survivor")[0])
        self.assertIn("hammer",self.ask("you left me in a pod",role="beast")[0])
        self.assertIn("first pick",self.ask("hype me up")[0])
        self.assertIn("which play",self.ask("you sold")[0])
        self.assertIn("i sold",self.ask("u did so good")[0])
