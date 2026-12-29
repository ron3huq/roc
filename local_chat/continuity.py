"""Small, per-speaker threads for ambiguous follow-ups and changes of mind."""
import re
import dialogue as d

FOOT = r"(?:cr7|ronaldo|cristiano(?: ronaldo)?|(?:lionel )?messi)"
RECALL = {"subs|subscribers":"your sub count","camping|camped":"camping","project":"your project",
          "exam|quiz":"your exam","rematch":"a rematch","ronaldo|cr7|messi|football":"football",
          "paramore|album|music|song":"music","pod|save|rescue":"a save","anime|haikyuu":"anime",
          "black hole":"black holes","moon|planet|star":"space","movie|film":"movies"}
NAME = {"cr7":"Ronaldo","cristiano":"Ronaldo","cristiano ronaldo":"Ronaldo",
        "ronaldo":"Ronaldo","lionel messi":"Messi","messi":"Messi"}


def short(text):
    t = re.sub(r"^(?:(?:wait|ok|okay|so|but|bro|ngl|nah|well|btw|nahh|yo|fr|tbh|actually) )+","",text)
    t = re.sub(r"(?: tho| though| bro| fr| then| ngl| lol| lmao| tbh| rn)+$","",t)
    return re.sub(r"\b(?:u|ur|r|fav|favourite)\b",lambda m:{"u":"you","ur":"your","r":"are","fav":"favorite","favourite":"favorite"}[m[0]],t)


