"""Conversation state shared by the loopback service and the offline replays."""
import re
import dialogue as d

LAUGH = r'(?:(?:bro|bruh|dude|fr|lol+|lmao+|lmfao+|haha+|ahah+|nah+|yo) )*(?:lol+|lmao+|lmfao+|haha+|ahah+)(?: (?:bro|bruh|dude|fr|man|ok))*'
CORRECTION = r"(?:(?:wait|no|nah|sorry|mb|actually|bro) )*(?:i mean|i meant|i said|make that|i was talking about|i was asking about) "
CATEGORIES = r"anime|movies?|films?|shows?|music|genres?|bands?|songs?|maps?|games?|teams?|food|drinks?|colou?rs?|characters?|players?|cities|city|pets?"
ALIAS = {"movies":"movie","films":"movie","film":"movie","colour":"color","colours":"color","cities":"city",
         "genre":"music","genres":"music","players":"player"}
def category(name):
    return ALIAS.get(name, name.removesuffix("s"))


def turn(text):
    """Interpret a burst as one speaker's ordered messages, keeping the raw text for Qwen."""
    parts = [re.sub(r"^(?:(?:yo|hey|bro) )?tango | tango$", "", d.key(p)) for p in text.split(" / ")]
    meaningful = [p for p in parts if p and not re.fullmatch(LAUGH+r"|(?:yo|hey|wait|bro|tango|lol|fr|lmao|pls|please|hello|bruh)",p)]
    if not meaningful:
        return parts[-1] or "yo"
    while len(meaningful)>1 and re.fullmatch(r"(?:why|and why|explain|pick one|just pick|be honest|just answer|tell me|quick|be fr)",meaningful[-1]):
        meaningful.pop()
    last = meaningful[-1]
    if len(meaningful)>1:
        prev = meaningful[-2]
        if re.match(CORRECTION,last):
            return correct(prev,last)
        if re.search(r"\b(?:or|and|because|but|to|on|the|your|ur|my|is|are|favorite|fav|about|what|where|why|who|which|rather|prefer)$",prev) or re.match(r"(?:or|vs|and why) ",last):
            return prev+" "+last
    return last


def correct(previous, words):
    """Only inherit the previous question when the new words can replace its object."""
    tail = re.sub(CORRECTION,"",words)
    if tail==words:
        return words
    if re.match(r"(?:what|who|where|when|why|how|which|is|do|did|can) ",tail):
        return tail
    subject = re.fullmatch(r"((?:(?:what is|whats) (?:the )?)?capital of |where is |what (?:country|continent) is )(.+)",previous)
    if subject and (tail in d.COUNTRIES or tail in d.CAPITALS or tail=="cebu"):
        return subject[1]+tail
    if d.alternatives(tail) or d.resolve_view(tail):
        return tail
    return words


