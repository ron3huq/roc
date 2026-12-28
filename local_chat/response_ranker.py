"""Small, offline dialogue-act ranker. Inference uses only the standard library."""
import gzip
import json
import math
from pathlib import Path
import re
from functools import lru_cache

# Each action offers several short, reviewed reactions. No raw training text can
# reach the game. The network can decline to choose and leave the turn to Qwen.
ACTIONS = {
    "clutch_save": ("i got you", "we take those", "anytime"),
    "close_loss": ("that one hurts", "how close did you get?", "one more try?"),
    "smalltalk": ("what song are you overplaying rn?", "what game got you into Roblox?", "what's your go to comfort show?"),

    "whiff": ("the air had it coming", "ok that one was rough", "you saw nothing"),
    "throw": ("we get another shot", "it happens | run it back?", "we've all done it"),
    "close_call": ("how did you get out?", "how close was the hammer?", "that was tight"),
    "door": ("i'll remember that next time", "so that's how it is", "rude lol"),
    "brb": ("take your time", "aight", "all good"),
    "news": ("what happened?", "wait what?", "i'm listening"),
    "win": ("let's go", "gg", "how close was it?"),
    "rematch": ("run it back", "same map?", "one more then"),
    "last_round": ("one last one?", "alright let's make it count", "last one fr?"),
    "stuck": ("what'd you get stuck on?", "the hitboxes are rough", "did you make it out?"),
    "lag": ("did the screen freeze?", "were you rubberbanding?", "was it the frames or the ping?"),
    "excuse": ("that's a new excuse", "sure it wasn't you?", "so who gets the blame next round?"),
    "swing": ("did it look like it connected?", "yeah those late hits feel weird", "was it around a corner?"),
    "camp": ("can someone bait the beast away?", "that's free time on the PCs", "is anyone close enough to help?"),
    "hiding": ("bro this is public chat", "you know the beast can read that too?", "so much for hiding"),
    "outfit": ("what's the theme?", "lemme see the fit", "you going for funny or clean?"),
    "trade": ("i'm keeping my stuff", "i'll pass on the trade", "nah i'm good"),
    "hungry": ("what are you craving?", "what's the move then?", "sweet or salty?"),
    "food_combo": ("who put you on that combo?", "wait | is that actually good?", "i'd try it once"),
    "homework": ("when's it due?", "how much is left?", "did you start yet?"),
    "tired": ("might be time to call it", "one more round or are you done?", "go get some sleep"),
    "goodbye": ("later", "catch you next time", "gg see ya"),
    "back": ("wb", "hey you're back", "welcome back"),
    "playtime": ("i'm good for another round", "i'll see how the next round goes", "at least one more"),
}

def normalize(text):
    t=" ".join(re.findall(r"[a-z0-9]+",text.lower().replace("’","").replace("'","")))
    t=re.sub(r"\b(?:yo|aye|bro|fr|pls|lol|lmao|rn|ngl|tbh|lowkey|literally|actually|btw|nah|tho|wait|omg|man|dude)\b"," ",t)
    t=re.sub(r"\d+","0",t)
    return " ".join(t.split())


def features(text):
    words=normalize(text).split()
    yield from ("w:"+w for w in words)
    yield from ("b:"+a+" "+b for a,b in zip(words,words[1:]))
    for w in words:
        if len(w)<3:
            continue
        w="^"+w+"$"
        yield from ("c:"+w[i:i+3] for i in range(len(w)-2))


@lru_cache(maxsize=1)
def load():
    path=Path(__file__).with_name("response_weights.json.gz")
    if not path.is_file():
        return None
    with gzip.open(path,"rt",encoding="utf8") as f:
        return json.load(f)


def predict(text, model=None):
    """Binary TF-IDF + two hidden ReLU layers + softmax."""
    weights=load() if model is None else model
    if not weights:
        return "other",0.
    indices=[weights["tokens"][t] for t in sorted(set(features(text))) if t in weights["tokens"]]
    if len(indices)<2:
        return "other",0.
    scale=math.sqrt(sum(weights["idf"][i]**2 for i in indices))
    vector=[(i,weights["idf"][i]/scale) for i in indices]
    for matrix,bias in weights["layers"]:
        scores=bias.copy()
        for idx,value in vector:
            scores=[a+value*b for a,b in zip(scores,matrix[idx])]
        vector=[(i,v) for i,v in enumerate(scores) if v>0]
    best=max(range(len(scores)),key=scores.__getitem__)
    prob=1/sum(math.exp(x-scores[best]) for x in scores)
    return weights["labels"][best],prob