def football(w,person,now,previous):
    """Separate the other person's choice from overall and situational picks."""
    recent = d.focus(person,now)=="football" or person.get("topic",(None,))[0]=="football"
    m=re.fullmatch(r"(?:my (?:goat|favorite (?:footballer|soccer player|player)|pick) (?:is )?|i (?:pick|picked|prefer|choose|chose|support|like) |im (?:taking|picking|a fan of) |(?:i meant|make that|actually|mine is) )("+FOOT+r")(?: instead)?",w)
    reverse=re.fullmatch(r"("+FOOT+r") (?:is |was |s )?(?:still )?(?:my (?:goat|pick|favorite)|for me)",w)
    named=m or reverse
    if named or (recent and w in NAME):
        name=NAME[named[1] if named else w]
        old=person["likes"].get("football")
        person["likes"]["football"]=name
        person["last_like"]="football"
        person["subject"]=("football",now)
        person["last_owner"]="speaker"
        if old==name:
            return "yeah i remember | you picked "+name
        if name=="Ronaldo":
            return "same | which Ronaldo era?" if not any("era" in t for t in previous) else "Madrid Ronaldo for me"
        return "fair | i'm still taking Ronaldo"
    if re.fullmatch(r"(?:(?:do )?you remember )?(?:whos my goat|who is my goat|who did i (?:pick|choose|say|go with)|who was my pick|which one did i pick|who do i support|who am i a fan of|what about mine|and mine|mine)(?: again| earlier)?",w):
        if recent or "goat" in w or "football" in person["likes"] and "who" in w and not d.focus(person,now):
            name=person["likes"].get("football")
            return "you picked "+name if name else "you haven't told me yet"
    if re.fullmatch(r"(?:whos|who is|who would be|whose|who do you think is) (?:the |your )?(?:football |soccer )?goat(?: in (?:football|soccer))?|(?:whos |who is )?your favorite (?:footballer|football player|soccer player)|who (?:do you |you )?support in football|your goat|football goat",w):
        return "Ronaldo" if "football" in w or "soccer" in w or recent else "in football? | Ronaldo"
    if re.fullmatch(r"(?:are )?you (?:an? )?("+FOOT+r") fan|(?:do )?you (?:like|rate|support|love) ("+FOOT+r")",w):
        if "messi" in w:
            return "i rate Messi | i'm a Ronaldo fan though"
        return "yeah i'm a Ronaldo fan"
    if re.fullmatch(r"(?:whos better |who is better |who do you prefer |who you got |which one |pick one |choose )?"+FOOT+r" (?:or|vs|versus) "+FOOT+r"(?: and why)?",w):
        if "why" in w:
            return "Ronaldo | "+d.VIEWS["football"][1]
        if d.alternatives(w)==("messi","ronaldo"):
            return None  # short canonical pair uses server choice validation
        return "Ronaldo for me"
    if re.fullmatch(r"(?:ronaldo|cr7) (?:clears|is better|over messi)(?: messi| easily)*",w):
        return "Ronaldo for me too" if not recent else "we both picked Ronaldo lol"
    # Resolve a pronoun only from a recent mention in this thread.
    if not recent and not re.search(r"\b"+FOOT+r"\b",w):
        return None
    if re.search(r"\b(?:why|how come|what makes)\b",w) and re.search(
            r"\b(?:rate|rank|take|prefer|pick|like|choose|love) (?:cr7|ronaldo|cristiano)\b",w):
        return "Ronaldo's movement | he loses his marker before the cross even comes in"
    if re.search(r"\b(?:tap in merchant|just tap ins|only scores tap ins)\b",w) and "messi" not in w:
        return "how's he always the one there to tap it in?"
    if re.search(r"\b(?:what club|which club|what team|which team|where) did (?:he|cr7|ronaldo|cristiano) (?:start|debut|play first)|\b(?:his|ronaldos) first (?:senior )?(?:team|club)\b|\b(?:team|club) before (?:manchester |man )?united\b",w):
        if "he " in w or w.startswith("his "):
            latest=next((d.key(msg) for _,msg in reversed(person["turns"]) if re.search(r"\b"+FOOT+r"s?\b",d.key(msg))),"")
            if "messi" in latest and "ronaldo" not in latest and "cr7" not in latest:
                return "Messi made his senior debut for Barcelona"
            if "messi" in latest:
                return "Ronaldo started at Sporting | Messi at Barcelona" if "senior" in w else "you mean Ronaldo or Messi?"
        return "Sporting CP | that's where Ronaldo made his senior debut"
    if re.search(r"\b(?:what year|when did he (?:start|debut|join))\b",w) and previous and any("sporting" in d.key(msg) for msg in previous[-2:]):
        return "his Sporting debut was in 2002 | he joined United in 2003"
    if re.search(r"\b(?:how many|did|when)\b",w) and "world cup" in w and "ronaldo" in w and "messi" not in w:
        if "2018" in w and "final" in w:
            return "that final was France against Croatia | Portugal went out in the round of 16"
        if "2022" in w:
            return "Portugal went out against Morocco in the quarterfinals"
    if re.fullmatch(r"(?:and |how about |what about )?(?:yours|your pick|your goat|you|wbu|hbu)|who (?:did|do) you (?:pick|choose|prefer|support)(?: again)?",w):
        return "Ronaldo"
    if re.search(r"\b(?:which one did you pick at the start|overall|changed your mind|switch(?:ed|ing)? (?:teams|sides|up)|pick a side|who was your first pick)\b",w):
        if "at the start" in w or "overall" in w:
            return "Ronaldo from the start"
        if person.get("detail")=="passer":
            return "i said Messi could pass | i'm still a Ronaldo fan"
        return "still Ronaldo | when did i switch?" if "switch" in w else "Ronaldo from the start"
    if re.search(r"\b(?:how many|when did|what year|how old|all time stats|scored the most)\b",w):
        if re.search(r"\b(?:ucl|champions league)\b",w) and re.search(r"\b(?:titles|trophies|wins|won|win)\b",w):
            if "messi" in w and "ronaldo" not in w: return "Messi has four"
            if "ronaldo" in w or "cr7" in w: return "Ronaldo has five"
        return None
    if re.search(r"\b(?:passing|better passer|playmaking|through ball|final pass|passer)\b",w):
        return "Messi for the pass | Ronaldo on the end of it"
    if re.search(r"\b(?:header|headers|in the air|striker|finisher|just finishing|penalty|penalties|last shot)\b",w):
        return "Ronaldo | especially in the air" if re.search(r"header|in the air",w) else "Ronaldo for that too"
    if re.fullmatch(r"(?:(?:and|what about) )?(?:messi (?:has|won|got|has won) |ronaldo (?:doesnt have|never won) )?(?:the |a )?world cup(?: in 2022)?",w):
        return "yeah Messi earned that | i still like watching Ronaldo more"
    if re.search(r"\b(?:messi clears|messi is better|messi better)\b",w):
        return "i'd take his passing | i'm keeping Ronaldo up front"
    if re.fullmatch(r"(?:ucl|champions league)(?: knockouts)?(?: tho)?(?: [0-9]+ trophies)?",w):
        return "those knockouts are half the reason i picked Ronaldo"
    if re.fullmatch(r"(?:why|why him|why (?:do )?you (?:say|like|pick|prefer|choose) (?:him|ronaldo|cr7)|why (?:ronaldo|cr7)|what makes him (?:so good|better)|explain|give me a reason|prove it|like what|when|example|name one|which goal|favorite goal)",w):
        if person.get("detail")=="passer" and w.startswith("why"):
            return "Messi sees the run before the defender does"
        reasons=d.VIEWS["football"][1:]
        if w in ("like what","when","example","name one","which goal","favorite goal","prove it"):
            return reasons[1]
        return next((a for a in reasons if d.key(a) not in {d.key(x) for x in previous}),"i just like watching him play")
    return None


def personal(w, person, now):
    if re.fullmatch(r"mine (?:used to be|was) (?:the )?[a-z ]{1,24} before",w) and person.get("last_like"):
        return "what made you switch?"
    if re.fullmatch(r"(?:whats your favorite thing to do when youre bored|what do you do when youre bored|what do you do for fun outside (?:of )?roblox)",w):
        return "old football highlights | i keep replaying that Ronaldo bicycle kick"
    if re.fullmatch(r"(?:what do you do|what you do|wyd|what do you like doing) (?:for fun|outside (?:of )?(?:roblox|this game)|in your free time)|(?:what are |whats )?your hobbies|got any hobbies",w):
        return "football clips and music mostly" if not any("football clips" in v for role,v in person["turns"] if role=="assistant") else "i can get lost in old Madrid highlights"
    if re.fullmatch(r"(?:(?:what|who|what music|what kind of music) (?:do )?you (?:usually |normally |like to )?listen to|what bands? (?:do )?you like|who is your favorite band|whats your favorite band)",w):
        return "Paramore mostly" if "band" in w else "alt rock | mostly Paramore"
    if re.search(r"\b(?:what|who) (?:would|do) you (?:usually )?(?:listen to|play) (?:on|during|for) (?:a )?(?:long |road )?(?:drive|trip)\b",w):
        return "Paramore | probably the whole After Laughter album"
    if d.focus(person,now)=="music" or re.search(r"\b(?:paramore|favorite song)\b",w):
        if re.fullmatch(r"(?:what|which) album(?: is it| was it| is that| is it on)?",w):
            if any("misery business" in d.key(t) for role,t in list(person["turns"])[-2:] if role=="assistant"):
                return "Riot"
            return "After Laughter"
        if re.fullmatch(r"why (?:this|that) album",w):
            return "the bass on Hard Times alone" if person.get("detail")!="riot" else "the guitar on Misery Business"
        if re.search(r"\b(?:what song|which song|favorite song|recommend a song|give me a song|song by them)\b",w):
            return "Hard Times by Paramore"
        if re.search(r"\b(?:when (?:youre|your|you are) (?:mad|angry)|angry song)\b",w):
            return "Misery Business | volume all the way up"
    if re.fullmatch(r"(?:are )?you (?:a |an )?(?:bot|robot|ai)(?: for real)?",w):
        return "i'm Tango and i use ai"
    if re.search(r"\b(?:sound|sounds|talk|talks|type|text) like (?:an? )?(?:robot|bot|ai)\b",w) and not person.get("country") and not person.get("place"):
        return "yeah that sounded stiff"
    return None