def preferences(person, words, now):
    """Store a speaker's explicit choices, separately from Tango's confirmed output."""
    likes = person.setdefault("likes",{})
    old,at = person.get("subject",("",0))
    if now-at>90:
        old=""
    fav = r"(?:fav|fave|favorite|favourite)"
    cat = r"("+CATEGORIES+r")"
    obj = r"([a-z0-9][a-z0-9 ]{0,32})"
    w = re.sub(r"^(?:(?:bro|hey|yo|so|ok|wait|actually|nah|no|btw) )+","",words)
    w = re.sub(r"(?: again| then| tho| bro| lol| rn| remember)+$","",w)
    match = re.fullmatch(r"my "+fav+" "+cat+r" (?:is |was )?"+obj,w)
    if match:
        kind,value = category(match[1]),match[2]
    else:
        match = re.fullmatch(obj+r" (?:is|was) my "+fav+" "+cat,w)
        if match:
            kind,value = category(match[2]),match[1]
        else:
            mine = re.fullmatch(r"(?:mine is|mines|my pick is|i meant|i mean|make that|i said) "+obj,w)
            kind,value=old,mine[1] if mine and old else ""
            if value and (w.startswith(("i meant ","i mean ","i said ","make that ")) and person.get("last_owner")!="speaker"
                          or value in ("yours","you","your pick","ur pick","your favorite","mine","that","me")):
                value=""
    value=re.sub(r"^(?:actually|probably|definitely) ","",value)
    if value and not re.search(r"\b(?:what|where|who|why|when|which|was|you|your|not|or|is|but|if|and|that|guess|can|did|do|does)\b",value):
        likes[kind]=value
        person["last_like"]=kind
        person["last_owner"]="speaker"
        person["subject"]=(kind,now)
        return None
    disown=re.fullmatch(r"(?:(?:i (?:hate|dont like|no longer like)) (.+)|(.+) (?:isnt|is not) my "+fav+r"(?: \w+)?(?: anymore)?)",w)
    if disown:
        value=disown[1] or disown[2]
        for k in list(likes):
            if likes[k]==value:
                del likes[k]
        if person.get("liked")==value:
            person.pop("liked")
        return None
    named = re.search(r"\b"+cat+r"\b",w)
    kind = category(named[1]) if named else old
    mine = (re.fullmatch(r"(?:(?:do )?(?:you|u) (?:still )?(?:remember|know) |tell me )?(?:(?:what|which|whats|whos) (?:is |was )?)?my "+fav+r"(?: "+cat+r")?",w)
            or re.fullmatch(r"(?:what|which|who) "+cat+r" (?:do|did) i (?:say i )?(?:love|prefer|like|liked|pick|picked)(?: most| best)?",w)
            or re.fullmatch(r"(?:(?:what|who|which one) (?:was mine|is mine|did i (?:say|pick|choose))|what about mine|i meant mine|no mine|mine)",w))
    if mine:
        if not kind:
            return "your favorite what?"
        person["subject"]=(kind,now)
        person["last_owner"]="speaker"
        return "you said "+likes[kind] if kind in likes else "i don't think you told me"
    if re.fullmatch(r"(?:what about |how about |i meant |i mean |i said )?(?:yours|your pick|ur pick|your favorite|ur fav)|(?:what about you|how about you|wbu|hbu)",w) and old:
        if old in d.VIEWS:
            return d.VIEWS[old][0]
        if old=="band":
            return "Paramore"
        if old=="song":
            return "Hard Times by Paramore"
    if named and kind in person["picks"] and re.search(r"\b(?:again|earlier|did (?:u|you) (?:say|pick|choose)|was (?:ur|your)|what was it)\b",w+" "+words) and not re.search(r"\b(?:i|my|me|his|her|they)\b",w):
        person["subject"]=(kind,now)
        return person["picks"][kind]
    if named and re.search(r"\b(?:your|ur|you|u|"+fav+r")\b",w) and " my " not in " "+w+" ":
        person["subject"]=(kind,now)
        person["last_owner"]="bot"
    return None


def compact_context(data):
    """Short, chronological, session-local context. No raw user IDs in prompts."""
    rows=[]
    for entry in data.get("nearby",[]):
        if not isinstance(entry,dict):
            continue
        speaker,text=entry.get("speaker"),entry.get("text")
        if (isinstance(speaker,str) and re.fullmatch(r"(?:self|game|reply|speaker|p[1-9])",speaker)
                and isinstance(text,str) and 0<len(text)<=140 and not d.RISK.search(text)
                and not text.lstrip().startswith("/") and not re.fullmatch(r"[#\s]+",text)):
            rows.append((speaker,text))
    return rows[-8:]


def room_topic(words):
    return re.search(r"\b(?:someone|they|them|he|she|said|everyone|yall|guys|that guy|agreed|agree|chat|what happened|right|who|why are we|we talking|we still|his|her|those|this|that|it|joke|wdym)\b",words)


def setup(person, rows, now):
    """Keep only the latest nearby statements by this speaker for callbacks."""
    seen=[d.key(t) for who,t in rows if who=="speaker"]
    if not seen and not rows and now-person["last"]<55:
        seen=[d.key(t) for who,t in person["turns"] if who=="user"][-4:]
    return seen


