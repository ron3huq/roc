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
        return "yeah i'm a bot"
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