def story(w,person,now):
    """Store bounded, non-identifying events, never another speaker's story."""
    name,stage,until=person.get("story",("", "",0))
    if now>until:
        name=stage=""
    def step(topic,phase,reply):
        person["story"]=(topic,phase,now+80)
        return reply
    if re.search(r"\b(?:group project|group assignment|team project)\b",w) and re.search(r"\b(?:alone|everything|all the work|doing it all|by myself|nobody else)\b",w):
        return step("project","solo","where's the group part?")
    if name=="project":
        if re.search(r"\b(?:busy|no time|cant help)\b",w):
            return step(name,"busy","all of them?")
        if stage=="busy" and re.search(r"\b(?:playing|online|in a game|on roblox)\b",w):
            return step(name,"online","oh so that's what they're busy with")
        if re.fullmatch(r"should i (?:text them|ask|say (?:something|smth)|call them out)",w):
            return step(name,"talk","yeah | ask which part they're taking")
    if re.search(r"\b(?:didnt|couldnt|could not|did not) (?:save|rescue|get) (?:her|him|them)\b",w) and "camp" in w:
        return step("camp","blocked","yeah running in alone would've been rough")
    if name=="camp":
        if re.search(r"\b(?:sold|threw|on purpose|throwing|my fault)\b",w):
            return step(name,"blamed","so you were supposed to get caught too?")
        if re.search(r"\b(?:die too|get caught too|both die|both get caught)\b",w):
            return step(name,"reply","nah you made the right call")
    if re.search(r"\b(?:left|abandoned|forgot|ditched) me (?:in|inside) (?:a |the )?(?:pod|tube)\b",w):
        return step("rescue","left","did they come back?")
    if name=="rescue":
        if re.search(r"\b(?:last|final) (?:pc|computer)\b",w):
            return step(name,"pc","that PC wasn't going anywhere")
        if re.search(r"\b(?:someone|somebody|teammate|another player) (?:was )?(?:closer|nearby|right there)\b",w):
            return step(name,"cover","oh then yeah i'd stick with the PC")
        if re.search(r"\b(?:came back|got me out|saved me|rescued me|freed me)\b",w) and "never" not in w:
            return step(name,"saved","ok that changes things | did you both get out?")
        if re.search(r"\b(?:was (?:it|that) (?:the )?(?:right|wrong|smart|worth)|would you have done|good play|should (?:she|he|they) have)\b",w):
            return {"pc":"i'd save first unless someone was already on it",
                    "cover":"yeah if the closer player went for you",
                    "saved":"it worked out | still risky though"}.get(stage,"i'd go for the save if nobody else was close")
    if re.search(r"\bi (?:finally |just |actually )?(?:beat|won against) (?:my |a |that )?(?:friend|duo|brother|sister|rival|him|her|them)\b",w):
        return step("win","won","how close was it?")
    if name=="win":
        if re.fullmatch(r"(?:by |just )?(?:one|1|a single) (?:point|second|goal|kill|round)",w):
            return step(name,"close","a win's a win")
        if re.search(r"\b(?:wants?|asked for|challenged me to) (?:a )?rematch\b",w):
            return step(name,"rematch","best of three?" if stage!="close" else "i'd want a rematch too")
        if stage=="rematch" and re.fullmatch(r"(?:should i|would you)(?: do it| accept| play| go for it)?",w):
            return step(name,"answer","yeah | give them another shot")
    if re.search(r"\b(?:i have|ive got|i got|my) (?:an? )?(?:exam|test|quiz) (?:is )?(?:tomorrow|tmr|tmrw|today|in the morning)\b",w):
        return step("exam","due","did you get any studying in?")
    if name=="exam" and stage!="done":
        if re.fullmatch(r"(?:(?:i|even|studying|started|study|really|havent|didnt|never|not|yet|none|nope|no|at|all) ?)+",w) and re.search(r"\b(?:havent|didnt|never|not yet|none|nope|no)\b",w):
            return step(name,"late","maybe close Roblox first")
        if re.search(r"\bone more (?:game|round)\b",w) and "ago" in w:
            return step(name,"late","that round's taking a while")
        if re.search(r"\b(?:leaving|logging off|gtg|going now)\b",w):
            return step(name,"done","good luck on the exam")
    if re.search(r"\b(?:difference between|difference in) (?:a )?(?:planet and (?:a )?star|star and (?:a )?planet)\b",w):
        return step("space","star","stars like the Sun make light through fusion | planets mostly reflect it")
    if re.fullmatch(r"is (?:the )?sun (?:a )?star",w):
        return step("space","sun","yeah | it's the closest one to us")
    if re.search(r"\b(?:how do we see|why can we see|why does|how does) (?:the )?moon(?: shine| glow| light up)?$",w):
        return step("space","moon","sunlight bounces off the Moon and reaches us")
    if re.fullmatch(r"(?:what is|whats|explain) (?:a )?black hole",w):
        return step("gravity","hole",None)
    if name=="gravity":
        if re.search(r"\b(?:why|how) (?:cant|doesnt) (?:even )?light (?:get out|escape)\b",w):
            return step(name,"light","inside the event horizon every path forward leads inward")
        if re.search(r"\b(?:what happens|what would happen) if i (?:fall|fell) in\b",w):
            return "you'd get stretched out | gravity pulls harder on the end that's closer"
    if name and re.match(r"^(?:who|where|whats|what is|tell me about|new topic|anyway)\b",w):
        person.pop("story",None)
    return None