def callback(words, prior, rows, person, now, mood):
    """A punchline needs a real setup. Never attribute another player's words to this one."""
    w = re.sub(r"^(?:(?:wait|bro|nah|no|ok|fine|yo|actually) )+", "", words)
    if "going to hide" in w or "gonna hide" in w:
        if "whole time" in w and any("hiding spot" in p for p in prior):
            return "nah | someone has to do the PCs"
    if mood in ("hurt","rude","repair","reported") or person.get("scene",("",0))[0]=="rough" and person["scene"][1]>now:
        return None
    if re.search(r"\b(?:grief|died|lost my|miss my|missing|passed away|got hurt|sick|in hospital|ran away)\b",w):
        return None
    history=" / ".join(prior[-5:])
    pet=r"(cat|dog|hamster|rabbit|bird|parrot)"
    blamed=re.findall(r"\bmy "+pet+r" (?:hit|walked|bumped|unplugged|jumped|sat|stepped|moved|ran|knocked|pulled|pressed)\b",history)
    if blamed:
        if re.fullmatch(r"i (?:dont|do not) (?:even )?(?:have|own) a "+blamed[-1]+r"(?: lol| bro)?",w):
            return "wait | then who are we blaming?"
        animal=re.fullmatch(r"(?:i meant|i mean|it was|it was actually) (?:my |the )?"+pet+r"(?: lol| bro)?",w)
        if animal and animal[1]!=blamed[-1]:
            return "the "+blamed[-1]+" just turned into a "+animal[1]+"?"
    if re.search(r"\b(?:lag|lagging|ping|wifi|fps|frames)\b",history) and re.search(r"\bmy "+pet+r" (?:bumped|sat|stepped|hit|jumped|unplugged)\b",w):
        return "so we're blaming the "+re.search(r"\bmy "+pet,w)[1]+" now?"
    if re.fullmatch(r"(?:the )?beast (?:is |keeps )?(?:camping|guarding) (?:the )?(?:last )?(?:pod|tube)",w):
        return "can anyone pull the beast away?"
    if re.search(r"\b(?:camping|guarding|pod)\b",history) and re.search(r"\b(?:take the risk|rescue|save|go back)\b",w) and "last pc" in w:
        return "if they're about to freeze i'd risk it | otherwise finish the PC"
    if re.search(r"\b(?:fps|frames?) (?:dropped|froze|tanked)\b",w) and re.search(r"\b(?:lag|lagging|ping)\b",history):
        return "ah | so it was the frames"
    if re.fullmatch(r"(?:i |im )?(?:was |am )?lagging(?: so (?:bad|hard)| again| rn| bro)*",w):
        return "did you freeze or get pulled back?"
    if re.search(r"\b(?:essay|assignment|report|homework)\b",w) and re.search(r"\bdue (?:tomorrow|tonight|tmr|tmrw|today)\b",w):
        return "how much have you done?"
    if re.fullmatch(r"i opened (?:the |a |my )?(?:doc|tab|document)",w) and re.search(r"\b(?:essay|assignment|report|homework)\b",history):
        return "so zero words?"
    if re.search(r"\b(?:essay|tab|doc|assignment)\b",history) and re.search(r"\b(?:i )?(?:actually |already )?(?:wrote|finished) (?:two|three|a|one|[1-9]) (?:lines?|paragraphs?|sentences?|pages?)\b",w):
        return "ok now that counts"
    if re.search(r"\b(?:i opened|opening|i made|i started|i wrote) (?:the |a |my )?(?:tab|doc|document|title)\b",history+" / "+w):
        if re.search(r"\b(?:that counts|counts as|technically|at least i started|i started tho)\b",w):
            return "only if the tab writes the essay for you" if any("zero words" in line for who,line in person["turns"] if who=="assistant") else "how many words are in it?"
    if re.search(r"\b(?:last (?:one|game|round)|im leaving after this)\b",history) and re.fullmatch(r"(?:one more(?: game| round)?|run it back|again|last one|last round)(?: fr| pls| lol)*",w):
        return "what happened to last round?"
    if re.search(r"\b(?:i (?:never|dont) (?:tell|leak|say|give away)|i do not|i dont)\b",history):
        reveal=re.search(r"\b(?:im hiding|hiding|im behind|im under|im by)\b",w)
        leak=any(re.search(r"\b(?:hiding spot|leak|tell everyone|global|give away)\b",d.key(t)) for _,t in rows)
        if reveal and (leak or "hiding spot" in history):
            return "you just told the whole lobby"
    # A response to a challenge should address the reason that was actually given.
    if re.fullmatch(r"(?:pick|choose) (?:a|one) season",w):
        return "weather or a show?"
    if any(re.fullmatch(r"(?:pick|choose) (?:a|one) season",s) for s in prior[-2:]):
        if re.search(r"\b(?:series|show|tv)(?: season)?$",w):
            return "which show?"
        if re.search(r"\b(?:weather|year)\b",w):
            return "fall | hoodie weather"
    if re.fullmatch(r"(?:ronaldo|cr7) (?:clears|is better|over messi)(?: messi| bro| easily| tho| fr| lol)*",w):
        return "at finishing? | i'm still taking Messi overall"
    view=d.focus(person,now)
    if view=="football" or person.get("topic",(None,))[0]=="football":
        if view=="football" and re.search(r"\b(?:header|headers|in the air|striker|finisher|just finishing|penalty|penalties)\b",w) and not re.search(r"\b(?:how many|trophies|when did|scored|stats)\b",w):
            if re.search(r"\b(?:header|headers|in the air)\b",w):
                return "for a header? | Ronaldo"
            return "Ronaldo if all i need is a finish"
        if person.get("detail")=="finisher":
            if re.search(r"\b(?:switch(?:ed|ing)?|changed|earlier|overall|at the start|pick a side)\b",w):
                return "Messi overall | Ronaldo for that one chance"
            if d.short_followup(w):
                return "he's so good at losing his marker"
        if re.search(r"\b(?:ronaldo|cr7) (?:can )?(?:create|pass|dribble|playmake)s? too\b",w):
            return "he can | i'd still rather have Messi playing the final pass"
        if re.search(r"\b(?:ucl|knockouts)\b",w) and re.search(r"\b(?:trophies|knockouts|finals|titles|goals)\b",w) and not re.search(r"\b(?:how|what|when|who|which|many)\b",w):
            return "i'll give him knockouts | i'm picking for a whole season"
        if re.fullmatch(r"(?:ronaldo|cr7)(?: is|s)? (?:still )?my (?:goat|fav|favorite)(?: tho| bro| lol)*",w):
            return "fair | i'm still taking Messi"
    return None


