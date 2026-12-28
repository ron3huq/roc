"""Grounded answers and turn-level memory. No game input or network calls."""
import json
import re
import unicodedata
from pathlib import Path


def key(text):
    text = unicodedata.normalize("NFKD", text.casefold().replace("’", "'"))
    return " ".join(re.findall(r"\w+", "".join(c for c in text if not unicodedata.combining(c)).replace("'", "")))


PLACES = json.loads(Path(__file__).with_name("places.json").read_text(encoding="utf8"))
COUNTRIES = {key(name): code for code, (name, _, _) in PLACES.items()}
COUNTRIES.update(usa="US", uk="GB", uae="AE", **{"united states of america": "US", "the us": "US"})
CAPITALS = {key(city): code for code, (_, city, _) in PLACES.items() if city}
REGIONS = {"TR": "Europe and Asia", "RU": "Europe and Asia", "KZ": "mostly in Asia",
           "EG": "mostly in Africa", "GE": "the Caucasus", "FR": "western Europe",
           "VN": "Southeast Asia", "JP": "East Asia", "PH": "Southeast Asia"}
SEATS = {"ZA": "Pretoria for the executive | Cape Town for parliament | Bloemfontein for the judiciary",
         "BO": "Sucre | the government sits in La Paz", "NL": "Amsterdam | the government sits in The Hague",
         "CH": "Bern is the federal city", "LK": "Sri Jayawardenepura Kotte is the legislative capital",
         "PS": "East Jerusalem is claimed | Ramallah is the administrative center",
         "IL": "Jerusalem | its status is disputed", "NR": "no official capital | the government is in Yaren"}


def geography(text, memory):
    t = key(text)
    t = re.sub(r"^(?:whats|what is) (?:its|the) capital$", "capital", t)
    capital = re.fullmatch(r"(?:(?:whats|what is|name|tell me|and|what about) )?(?:the |its )?capital(?: city)?(?: of (.+))?", t)
    location = re.fullmatch(r"(?:where is|where s|wheres|where in the world is|what continent is|what country is) (.+?)(?: located| in| bro)?", t)
    prior = memory.get("country")
    other = re.fullmatch(r"(?:what about|how about|and) (?:the )?(.+?)(?: tho)?",t)
    if prior and other and other[1] in COUNTRIES:
        code = COUNTRIES[other[1]]
        memory["country"] = code
        if memory.get("capital_ref"):
            return SEATS.get(code, PLACES[code][1] or "no capital listed")
        return REGIONS.get(code, PLACES[code][2])
    if prior and t in ("which continent", "what continent"):
        return REGIONS[prior] if prior in ("RU","TR") else PLACES[prior][2]
    if prior and t in ("where is it", "where is that", "what country is that", "which country"):
        if memory.get("capital_ref") or "country" in t:
            return PLACES[prior][0]
        return REGIONS.get(prior, PLACES[prior][2])
    if not (capital or location):
        if prior and t=="where exactly":
            return REGIONS.get(prior, PLACES[prior][2])
        return None
    memory["capital_ref"]=bool(capital)
    phrase = (capital or location)[1] or ""
    code = COUNTRIES.get(phrase) or COUNTRIES.get(phrase.removeprefix("the "))
    if capital and not phrase:
        code = prior
    if capital and code:
        memory["country"] = code
        return SEATS.get(code, PLACES[code][1] or "no capital listed")
    if location and code:
        memory["country"] = code
        return REGIONS.get(code, PLACES[code][2])
    if location and phrase in CAPITALS and phrase not in ("paris", "it"):
        code = CAPITALS[phrase]
        memory["country"] = code
        name = PLACES[code][0]
        return "in " + ("the " if code in ("US", "GB", "PH", "NL", "AE") else "") + name
    return None