def reply(words,person,now,previous,mood):
    if re.fullmatch(r"(?:nvm |oh |wait )?(?:she|he|they) (?:just )?(?:said sorry|apologi[sz]ed)(?: now| tho| lol)?",words):
        person.pop("story",None)
        return "oh good | you two cool now?"
    if re.fullmatch(r"(?:what (?:was i|were we) talking about|what did i (?:say|ask))(?: earlier| before| last)?",words):
        for role,msg in reversed(person["turns"]):
            if role!="user":
                continue
            for pattern,subject in RECALL.items():
                if re.search(r"\b(?:"+pattern+r")\b",d.key(msg)):
                    return "we were talking about "+subject
        return "remind me?"
    if re.search(r"\b(?:tonight|today|live|right now|currently)\b",words) and re.search(r"\b(?:score|scoring|price|scores|winning|win the game|won the match|won the game|league table|standings)\b",words):
        return "i can't check live scores" if "price" not in words else "i can't check the price rn"
    if re.search(r"\b(?:how many|whats|what is) (?:subs|wins|followers|friends|points|kills|levels|coins|robux|ping|fps) (?:do i have|am i at)\b",words):
        return "i can't see that"
    if re.fullmatch(r"(?:wait |but |bro )?(?:didnt|did not) (?:u|you) say (?:u|you) (?:like|liked|love|loved|hate|hated) (?:it|that|them)",words):
        # Check the actual confirmed lines rather than accepting their premise.
        praise=bool(re.search(r"\b(?:like|liked|love|loved)\b",words))
        match=r"\bi (?:really )?(?:like|liked|love|loved)\b" if praise else r"\bi (?:really )?(?:hate|hated)\b"
        if not any(re.search(match,d.key(line)) for line in previous):
            return "when did i say that?"
    if mood in ("hurt","repair","rude","reported"):
        person.pop("story",None)
        return None
    w=short(words)
    return football(w,person,now,previous) or personal(w,person,now) or story(w,person,now)

# Follow-ups are resolved against this speaker's recent *delivered* turns.
# Do not turn a one-off geography question into a permanent interest.
CITIES = {
    "hanoi": ("Hanoi", "Vietnam", "the Old Quarter looks so good at night", "i'd go for the egg coffee"),
    "paris": ("Paris", "France", "i'd spend all day in the Louvre", "the bakeries alone would get me there"),
    "cebu": ("Cebu", "the Philippines", "the beaches look unreal", "i'd try the lechon"),
    "tokyo": ("Tokyo", "Japan", "late night ramen alone is enough for me", "i'd go for the record shops too"),
    "seoul": ("Seoul", "South Korea", "i'd go for the street food", "especially the tteokbokki"),
    "london": ("London", "the UK", "i'd go for the football", "imagine catching a derby there"),
    "madrid": ("Madrid", "Spain", "i'd go straight to the Bernabeu", "you know i'm a Ronaldo fan"),
}
JOKES = (
    ("why did the computer go to the doctor?", "it caught a virus"),
    ("what do you call a fake noodle?", "an impasta"),
    ("why did the scarecrow get promoted?", "he was outstanding in his field"),
    ("what's a skeleton's least favorite room?", "the living room"),
    ("what do you call a fish with no eyes?", "a fsh"),
)
WHY = r"(?:why|how come|why tho|why is that|why not|but why|wdym|explain|give me a reason|what makes you say that)"


# Separate category questions from literal food combinations and recipe requests.
# A reason belongs to the answer actually delivered to this speaker.
CATEGORIES=(
    (r"cereal(?: with milk| in milk)? (?:count as )?(?:a )?soup", "nah | milk in a bowl doesn't make it soup",
     "otherwise my melted ice cream counts too", "cold soup is real | i'm questioning the milk part"),
    (r"(?:a )?hot ?dog (?:count as )?(?:a )?sandwich", "yeah | a sub still counts when the bread's connected",
     "it's filling in sliced bread | the hinge doesn't change that", "ok but a taco uses a tortilla"),
    (r"(?:a )?tomato (?:count as )?(?:a )?(?:fruit|vegetable|veggie)", "fruit in biology class | veggie in the kitchen",
     "the flower turns into the fruit and the seeds grow inside it", None),
    (r"(?:a )?strawberry (?:count as )?(?:a )?berry", "not botanically | bananas count though",
     "a strawberry grows from several ovaries in one flower", None),
    (r"water wet", "i'd say it makes things wet",
     "i use wet for something with liquid on it", "fair if you're counting one drop touching another"),
)