# Common complete clauses that are disproportionately frequent in low quality
# responses from small models. Keep useful specifics after a detachable lead-in.
INTRO = re.compile(r"^(?:(?:oh right|gotcha|ah right|well then|ok(?:ay)? fine|good point|great question|fair point|sure thing|you know what|that's a (?:good|great|tough) (?:question|one))[,!. ]+)+",re.I)
HANGING = re.compile(r"\b(?:the|a|an|my|your|our|his|her|their|with|because|to the|like a|for the|i would|i'd|i'd probably|i guess i'd|it was the|by the|got any|but|and|or|i think that|i'm gonna|then i|i was just|i'm going to|let's just|in the|i don't know if|if you|if u)$")
CANNED = re.compile(r"\b(?:cool story bro|just trying to keep things real|sad to hear|need a listen|just trying to have|ive heard good things|good to see you here|how are you feeling about it|you should check it out|you got this|got it understood|ill be happy to|id be happy to|unmatched|legendary|too lethal|intense moments|keep things (?:interesting|moving)|always good to chat|lemme think of something|what a ride|how about we|we can always|unparalleled|an interesting (?:choice|question)|it all comes down to|personal preference|at the end of the day|i understand (?:how|your|that)|lets (?:just )?(?:focus|move on|keep things|dive|stay positive|change the subject|have fun)|mind you|no worries at all|good vibes|human vibes|i appreciate (?:you|that|your)|what else (?:can|do|is)|feel free to|what a (?:great|good) question|thats a tough (?:choice|one)|great choice|both (?:are|have) (?:their|great|amazing|legends)|lets see if you can|youve got this|keep up the|im here (?:to|for)|if you need anything|sorry for the confusion|in my opinion|personally i think|i see where youre coming from|when youre feeling fresh|what can i do for you|thats totally valid|i completely agree|interesting perspective|lets talk about something else|as a player)\b")
PERSONAL = re.compile(r"\b(?:my (?:younger self|childhood|first bike|old school|phone|parents|nightlight)|check (?:my )?phone|nightlight|when i was (?:a kid|little|younger)|im (?:a real (?:person|human)|human|not (?:a |an )?(?:bot|ai)|from|based in|located in|\d+ (?:years?|yrs?))|i (?:work|study|grew up|was born) (?:at|in)|(?:i have|ive got|i got|i need to get up for) (?:a |an )?(?:class|test|exam|school|job|brother|sister|dog|cat)|my (?:name is|brother|sister|grandma|grandpa|roommate|house|school|family|girlfriend|boyfriend|dog|cat)|its (?:sunny|raining|snowing|cold|hot) (?:here|outside)|im a (?:boy|girl|kid|teenager)|my (?:ping|fps) is [0-9]+|your (?:ping|fps) is [0-9]+)\b")
FORCED = re.compile(r"\b(?:bro|bruh|ngl|tbh|fr|lowkey|highkey|fam|no cap|deadass|bussin|ong|literally|slay|rizz)\b")
FILLERS={"oh","ah","right","ok","okay","ok fine","oh right","gotcha","sure","yeah sure","sounds good","cool","haha","great question","nice pick","interesting","fair point","good point","i see","ah right","well"}
LEAK = re.compile(r"\b(?:p[1-9]|peer[1-9]|speaker|latest message|system prompt|your reply|reply naturally|respond casually|previous context|as tango|roleplay|skip|insert name|no punctuation|in this scenario)\b")