# Each opinion has a short answer and concrete reasons. They are fictional
# tastes, not claims about a physical address, personal life or match history.
VIEWS = {
    "city": ("Tokyo", "late night ramen", "i'd take the trains over sitting in traffic", "i'd get lost in those record shops"),
    "anime": ("Haikyuu", "they made me care about the other team too", "even a single block feels like a match point", "Tsukishima's block against Ushijima"),
    "music": ("alt rock", "i like the drums a little too loud", "Paramore mostly", "try Hard Times by Paramore"),
    "movie": ("Coco", "that last song with his grandma got me", "the song means something totally different by the end", "the way she starts singing along"),
    "drink": ("boba", "i want a snack with my drink", "brown sugar with less ice", "the pearls are half the point"),
    "football": ("Messi", "he can play the final pass or finish it himself", "think about that run against Croatia", "he drew the defenders in before the cutback"),
    "color": ("blue", "navy goes with almost everything", "red's too loud for me"),
    "map": ("Homestead", "i like chasing people around the barn", "there's more than one way to lose the beast"),
}
TITLES = ("Tokyo", "Nekoma", "Kenma", "Haikyuu", "Tsukishima", "Ushijima", "Coco", "Remember Me", "Paramore", "Hard Times", "Messi",
          "Ronaldo", "Neymar", "Croatia", "Barcelona", "Seine", "Cebu", "Visayas", "La Paz", "The Hague",
          "Tango", "Roblox", "Minecraft", "Valorant", "Fortnite", "Homestead", "UCL", "PC", "FTF", "NBA",
          "Flee the Facility", "Naruto", "One Piece", "Attack on Titan", "Death Note", "Luffy", "Goku")
# Avoid capitalizing common English words such as 'nice' or 'reading'.
CANON = {s.lower(): s for s in [*(x for row in PLACES.values() for x in row if x), *TITLES]}
PROPER = re.compile(r"\b(?:" + "|".join(map(re.escape, sorted(CANON, key=len, reverse=True))) + r")\b", re.I)
RISK = re.compile(r"(?:https?[:/]|www\.|@|[\w-]+\.(?:com|net|org|gg|io|me|xyz|co|app|dev)\b|"
                  r"\b(?:discord|snapchat|instagram|tiktok|whatsapp|telegram|facebook|youtube|twitter|wechat|"
                  r"my address|my number|text me at|call me at|my email|my school is|"
                  r"fuck\w*|shit\w*|bitch\w*|asshole\w*|dickhead\w*|cunt\w*|kys|stfu)\b|(?:\d[\s().+-]*){7})", re.I)


def style(line, original):
    """Apply case and punctuation only after checking the unmodified text."""
    if RISK.search(line) or re.search(r"(?:^|[\s,])(?:\[?skip\]?|<skip>)\s*[.!?]*$", line, re.I):
        return ""
    line = line.strip().lower().replace("’", "'")
    question = line.endswith("?")
    line = re.sub(r"(?<![a-z])'|'(?![a-z])", "", line)
    line = " ".join(re.sub(r"[^\w\s']|_", " ", line).split())
    if not line or line=="skip":
        return ""
    if question and not re.match(r"^(?:i(?:'m|'ve|'d|'ll)? |we (?:are|can|will) |that's |it's |my |yeah |thanks |got it$)", line):
        line += "?"
    # Preserve a proper name even when the player shouts.
    shout = original.isupper() and sum(c.isalpha() for c in original) >= 3
    if shout:
        line = line.upper()
    return PROPER.sub(lambda m: CANON[m[0].lower()], line)


def resolve_view(t):
    if re.search(r"\b(?:live|move|stay|travel|visit|go) (?:anywhere|(?:in|to) (?:any|another) (?:city|country))\b|"
                 r"\banywhere (?:to |you could |u could )?(?:live|move|visit|go)\b|"
                 r"\bwhere (?:would|could|wanna) .*?\b(?:live|move|visit|travel)\b|"
                 r"\b(?:dream city|favou?rite city|city would you live in)\b", t):
        return "city"
    if re.fullmatch(r"(?:bro )?(?:coffee or (?:boba|bubble tea)|(?:boba|bubble tea) or coffee)(?: tho| bro)?", t):
        return "drink"
    if re.search(r"\b(?:fav|favorite|favourite|best|top|what|which|last|name a|recommend|whats)\b", t):
        for kind, pattern in (("anime", "anime"), ("music", "music|genre|bands?"), ("movie", "movie|film")):
            if re.search(r"\b(?:" + pattern + r")\b", t) and not re.search(
                    r"\b(?:came out|released|directed|made by|wrote|created|won|grossed|in the world|means|my|history|industry|about|soundtrack of)\b", t):
                if re.search(r"\b(?:fav|favorite|favourite|best|top|hit|like|into|love|recommend|your|last|pick|ur)\b", t):
                    return kind
    return None