def choose(text, recent, mood, joined, model=None):
    """Only react to high-confidence, self-contained chat. No player actions."""
    if (mood in ("hurt","reported","repair","rude") or len(text.split())>15 or
            re.search(r"\b(?:friend|teammate|earlier|used to|yesterday|previously|asked me|last week|my dog is|my cat is|if|why|explain|where|who|which|what if|would|could|she|he|they|said|asked|tell|you said|not|dont|never|stop|didnt|cant you|remember|again why|unless|except|hate|angry|sad|sorry|meant|kidding|joking|my fav|favorite|someone|no longer)\b",text)):
        return None
    label,p=predict(text,model)
    if label not in ACTIONS or p<0.93:
        return None
    # A semantic guard prevents an unfamiliar question being mistaken for a
    # confession or an actual command. The anchors alone never choose an act.
    anchors={
        "clutch_save":r"save|rescue|got me out|getting me out",
        "close_loss":r"nearly|almost|lost|so close|one step away",
        "smalltalk":r"bored|talk|chat|topic|conversation|ask me",

        "whiff":r"missed|whiffed|aim|hit air|swung at air|hit the wall|swing and a miss",
        "throw":r"sold|choked|threw|fumbled","close_call":r"close|barely|nearly|almost",
        "door":r"door|slam|slammed", "brb":r"brb|afk|sec|second|minute|right back",
        "news":r"guess|news|believe|tell|hear|know something", "win":r"won|win|beat|did it|made it|clutched",
        "rematch":r"again|another|back|rematch|more|go next",
        "last_round":r"last|final","stuck":r"stuck|wedged|tripped|caught on",
        "lag":r"lag\w*|ping|fps|stutter\w*|fram\w*|rubberband\w*",
        "excuse":r"mouse|keyboard|controller|elbow|keys",
        "swing":r"hit|swing|register|hammer",
        "camp":r"camp\w*|guard\w*","hiding":r"hiding|hid|tucked|sneaking",
        "outfit":r"outfit|fit|avatar|skin","trade":r"trad\w*|offer\w*",
        "hungry":r"hungry|starving|eat","food_combo":r"add|put|mix|dip|try|with",
        "homework":r"homework|project|assignment|exam|essay|paper|test",
        "tired":r"tired|sleep\w*|exhausted|awake",
        "goodbye":r"bye|gtg|later|go|leaving|gn|night|leav\w*",
        "back":r"back|returned","playtime":r"long|rounds|time|playing"
    }
    if not re.search(r"\b(?:"+anchors[label]+r")\b",text):
        return None
    if label=="clutch_save" and not re.fullmatch(r"(?:(?:nice|great|clean|huge|clutch|crazy|insane|what a) (?:save|rescue)|(?:ty|thx|thanks) for (?:(?:that|the) (?:save|rescue)|getting me out)|that (?:save|rescue) was (?:clutch|crazy)|you got me out (?:just in time|last second))",text):
        return None
    if label=="close_loss" and not re.fullmatch(r"(?:(?:i |we )?(?:nearly|almost) (?:won|escaped|made it out|got out|got a win)|(?:i was|we were) (?:so close|one step away) (?:to|from) (?:winning|escaping)|(?:i|we) lost (?:right )?at the exit)",text):
        return None
    if label=="smalltalk" and not re.fullmatch(r"(?:(?:i am |im |im getting )?(?:kinda |so |really )?bored(?: here| as hell)?|(?:anyone |do (?:u|you) )?wanna (?:talk|chat)(?: about something)?|lets (?:talk|chat)(?: about something(?: else)?)?|(?:pick|give me) a topic|ask me something(?: random)?|start a conversation)",text):
        return None
    if label=="whiff" and not re.fullmatch(r"(?:(?:you|u) (?:just )?(?:missed|whiffed|hit air|swung at air|hit the wall)(?: me| twice| again| that swing| that one| by a mile| point blank)*|nice aim|swing and a miss)",text):
        return None
    if label=="throw" and not re.fullmatch(r"i (?:just )?(?:sold|threw|choked|fumbled)(?: that| so hard| us| the (?:game|round|save|match|rescue|last pc))?",text):
        return None
    if label=="close_call" and not re.fullmatch(r"(?:i (?:barely (?:got away|escaped|made it out|got out)|almost got (?:hit|caught))|(?:u|you|the beast) (?:almost|nearly) (?:hit|caught|got) me|that was (?:so |too |way too )?close)",text):
        return None
    if label=="door" and not re.search(r"\b(?:slammed|shut|closed) (?:it|(?:a|the|that) door) (?:right )?(?:on|in) (?:you|u|ur|your)\b",text):
        return None
    if label=="brb" and re.search(r"\b(?:mean|means|meaning|what|stand for)\b",text):
        return None
    if label=="outfit" and re.search(r"\b(?:ugly|terrible|awful|bad|hate)\b",text):
        return None
    if label=="brb" and re.search(r"\b(?:back from|was|were|is|you|ur|u|are|whats|already)\b",text):
        return None
    if label=="news" and not re.match(r"^(?:guess what|(?:u|you) wont believe|i (?:have|got) (?:some )?news|wanna (?:hear|know))\b",text):
        return None
    if label=="win" and not re.fullmatch(r"(?:i )?(?:(?:just|finally|actually) )*(?:won|won (?:the|my first|that|a) (?:game|match|round)|did it|made it|clutched it|got my first win|beat (?:that|the) (?:level|obby|game))(?: guys| today| again)?",text):
        return None
    if label=="tired" and not re.search(r"\b(?:i|im|me|my|so tired|too tired)\b",text):
        return None
    if label=="stuck" and re.search(r"\b(?:home|house|traffic|class|school|work|life|parents|math|inside my head|homework)\b",text):
        return None
    if label=="stuck" and not re.search(r"\b(?:i|im|my|stuck again)\b",text):
        return None
    if label=="hiding" and (not joined or not re.search(r"\b(?:im|i am|i hid)\b",text)):
        return None
    if label in ("tired","hungry","stuck","homework","lag","hiding","back","outfit","excuse","goodbye") and re.search(r"\b(?:you|your|u|ur|yall|everyone)\b",text):
        return None
    if label=="back" and not re.search(r"\b(?:im|i am|just got|i came) back\b",text):
        return None
    if label=="excuse" and not re.search(r"\b(?:cat|dog|sister|brother|sibling|pet|hamster|parrot|rabbit|ferret)\b",text):
        return None
    if label=="outfit" and not re.search(r"\b(?:my|im|changing|swapping|rate)\b",text):
        return None
    if label=="homework" and re.search(r"\b(?:due|done|finished|completed)\b",text):
        return None
    if label=="camp" and re.search(r"\b(?:im|i am|i was)\b",text):
        return None
    if label=="food_combo" and re.search(r"\b(?:nice|good|great|close) try\b",text):
        return None
    if label=="food_combo" and not re.search(r"\b(?:add|dip|mix|put|try)\b",text):
        return None
    if label=="trade" and not re.search(r"\b(?:anyone|anybody|trading|trade me|looking for|want|wanna|do you|do u|will you|will u)\b",text):
        return None
    if label not in ("playtime","rematch","trade","outfit","smalltalk","clutch_save") and re.search(r"^(?:what|how|are|can|do|is|did|should) ",text):
        return None
    seen={normalize(s) for s in recent}
    options=ACTIONS[label]
    if label=="homework" and re.search(r"\b(?:tomorrow|today|tonight|monday|week|morning)\b",text):
        options=("did you start yet?","how much is left?")
    if label=="stuck" and re.search(r"\b(?:on|inside|in|behind|between|at|over) ",text):
        options=options[1:]
    if label=="lag" and re.search(r"\b(?:fps|frames)\b",text):
        options=("how bad was the drop?","oh that explains it")
    if label=="lag" and "ping" in text:
        options=("did you get pulled back?","what's your ping now?") if not re.search(r"\d",text) else ("did you get pulled back?",)
    if label=="last_round" and any("last" in s and "round" in s for s in seen):
        return None
    # Different speakers can get different wordings. Avoid repeated questions.
    offset=sum(ord(ch) for ch in text)%len(options)
    for line in options[offset:]+options[:offset]:
        if any(normalize(part) in seen or normalize(part)==normalize(text) for part in line.split("|")):
            continue
        if recent and recent[-1].endswith("?") and line.endswith("?"):
            continue
        return label,line
    return None