def tighten(lines, words, mood, detailed, recent):
    """Don't send an unfinished message even if the other half is interrupted."""
    result=[]
    q = bool(re.search(r"\b(?:who|whos|what|whats|why|when|where|wheres|how|which|whose)\b",words))
    for raw in lines:
        line=INTRO.sub("",raw.strip()) or raw
        t=d.key(line)
        if not t or t in FILLERS and (q or len(lines)>1):
            continue
        if t and (CANNED.search(t) or PERSONAL.search(t) or LEAK.search(t)):
            break
        if re.search(r"\b(?:[0-9]+|one|two|three|four|five|six|seven|eight|nine|ten) (?:pcs?|computers?|survivors?|people left|players? left|studs?|kills?|wins?)\b",t):
            # These quantities come from game state only, never a completion.
            break
        if len(FORCED.findall(t))>2 or re.search(r"\b(\w+) \1 \1\b",t):
            break
        if re.match(r"(?:in|at|by|near|next to|im (?:at|near|by|inside|in)) (?:the )?(?:pod|pc|exit|barn|airport|library|kitchen|office|school|house|main room|blue room|red room|lobby)\b",t) and re.search(r"\bwhere\b",words):
            break
        if re.search(r"\b(?:omw|im on my way|on the way|just rescued|i saved|i got the rescue|ill follow|im following|im coming|i caught|i captured|ill go (?:get|save|help)|i got you out|i hit him|i hit her)\b",t):
            break
        if q and re.fullmatch(r"(?:yeah|oh|lol|nice|cool|haha|thats cool|for sure|yeah for sure|ok then|good question|so true|idk bro|it depends|depends|you tell me|what about you|you decide)",t):
            continue
        if result and not detailed and (re.fullmatch(r"(?:u|you|hbu|wbu|right|ya know|you know|thoughts|agree|any thoughts|what do you think|dont you think|how about you|what about you)",t) or t in FILLERS):
            break
        if result and line.endswith("?") and any(x.endswith("?") for x in result):
            break
        if HANGING.search(line.strip(" ,.!?")):
            # Even after linking fragments, the final clause can be incomplete.
            break
        if t in {d.key(x) for x in recent[-5:]}:
            continue
        result.append(line)
    return result