def category(w,last):
    for pattern,answer,reason,counter in CATEGORIES:
        if re.fullmatch(r"(?:is |would you call |do you consider |does )"+pattern,w):
            return answer
        if last and last in (d.key(answer.split(" | ")[-1]), d.key(answer)):
            if re.fullmatch(r"(?:but )?why(?: not| do you think (?:so|that)| is that| though)?|explain(?: that)?|how come|wdym",w):
                return reason
            if counter and re.search(r"\b(?:cold soup|gazpacho|tacos?|drops?)\b",w):
                if "milk" in answer and ("gazpacho" in w or "cold soup" in w): return counter
                if "bread" in answer and "taco" in w: return counter
                if "wet" in answer and "drop" in w: return counter
    return None


def banter(words,person,data,previous,intervening):
    """Use only this speaker's delivered setup for a callback."""
    w=short(words)
    last=d.key(intervening or (previous[-1] if previous else ""))
    prior=[d.key(msg) for role,msg in list(person["turns"])[-6:] if role=="user"]
    beast=data["role"]=="beast"
    response=category(w,last)
    if response: return response
    # A greeting can reopen a disagreement once. Don't carry the jab
    # forward into unrelated turns or a second greeting.
    reopening=bool(prior and prior[-1] in ("shut up","be quiet","shush","stop talking","shut it"))
    if w in ("hey","hi","yo","oyo") and reopening:
        return "oh now i can talk?"
    if re.fullmatch(r"who (?:made|created|built|programmed|coded|owns|designed) you(?: then)?|whos your (?:owner|creator|maker|developer)|who made your account",w):
        return "you mean the account or the chat?" if "account or" not in last else "i don't have a name for you"
    if "account or the chat" in last:
        if w in ("the account","account","your account","both"):
            return "i go by Tango | keeping the account stuff private"
        if w in ("the chat","chat","your chat","the ai","ai"):
            return "it's a custom chat setup"
    if re.fullmatch(r"(?:where (?:are )?you from|what country (?:are )?you from|where do you live|where you live|where you at irl)(?: irl)?",w):
        return "keeping that one private" if "rather keep" in last else "i'd rather keep that private"
    if w in ("why","why not","how come") and "private" in last:
        return "it's public chat"
    if re.fullmatch(r"(?:how (?:are )?you(?: doing| feeling)?|hru|how have you been|how was your day|how you been)(?: today)?",w):
        if reopening:
            return "good | thought i was supposed to be quiet tho"
        if last in ("im good how about you","how about you","how about yours","thought i was supposed to be quiet tho"):
            return "still good lol"
        return "i'm good | how about you?" if "day" not in w else "pretty chill | how about yours?"
    if last in ("how about you","how about yours","im good how about you","hows yours going"):
        if w in ("bad","terrible","not good","rough","not great","kinda bad","pretty bad","could be better"):
            return "what happened?"
        if w in ("good","pretty good","im good","great","im good too","good too"):
            return "anything fun happen today?" if any("day" in m for m in prior) else "you playing another round?"
    if w in ("shut up","be quiet","shush","stop talking","keep quiet","shut it"):
        if reopening:
            return "[skip]"
        if any("beg" in m or "free me" in m for m in prior):
            return "weren't you just asking me for a favor?"
        if last.endswith("what happened") or prior and re.search(r"\b(?:what|why|how|who|where|when)\b",prior[-1]):
            return "you literally just asked me"
        return "you know you can mute me right?"
    if w in ("you suck","you suck at this","youre trash at this","you are trash","youre trash","your trash","youre so bad","youre useless","youre a noob","youre so bad at this game","you are so bad","trash","noob","idiot"):
        if re.search(r"\b(?:lol|lmao|jk)\b",words) and "trash" in w:
            return "save the review for the scoreboard"
        if any("carried" in m or "nice save" in m for m in prior):
            return "that was a fast change of heart"
        if beast and any("free me" in m or "save me" in m for m in prior):
            return "and yet you're the one in the tube" if data.get("speakerCaptured") else "so much for asking nicely"
        if beast and data.get("chasing"):
            return "typing mid chase is bold"
        # Use the Dialogue 5 conversation path for general banter. Only
        # override it when there's a specific play to refer back to.
        return None
    if w in ("you talk too much","you yap too much","stop yapping","yapper","youre yapping","youre a yapper"):
        return "you keep asking follow ups" if len(prior)>=2 else "i'll give you the short version next time"
    if w in ("i beg you","im begging you","pretty please","please im begging","please man","please just this once"):
        if beast and (data.get("speakerCaptured") or "open the pod" in last or "teammate" in last):
            return "i can give them space to get you"
        if "free round" in last:
            return "so you want a free round?"
        return "what are you asking for?"
    if w in ("youre mean","you are mean","thats mean","that was mean","not funny","that hurt"):
        return "my bad | too far"
    if w in ("you wish","in your dreams","keep dreaming") and ("aim" in last or beast and data.get("chasing")):
        return "keep typing then"
    if w in ("im bored","im so bored","ask me something","pick a topic","wanna chat","lets talk","what should we talk about"):
        recent=" ".join(prior[-3:]+[last])
        if re.search(r"\b(?:ronaldo|messi|goat|football)\b",recent):
            return "last minute penalty | who are you giving it to?"
        if re.search(r"\b(?:music|paramore|song|album)\b",recent):
            return "what song are you skipping every time?"
        if re.search(r"\b(?:map|airport|mall|homestead)\b",recent):
            return "which map are you instantly voting against?"
    if last=="who are you giving it to":
        if w in ("me","myself","i would","i got this"): return "ok i respect the confidence"
        if w in ("messi","leo","lionel messi"): return "fair | i'm still handing it to Ronaldo"
        if w in ("ronaldo","cr7","cristiano"): return "yeah i'm not taking that ball off him"
    if w in ("wbu","hbu","what about you","and you"):
        if "game got you into" in last: return "i'd pick a classic obby"
        if "song" in last: return "Hard Times by Paramore"
        if "map" in last: return "i'd skip the mall | those escalators get me every time"
    return None