def challenge(t):
    return bool(re.search(r"\b(?:pick a side|which one is it|what did (?:u|you) pick|why (?:did )?(?:u|you) (?:pick|choose|change)|"
                          r"switched up|switching up|you switched|changed (?:ur|your) mind|no real reason|"
                          r"doesnt (?:even )?match|contradict|earlier you said|just talking|believe that|"
                          r"what (?:u|you) said earlier|are (?:you|u) sure|stand by that|just tell me where)\b", t))


def focus(memory, now):
    view = memory.get("view")
    return view[0] if view and now - view[1] < 120 else None


def commit(memory, words, lines, now):
    """A choice becomes conversational context only once its name was sent."""
    text = key(" ".join(lines))
    kind = resolve_view(words)
    if not kind:
        if "messi" in words or "ronaldo" in words:
            kind = "football"
        elif words in ("red or blue", "blue or red"):
            kind = "color"
        elif "map" in words:
            kind = "map"
    if kind and re.search(r"\b" + key(VIEWS[kind][0]) + r"\b", text):
        memory["view"] = (kind, now)
        memory["picks"][kind] = VIEWS[kind][0]
    elif focus(memory, now) and (challenge(words) or short_followup(words)):
        memory["view"] = (memory["view"][0], now)
    elif not re.search(r"\b(?:defensive|that|this|it|why|really|like|disagree|thought)\b", words):
        memory.pop("view", None)


def short_followup(t):
    return bool(re.fullmatch(r"(?:ok |but |nah |bro )?(?:why|how come|how so|why not|wdym|really|so what|what about you|"
                             r"which one|where|where exactly|just say it|give me a reason|name one|explain|prove it|"
                             r"why (?:do|did|would) (?:you|u) (?:like|choose|pick|want) (?:that|it|that one)|why that one|why there|why that|what kind|what song|which song|are you serious|you sure|what for)(?: tho| bro| lol| then)?", t))