def link_fragments(lines):
    joined=[]
    for line in lines:
        if joined and HANGING.search(joined[-1].strip(" ,.")) and not joined[-1].endswith("?"):
            joined[-1]=joined[-1].rstrip(",. ")+" "+line
        else:
            joined.append(line)
    return joined


def flip(lines, pair, pick):
    """Block reversals, including 'X is good but I'd take Y'. Praise isn't a reversal."""
    if not pick or not pair or pick not in pair:
        return False
    other=next((s for s in pair if s!=pick),None)
    if not other:
        return False
    t=d.key(" ".join(lines))
    v=r"(?:pick(?:ing)?|choos(?:e|ing)|prefer|take|tak(?:ing)|go(?:ing)? (?:with|for)|rather have|vote for)"
    return bool(re.search(r"\b(?:i|id|im|i would|ill) (?:still |actually |definitely |rather )?"+v+r" "+re.escape(other)+r"\b",t)
                or re.search(r"\b"+re.escape(other)+r" (?:is my (?:pick|choice)|over "+re.escape(pick)+r"|all the way)\b",t)
                or re.search(r"\b(?:i (?:hate|dont like|wouldnt pick)|im not picking) "+re.escape(pick)+r"\b",t)
                or re.fullmatch(re.escape(other)+r"(?: tbh| fr| easily| for sure)?",t))


def samples(words, mood, prior):
    """Illustrate pragmatic intent without inserting invented facts in history."""
    if mood in ("hurt","repair","reported","rude"):
        return None
    if re.search(r"\b(?:homework|essay|studying|assignment|deadline|due|tab|doc|procrastinating)\b",words):
        return ("i opened the doc", "ok", "that's progress", "how many words did you write?")
    if re.search(r"\b(?:fps|mouse|wifi|ping|lag|frame)\b",words):
        return ("my cat stepped on the keyboard","didn't you say it was lag?","i meant my dog","pick one suspect")
    if re.search(r"\b(?:map|votes?|homestead|airport|prison)\b",words):
        return ("we keep arguing over maps","watch us get the one nobody picked")
    if re.search(r"\b(?:food|ramen|cheese|pizza|spicy|ketchup|toppings)\b",words):
        return ("pineapple on pizza","i'm listening","with ketchup","you lost me")
    if re.search(r"\b(?:one more|last one|last round)\b",words) and prior:
        return ("i said one more round","that was three rounds ago","this one's for real","sure it is")
    return None


def subject_change(words, followup):
    """An independent question shouldn't inherit an old punchline or game role."""
    if followup or words.startswith("what if ") or re.search(r"\b(?:it|its|that|this|those|these|yourself|him|her|them|one|there|they|again|my|his|she|he|their|about|instead|earlier|too|then|else|called|said|chat|everyone|yall|you guys|happened)\b",words):
        return False
    return bool(re.match(r"^(?:what|whats|where|which|who|when|how|is|are|does|do|did|can|would|could)\b",words))


def consistent_yes_no(words, lines):
    if len(lines)<2 or not re.match(r"^(?:is|are|do|would|can|did|does) ",words):
        return lines
    first=d.key(lines[0])
    if first not in ("nope","nah","no","yeah","yep","yes"):
        return lines
    negative=first in ("nope","nah","no")
    other=r"^(?:yes|yeah|yep)\b" if negative else r"^(?:nah|no|nope)\b"
    rest=d.key(lines[1])
    if re.match(other,rest):
        return lines[:1]
    predicate=words.split()[-1]
    if negative and predicate not in ("you","me","it","that") and re.fullmatch(
            r"(?:(?:its|thats|just|basically|literally|definitely|a|an|the) )*"+re.escape(predicate),rest):
        return lines[:1]
    return lines


def thread_history(turns, words, followup, new_subject, room):
    if new_subject:
        return []
    history=list(turns)
    if followup or re.search(r"\b(?:that|it|they|him|her|those|there)\b",words):
        # Cut off history at the question that introduced this subject.
        for i in range(len(history)-1,-1,-1):
            role,old=history[i]
            if role=="user" and subject_change(turn(old),False):
                history=history[i:]
                break
    return history[-(4 if room else 8):]