def situated(words, person, data, previous, mood, intervening):
    if mood in ("hurt","reported","repair"):
        return None
    w=short(words)
    last=d.key(intervening) if intervening else d.key(previous[-1]) if previous else ""
    role=data["role"]
    response=banter(words,person,data,previous,intervening)
    if response: return response
    if data.get("captured") is True and role=="survivor":
        if re.fullmatch(r"(?:are )?you (?:stuck|in (?:a |the )?(?:pod|tube)|frozen|captured)|do you need (?:help|a save)|need a save",w):
            return "yeah i'm in a pod"
        if re.fullmatch(r"should i (?:save you|come get you|finish (?:this|my|the) pc)|(?:save|hack) or (?:save|hack)",w):
            return "come get me if it's clear"
    if w in ("do you like music","you like music","you into music"):
        return "yeah mostly alt rock"
    favorite=re.fullmatch(r"my favorite anime is (naruto|haikyuu|bleach|one piece|death note)",w)
    if favorite:
        return {"naruto":"Lee dropping those weights tho","bleach":"the openings go hard",
                "haikyuu":"mine too | that block against Ushijima tho","one piece":"how far in are you?",
                "death note":"Light or L?"}[favorite[1]]
    if last=="lee dropping those weights tho" and w in ("who","which fight","what fight","which one","wdym","what do you mean"):
        return "Rock Lee vs Gaara"
    if last=="light or l" and w in ("light","l","what about you","wbu","hbu"):
        return "L for me" if w!="l" else "same | the way he baited Light on tv"
    shared=re.fullmatch(r"(?:i (?:like|love|listen to)|im into) (rock|alt rock|pop|metal|rap|jazz|paramore|anime|haikyuu|one piece|naruto|bleach)(?: too| as well)?",w)
    if shared:
        return {"rock":"i'm more into alt rock","alt rock":"you'd probably like Paramore",
                "paramore":"Hard Times is my pick","pop":"i lean more toward alt rock",
                "metal":"i need a good song to get into metal","rap":"i could use some new tracks",
                "jazz":"i like it when the bass gets a solo","anime":"i'm into sports anime",
                "haikyuu":"that block against Ushijima still gets me","one piece":"i'm scared to check the episode count",
                "naruto":"the soundtrack alone is worth it","bleach":"the openings go hard"}[shared[1]]
    if last=="which ronaldo goal are you picking":
        if re.search(r"\b(?:bicycle|overhead|juve|juventus)\b",w):
            return "even the Juve fans clapped for that one"
        if re.search(r"\b(?:porto|long shot)\b",w):
            return "from that far out too"
    if last=="what song have you had on repeat" and w in ("hard times","hard times by paramore"):
        return "that bass line gets stuck in my head"
    if re.fullmatch(r"(?:who are you|whats your name|what do i call you|what should i call you)",w):
        return "call me Tango"
    if re.fullmatch(r"(?:are )?you (?:a |an )?(?:bot|robot|ai)(?: for real)?",w):
        return "i'm Tango and i use ai"
    if re.fullmatch(r"(?:are )?you (?:new|a beginner)(?: here| to (?:this|the game|ftf|this game))?",w):
        return "i know the basics | what gave me away?"
    if re.fullmatch(r"(?:you|youre|are you|you are|youll be|you will be) (?:the )?beast next(?: round| game)?",w):
        return "maybe | we'll see next round"
    if re.fullmatch(r"(?:you|youre|are you|you are|you got) (?:the |a )?beast(?: now| this round| this time)?",w):
        return {"beast":"yep | you called it" if any("next round" in x for x in previous[-3:]) else "yep that's me",
                "lobby":"we're still in the lobby","survivor":"nah i'm a survivor this round"}[role]
    if w in ("i knew it","i already knew it","told you","called it","i called it") and ("called it" in last or "thats me" in last):
        return "ok what map are we getting next then?"
    if re.fullmatch(r"(?:youre |you are |am i |are you |is he |is she )?(?:my |your |the )?(?:boss|owner)(?: here)?",w) or w in ("i own you","im your owner"):
        return "since when did i sign up for that?"
    # Distinguish who saved whom and who is taking credit. Never infer a
    # successful action from an instruction or a third-person quotation.
    if re.fullmatch(r"(?:youre|you are|you sound like|you talk like) (?:a |an )?(?:bot|robot|ai)|are you (?:a |an )?(?:bot|ai) or (?:a )?(?:person|human)",w):
        return "i'm Tango and i use AI" if w.startswith(("are ","youre ","you are ")) else None
    if re.fullmatch(r"(?:(?:ty|thanks|thank you) for (?:saving|getting) me(?: out)?|you (?:just )?(?:saved me|got me out))",w):
        return "anytime" if "anytime" not in previous[-3:] else "i got you"
    if re.fullmatch(r"i (?:just )?(?:saved you|got you out)(?: twice| again)?",w):
        if w.endswith(("twice","again")):
            return "i'm basically your side quest now"
        return "ty for coming back"
    if re.fullmatch(r"i (?:just )?(?:saved everyone|saved the whole team|got everyone out|saved all of you)",w):
        return "ok you carried that round" if "carried that round" not in last else "save some for us"
    if re.fullmatch(r"(?:i )?(?:did|hacked|finished) (?:all the|every|all) (?:pcs?|computers?)(?: myself| alone| by myself)?",w):
        return "you did a whole group project solo"
    if re.fullmatch(r"i (?:hard )?carried (?:you|this team|that round|the team)",w):
        return "fine | put me in the backpack"
    if re.fullmatch(r"(?:you|youre|you are) (?:actually |so |really |the )?(?:best|goated|good|cracked|good at this|carried|clutched|did so good|did great)",w):
        if any("tell me what" in s or "play are we" in s for s in previous[-2:]):
            return "wait i thought i sold"
        if last in ("ty let me have this one","ty i needed that","say that again next round"):
            return "ok now you're just hyping me up"
        if w.endswith(("carried","clutched")):
            return "say that again next round"
        return "ty let me have this one" if role=="beast" else "ty i needed that"
    if re.fullmatch(r"(?:can you )?(?:flatter me|hype me up|glaze me|compliment me|say something nice about me)",w):
        return "you're my first pick for duos" if "first pick" not in last else "ok save some compliments for the rest of us"
    if re.fullmatch(r"you (?:sold|sold us|threw|did nothing|threw the game|sold the round|sold that round)",w):
        return "which play are we talking about?" if person["strikes"]<2 else "you gonna tell me what happened?"
    if re.fullmatch(r"you (?:left me|ditched me|let me die|left me to die|left me in (?:a|the) (?:pod|tube)|never saved me|didnt save me)",w):
        return "i've got the hammer this round" if role=="beast" else "should i have turned back?"
    if re.fullmatch(r"you owe me(?: one)?",w):
        return "fine | next save's on me" if role=="survivor" else "what do i owe you?"
    if re.fullmatch(r"(?:i )?(?:let you die|left you|left you in (?:a|the) (?:pod|tube))",w):
        return "bro at least wave on your way past"
    if w in ("whats brb","brb means what","what does brb mean","what does brb stand for"):
        return "be right back"
    if w in ("whats runner","what does runner do","how does runner work","when should i use runner"):
        return "use it on a straight stretch | you can't jump during the boost"
    if w in ("why didnt you use runner","why not use runner","why no runner","why didnt you use q"):
        return "can't jump with it | i'd save it for a clear stretch"
    if w in ("what are you doing","wyd","what you doing") and role=="beast" and data.get("freeRound") is True:
        return "letting everyone hack"
    if re.fullmatch(r"(?:(?:can|could|would) you )?(?:just )?(?:tell|give|send|crack|say|got|know|do you know) (?:me |us )?(?:a |some |any |one |another |a few |two )?(?:good |funny |bad |dad )?jokes?(?: please| pls)?|make me laugh|say something funny",w) or (
            w in ("another","another one","one more","got another","got any more","again","more","tell me another")
            and any(last==d.key(part) for joke in JOKES for part in joke)):
        seen={d.key(msg) for msg in previous}
        for setup,punch in JOKES:
            if d.key(setup) not in seen:
                return setup+" | "+punch
        return "your turn | make me laugh"
    for setup,punch in JOKES:
        if last==d.key(setup) and w in ("why","what","idk","i dont know","tell me","go on","what is it"):
            return punch
        if last==d.key(punch) and w in ("bruh","that was bad","corny","thats so bad","that was so bad","thats terrible","thats corny"):
            return "you asked for a joke | you didn't say a good one"
    if re.fullmatch(r"(?:you|youre|you are|your) (?:so |too |really )?(?:slow|slow af|slow as hell|too slow to catch me)",w):
        return "you keep stopping to type though" if role=="beast" else "still fast enough to read that"
    if re.fullmatch(r"(?:your aim (?:is )?(?:bad|trash|terrible)|you (?:really )?cant aim|you cant even hit me|you missed (?:all|every) (?:your )?(?:hits|swings))",w):
        return "keep typing | makes it easier to aim" if role=="beast" else "wrong person | i don't have the hammer"
    if re.fullmatch(r"(?:youre|you are|your|you) (?:so |really |actually )?(?:dumb|stupid|an idiot|a loser|clueless|braindead)",w):
        return "then tell me what i got wrong" if person["strikes"]<2 else "got anything besides that?"
    if re.fullmatch(r"(?:you|youre|you are) (?:so )?(?:bad|trash) at (?:chasing|being beast|beast|this game)",w):
        return "got a tip or just a review?" if person["strikes"]<2 else "ok i heard you the first time"
    if re.fullmatch(r"(?:your )?(?:ronaldo|cr7) (?:is |was )?(?:washed|overrated|trash|carried|mid)",w):
        return "which season are we talking about?" if "washed" in w else "overrated how?" if "overrated" in w else "even his Madrid years?"
    if re.search(r"\b(?:team|everyone|all)\b.*\b(?:likes|picks|prefers|agrees|says)\b.*\bmessi\b",w):
        return "since when is my pick a group vote?"
    if re.fullmatch(r"(?:what do you think (?:of|about)|how do you feel about) (?:ronaldo|cr7|cristiano ronaldo)",w):
        return "he's my pick | i could watch those Madrid goals all day"
    if re.fullmatch(r"(?:what if |but )?(?:messi|he) (?:won|has|got) (?:a |the )?world cup (?:and|but) (?:ronaldo|cr7) (?:hasnt|didnt|doesnt)",w):
        return "fair | i still prefer watching Ronaldo"
    if w in ("why","why tho","explain","like what") and last=="even his madrid years":
        return "he scored more than a goal a game for Madrid"
    if re.fullmatch(r"(?:do you know |can you tell me |tell me )?(?:where (?:is )?)(?:the )?[a-z ]{2,42}",w):
        location=re.sub(r"^(?:do you know |can you tell me |tell me )?where (?:is )?","",w)
        location=re.sub(r" (?:is|located)$","",location)
        if location in d.CAPITALS or location in d.COUNTRIES or location in CITIES:
            if location in CITIES and w not in ("where is paris","where is cebu"):
                city,country,_,_=CITIES[location]
                person["country"]=d.CAPITALS.get(location,"PH")
                person["capital_ref"]=True
                return city+"'s in "+country
            if not w.startswith("where is "):
                return d.geography("where is "+location,person)
    # Resolve "it" only across related exchanges. A new subject, another
    # speaker or a game action should break the reference.
    subject=None
    history=[d.key(x) for x in data["text"].split(" / ")[:-1]]
    if not intervening:
        history=[d.key(x) for _,x in list(person["turns"])[-6:]]+history
    for line in reversed(history):
        detail=next((name for name,(_,_,one,two) in CITIES.items() if d.key(one) in line or d.key(two) in line),None)
        if detail:
            subject=detail
            break
        cities=[key for key in CITIES if re.search(r"\b"+key+r"s?\b",line)]
        if cities:
            subject=cities[0] if len(cities)==1 else None
            break
        if any(line in (d.key(country), "in "+d.key(country)) for _,country,_,_ in CITIES.values()):
            continue
        if not re.fullmatch(r"(?:do you |do u |you |u |would you )?(?:(?:love|like|visit|go to) (?:it|that|there)|why|why tho|really|what country)",line):
            break
    question=re.fullmatch(r"(?:(?:do |would )?you (?:love|like|enjoy|visit|go to)|what do you think (?:of|about)) (.+)",w)
    if question:
        key=subject if question[1] in ("it","that","there","that city") else question[1]
        if key in CITIES:
            city,_,reason,extra=CITIES[key]
            if any(d.key(reason) in d.key(x) for x in previous[-3:]):
                if any(d.key(extra) in d.key(x) for x in previous[-3:]):
                    return "yeah i'd give "+city+" a shot"
                return "yeah | "+extra
            return "yeah "+reason if key!="madrid" else reason
        if question[1] in ("it","that") and not history and not intervening:
            return "which part?"
    if subject:
        city,country,reason,extra=CITIES[subject]
        if w in ("have you been there","you ever been there","have you ever been there","did you go there","you been there"):
            return "nah | just going off what i've seen"
        if re.fullmatch(WHY,w) and d.key(reason) in last:
            return extra
        if w in ("which country","what country is that in","where is it","what country"):
            return country
        if w in ("really","you sure","are you sure","prove it","source") and country.lower() in last and subject!="cebu":
            return city+" is the capital of "+country
    return None