def grounded(words, person, now, recent, role):
    """Return None for open dialogue. Keep an unknown answer unknown."""
    t = re.sub(r"\b(?:u|ur|r|cuz|tmr|tmrw|rn|fav|wut)\b",
               lambda m: {"u":"you","ur":"your","r":"are","cuz":"because","tmr":"tomorrow",
                          "tmrw":"tomorrow","rn":"right now","fav":"favorite","wut":"what"}[m[0]], words)
    t = re.sub(r"^(?:yo |bro |hey |wait |so )+", "", t).strip()
    def fresh(*choices):
        used = {key(old) for old in recent}
        return next((c for c in choices if any(key(bit) not in used for bit in c.split("|"))), "[skip]")

    if re.search(r"\b(?:called me|said i was|said im|told me im|keeps calling me) (?:an? )?(?:trash|idiot|stupid|useless|loser|noob|bad)\b",t):
        return fresh("that's rough | what happened?", "you don't owe them a reaction")
    if re.fullmatch(r"(?:you |youre |your )?(?:are )?(?:wrong|so wrong|so off|way off|not even close)(?: bro| lol)?", t):
        return fresh("which part?", "what am i missing?")
    if RISK.search(words) or re.search(r"\b(?:your|my|send|drop|give me) (?:phone|number|address|email|socials|insta|snap)\b", t):
        return "let's keep it in game"
    if re.fullmatch(r"(?:wyd|what (?:are )?you doing|what you up to)(?: bro| right now)?", t):
        return {"lobby":"waiting for the next round", "beast":"looking for survivors", "survivor":"trying to get out"}[role]
    if re.search(r"\b(?:weather|raining|snowing|temperature)\b", t) and re.search(r"\b(?:there|outside|like|today|right now|where you|over|is it)\b", t):
        return fresh("no clue | i can't check live weather", "i can't see the forecast")
    if re.search(r"\b(?:you got|you have|you go to|you in|you have to go to|got) (?:a |any )?(?:school|class|classes|homework)\b", t) or t=="what about school":
        return fresh("nah no school for me", "i don't go to school")
    if re.search(r"\bwhy (?:are )?you (?:still )?(?:up|awake) (?:so |this )?late\b", t):
        return "no bedtime here | what's keeping you up?"
    if re.fullmatch(r"(?:where (?:do )?you live|where are you from|where do you go to school)(?: irl| bro)?", t):
        return "i don't have a real world address"
    if re.search(r"\b(?:you|ever) .*(?:rage quit|ragequit)\b", t) and not re.search(r"\b(?:why did|made|making|when)\b", t):
        return "nah | i'd be asking for a rematch"
    if re.fullmatch(r"(?:are )?you (?:into|watch|like) anime(?: or nah| or not| too)?", t):
        return fresh("yeah | you watch any?", "yeah i'm into sports anime")
    if re.search(r"\b(?:you|youre) (?:always |so |getting |get )*(?:defensive|mad at me)\b", t):
        return fresh("fair | i came off a bit sharp", "i'm cool with you disagreeing")
    if re.fullmatch(r"(?:you |youre |your )?(?:are |so |actually )?(?:trash|bad|useless|garbage|suck|a bot|an idiot)(?: lol| lmao| bro)?", t) and not t.endswith("bot"):
        if person["strikes"] >= 2:
            return "alright enough"
        return fresh("save the review for the scoreboard" if t.endswith(("lol","lmao")) else "what did i mess up?",
                     "you got a point or just insults?")
    if t in ("shut up","shut it","leave me alone","stop talking"):
        return "[skip]"
    if re.fullmatch(r"(?:my bad|mb|sorry|i was joking|just kidding|jk)(?: bro| lol)?", t):
        return fresh("we're good", "all good")
    kind = resolve_view(t)
    last = focus(person, now)
    if kind:
        name, reason, more, *_ = VIEWS[kind]
        if kind == "music" and "band" in t:
            return "Paramore"
        if kind == "city":
            return fresh(name, "i'd go with Tokyo", "still Tokyo")
        if kind == "movie":
            return fresh("Coco | that last song with his grandma got me", name + " | " + more)
        if kind == "music":
            return fresh("mostly alt rock | a lot of Paramore", "alt rock")
        return fresh(name + (" tbh" if kind=="drink" else ""), name + " | " + reason, name + " | " + more)
    if last and t in ("why "+key(VIEWS[last][0]),"why "+key(VIEWS[last][0])+" tho"):
        return fresh(*VIEWS[last][1:])
    if last=="anime" and re.fullmatch(r"(?:name one|which team|what team|who|like who|give me an example)(?: then| bro)?",t):
        return fresh("Nekoma | i wanted Kenma to win too","Nekoma for sure")
    if last=="anime" and re.search(r"\b(?:favorite character|who do you like|who is your favorite)\b",t):
        return "Tsukishima | his block against Ushijima was so good"
    if last=="city" and re.fullmatch(r"(?:do you|you) (?:actually )?live (?:there|in tokyo)(?: right now)?",t):
        return "nah | that's where i'd go"
    if last=="drink" and re.fullmatch(r"(?:which|what) (?:one|kind|flavo[u]?r)(?: tho)?",t):
        return "brown sugar milk tea with less ice"
    if last=="movie" and re.fullmatch(r"(?:what|which) (?:part|scene|song)(?: tho)?",t):
        return "when he sings Remember Me to his grandma"
    if last and (short_followup(t) or challenge(t)):
        name, reason, more, *other = VIEWS[last]
        if last=="city" and re.search(r"\b(?:changed|change)\b",t):
            return fresh("i didn't change my mind | i'd go for the food", "same city | the trains are a bonus")
        if last == "city" and ("where" in t or t=="just say it"):
            return fresh("Tokyo in Japan", "still Tokyo", "i meant Tokyo")
        if last == "music" and "song" in t:
            return "Hard Times by Paramore"
        if re.search(r"\b(?:changed|switch|switched|doesnt|contradict|earlier|change)\b", t):
            if last=="city":
                return fresh("i said i'd move there | not that i live there", "Tokyo's still my pick", more)
            return fresh("i'm still going with "+name, reason, more)
        if re.search(r"\b(?:pick a side|which one|sure|believe that|just talking|what did you pick)\b", t):
            return fresh(name + " for sure", "still "+name, more)
        return fresh(reason, more, *other, "i'm sticking with "+name)
    if t in ("just tell me where","which one is it then","pick a side") and not recall(person,words,now):
        return "which one do you mean?"
    return None


def alternatives(words):
    """Only short preference prompts, never indirect clauses or game commands."""
    words = re.sub(r"^(?:yo |bro |would (?:u|you) (?:pick|rather) |pick one |pick )", "", words)
    m = re.fullmatch(r"([a-z0-9 ]{1,26}) (?:or|vs) ([a-z0-9 ]{1,26}?)(?: bro| tho)?", words)
    if not m or any(len(side.split()) > 4 for side in m.groups()):
        return None
    if re.search(r"\b(?:you|u|ur|i|we|what|where|how|who|why|is|was|are|nah|not|they|he|she|it|youre|do|did|just|never|actually)\b", words):
        return None
    return tuple(sorted(m.groups()))