def open_choice(text, output, previous=False):
    """Extract a short, explicit answer to an open choice, without guessed nouns."""
    change=previous and text.startswith("what if ") and re.match(r"^(?:then )?(?:i'd|i would|i'll) (?:take|bring|pick|choose|go with) ",output.lower())
    if not change and not re.search(r"\b(?:bring|choose|take|pick|pack|keep|visit|save|eat|carry|one item|one thing|go anywhere|could have)\b",text):
        return None
    if d.alternatives(text) or d.resolve_view(text):
        return None
    line=output.split(" | ")[0].lower().removeprefix("then ")
    match=re.fullmatch(r"(?:(?:i'd|i would|i'll|i|i'm) (?:bring|choose|take|pick|pack|keep|visit|save|eat|carry|go with|taking|bringing|picking) |(?:my pick is|probably) )?([a-z][a-z' ]{1,37})",line)
    if not match or line.endswith("?"):
        return None
    item=match[1]
    if len(item.split())>5 or re.search(r"\b(?:i|im|id|you|my|your|it|not|what|depends|no|nah|yes|yeah|idk|maybe|nothing|that|there|sure|whatever|why|but|because|with|if|is|are)\b",d.key(item)):
        return None
    return item


def commitment(person, words, now):
    saved=person.get("open_choice")
    if not saved or now-saved[2]>90:
        return None
    item,_,_=saved
    if re.search(r"\b(?:actually i meant|i was asking|i meant|new question|different question|change the subject)\b",words):
        return None
    if re.search(r"\b(?:still|again|earlier|changed|switched|pick|chose|choose|take|bring|change your mind|change ur mind)\b",words) and re.search(r"\b(?:it|that|what did|would you still|would u still|your pick|ur pick|changed|switched)\b",words):
        return "still "+item
    if re.search(r"\b(?:no signal|without (?:a )?signal|no (?:internet|wifi|service)|offline)\b",words):
        if re.search(r"\b(?:book|novel|comic|notebook|compass|map|knife|rope|shelter|tent|pencil|matches|water|food|boat|tool|axe|lighter|fishing rod)\b",item) and not re.search(r"\b(?:phone|tablet|kindle|online|digital|ebook)\b",item):
            return "good thing i don't need wifi for that"
    return None


def payoff(words, prior, person, now):
    """Track the original setback, then accept a correction and the eventual result."""
    if re.fullmatch(r"(?:i |im |i am )?(?:finally |just )?(?:got out|got free|made it out|got unstuck|free now)(?: finally| lol| bro)?",words):
        if any(re.search(r"\b(?:stuck|wedged|trapped)\b",t) for t in prior[-4:]):
            return "finally free" if "finally" not in words else "about time"
    correction=re.fullmatch(r"(?:not (?:the )?([a-z]+) )?(?:i meant|i mean) (?:the )?([a-z]+)",words)
    if correction and prior and re.search(r"\b(?:stuck|wedged|tripped)\b",prior[-1]):
        if correction[1] and correction[1] not in prior[-1].split():
            return None
        if correction[2] in ("desk","chair","vent","door","locker","stairs","wall","window","table","corner","crate"):
            return "oh the "+correction[2]+" | did you get out?"
    if any(re.search(r"\b(?:assignment|essay|homework|project|report|paper)\b",t) for t in prior[-4:]):
        if re.search(r"\b(?:wasnt|was not|isnt|is not) (?:even )?due (?:today|yet|tomorrow|tonight)\b",words):
            if any(re.search(r"\b(?:stayed up|all night|lost sleep)\b",t) for t in prior):
                return "so you could've slept?"
            return "at least it's out of the way" if any("done" in t for t in prior) else None
        if re.fullmatch(r"(?:(?:i|but|finally|at least|actually|just) )*(?:got it done|finished it|its done|im done)(?: tho| lol| finally)?",words):
            return "now you can sleep" if any("stayed up" in t for t in prior) else "one less thing to worry about"
    return None