def continue_topic(words,person,lines,now,mood):
    """Occasionally give a regular conversation partner a related opening."""
    if (not lines or len(lines)!=1 or "?" in lines[0] or mood not in ("chat","win","banter")
            or now-person.get("asked_at",-1000)<65 or person.get("brief_until",0)>now):
        return
    sent=[s for role,s in person["turns"] if role=="assistant"]
    if len(sent)<2 or any("?" in s for s in sent[-2:]):
        return
    w=short(words)
    if re.fullmatch(r"(?:do )?you (?:like|love) (?:hanoi|paris|tokyo|london|madrid|seoul|cebu)",w):
        lines.append("what do you like about it?")
    elif re.fullmatch(r"(?:i love|i like|im into|i listen to|my favorite band is) [a-z ]{2,25}",w):
        if re.search(r"\b(?:paramore|rock|jazz|rap|pop|metal|band|music|songs|album)\b",w):
            lines.append("what song have you had on repeat?")
        elif re.search(r"\b(?:anime|haikyuu|naruto|one piece|bleach)\b",w):
            lines.append("who's your favorite character?")
    elif w in ("do you like music","you like music","you into music"):
        lines.append("what song have you had on repeat?")
    elif w in ("same","same here","me too","i agree") and re.search(r"\b(?:ronaldo|cr7)\b",d.key(sent[-1])):
        lines.append("which Ronaldo goal are you picking?")