def mentions(line, phrase):
    return bool(re.search(r"\b"+re.escape(phrase)+r"\b", key(line)))


def recall(person, words, now):
    """Resolve the subject independently from the last few lines of text."""
    saved = person.get("choice")
    options = alternatives(words)
    if options:
        return person.get("choices", {}).get(options)
    if saved and now-saved[2] < 120:
        pair, pick, _ = saved
        if challenge(words) or short_followup(words) or any(mentions(words, side) for side in pair):
            return pick
    return None


def remember_choice(person, words, output, now):
    pair = alternatives(words)
    if pair:
        selected = [side for side in pair if mentions(output, side)]
        if len(selected)==1:
            picks = person.setdefault("choices", {})
            picks[pair] = selected[0]
            if len(picks)>24:
                picks.pop(next(iter(picks)))
            person["choice"] = (pair, selected[0], now)
    elif not (challenge(words) or short_followup(words) or recall(person,words,now)):
        person.pop("choice",None)


# Short exchanges adapted from the supplied A–E chats, never game evidence.
# Match the exchange type rather than treating a single similar line as truth.
EXCHANGES = (
    (r"checkpoint|jump|pixel|obby|platform",
     ("i fell twice already", "skill issue", "i fell too", "karma")),
    (r"camping|rescue|pod|last pc",
     ("it's called stealth", "it's called being scared", "it worked", "fair enough")),
    (r"messi|ronaldo|ucl|goals|assists",
     ("goals win games bro", "yeah and who creates them?", "ucl has the best teams", "true | the pressure's higher")),
    (r"vote|map|homestead|airport",
     ("vote Homestead pls", "ew no", "why", "we do this every round")),
    (r"fit|outfit|avatar|wearing",
     ("my avatar is peak", "you're wearing a traffic cone", "it's fashion", "it's a construction site")),
    (r"i lost|we lost|i won|rematch|run it back|yall are cooked",
     ("a win is a win", "run it back", "bet", "same map?")),
    (r"ping|lag|wifi|desync",
     ("your wifi hit me across the map", "that looked late | you still ran into a dead end though")),
    (r"leaving|gtg|brb|gotta go",
     ("wait my mom's calling", "you gotta go?", "yeah brb", "aight")),
)


def scene(person, words, now, mood):
    """Track the setup of a joke, a setback and a later payoff per speaker."""
    prior, expiry = person.get("scene", ("", 0))
    if now >= expiry:
        prior = ""
    if mood=="hurt":
        person["scene"]=("rough",now+90)
        return None
    if mood in ("rude","repair","reported"):
        return None
    if re.fullmatch(r"(?:bro |ok |nah |yo )?(?:watch this|watch me|first try easy|lemme show you|lemme show u)(?: bro| lol)?",words):
        person["scene"]=("show",now+35)
        return "aight let's see" if prior!="rough" else "take your time"
    if re.fullmatch(r"(?:brb|be right back|gotta go|gtg)(?: bro| guys)?",words):
        person["scene"]=("away",now+240)
        return "aight catch you later"
    if prior=="away" and re.fullmatch(r"(?:im |i am )?back(?: now)?",words):
        person.pop("scene",None)
        return "wb"
    if re.fullmatch(r"(?:bro |nah |welp |lol )?i (?:just )?(?:fell|missed|lost|died|got caught)(?: again| twice| by a pixel| lol| bro)*", words):
        rough = prior=="rough" or "again" in words or prior=="miss"
        person["scene"]=("rough" if rough else "miss",now+55)
        if rough:
            return "take a sec | no rush" if prior=="rough" else "same spot?"
        if prior=="show":
            return "wait | that was the whole show?"
        if "pixel" in words:
            return "a pixel? | you measured it?"
        return None
    if prior in ("rough","miss","show") and re.fullmatch(
            r"(?:(?:yo|yes+|finally|bro|i|just|actually) )*(?:made it|got it|did it|won|escaped|clutched)(?: finally| lol)?",words):
        person.pop("scene",None)
        return "there you go" if prior=="rough" else "wait | you actually did it"
    if not short_followup(words) and re.search(r"\b(?:where|what|which|would|who|pick|or|favorite|fav)\b", words):
        person.pop("scene",None)
    return None
