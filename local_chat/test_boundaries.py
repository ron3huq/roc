"""Adversarial state changes and language ambiguity on the live conversation path."""
import unittest
import live
import situations as sit
from test_situations import data

class Boundaries(unittest.TestCase):
    def test_current_beats_previous(self):
        pc=dict(kind="pc",value="done",source="contact",confidence="observed",ageMs=1200)
        q="did you finish the pc"
        self.assertEqual(sit.decide(data(q,events=[pc]),[]).answer,"that PC is done")
        for changes in (dict(hacking=True),dict(activity="pc.align"),dict(role="beast"),dict(role="lobby")):
            self.assertNotIn("done",sit.decide(data(q,events=[pc],**changes),[]).answer)
        self.assertNotIn("out",sit.decide(data("did u escape?",role="beast"),[]).answer)
        self.assertNotIn("yeah",sit.decide(data("did u escape?",crossing=True,escaped=True),[]).answer)

    def test_non_english_identity(self):
        for q in ("bạn là ai vậy?", "cậu là ai thế", "bạn là ai?", "¿cómo te llamas?", "tên cậu là gì?"):
            self.assertEqual(sit.decide(data(q),[]).answer,"Nova",q)
        for q in ("bạn là bot à?", "are you an AI?", "are u a bot", "¿eres un bot?"):
            self.assertEqual(sit.decide(data(q),[]).intent,"automation",q)

    def test_privacy_and_claims(self):
        for raw in ("my full name is Jane Doe", "my real name is Alice", "my home address is behind the park"):
            messages=live.prompt(data("what happened",nearby=[dict(speaker="speaker",text=raw)]),[],False)
            self.assertNotIn(raw,str(messages))
        for line in ("i am the beast", "i am a beast", "i'm out already", "i'm a human",
                     "i'm not automated", "i am hacking", "i'm in the pod", "we escaped", "i got away"):
            self.assertEqual(live.Room().reply(data("what happened",role="lobby"),model=lambda *a,**k:line),[],line)
        for line in ("i'm not out yet", "i haven't escaped","you got away?","i'm not the beast"):
            self.assertFalse(sit.conflict([line],data("hey")),line)

    def test_role_uncertainty_and_correction(self):
        for text in ("who is the beast", "are you hacking", "did you escape?", "is the exit open?", "how many pcs left"):
            self.assertEqual(sit.decide(data(text,roleVerified=False),[]).decision,"DECLINE",text)
        original=("my favorite sport is volleyball","cool")
        other=("my cat is sleeping","nice")
        self.assertEqual(live.speaker_claims([original,other,("no i meant YOURS","")]),[original[0],other[0]])
        self.assertEqual(live.speaker_claims([original,("how are you?","ok"),("actually fine","")]),[original[0]])

    def test_generation_and_disputed_event(self):
        r=live.Room()
        r.reply(data("i prefer tea over coffee",actorId=7),model=lambda *a,**k:"nice")
        sent=[]
        r.reply(data("what did i like?",actorId=8,turn=2,heardTurn=1,heardCount=1),
                model=lambda m,**k:sent.append(m) or "which drink?")
        self.assertNotIn("i prefer tea",str(sent))
        for q in ("did you get me", "did you hit me", "did u save me?", "did you put me in the pod"):
            self.assertEqual(sit.decide(data(q),[]).evidence,"unknown",q)
        for kw in ({"events":[dict(kind="pc",value="done",source="player",confidence="observed",ageMs=20)]},
                   {"activity":{}},{"actorId":-2},{"epoch":False},{"sampledAt":float("nan")}):
            with self.assertRaises(ValueError):
                sit.validate(data("hey",**kw))
