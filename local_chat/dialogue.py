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


def read_notes():
    """Use the existing offline notes as data only. Never run game code."""
    base=Path(__file__).resolve().parent
    script=base/"v5.lua"
    if not script.is_file():
        # Offline Dialogue 5 uses the matching legacy data, outside the live package.
        script=base.parent/"v5org"
    if not script.is_file():
        return {}
    # Only read the tiny literal topic table, in either development or ZIP layout.
    with script.open(encoding="utf8",errors="replace") as stream:
        for line in stream:
            if line.startswith("CB.notes = {"):
                break
        notes={}
        for line in stream:
            if line.startswith("}"):
                break
            match=re.fullmatch(r'    \["([^"]+)"\]=\{"([^"]+)","([^"]+)"\},',line.rstrip())
            if match and not RISK.search(line):
                notes[match[1]]=match.groups()[1:]
    return notes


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
    if prior and t in ("where is it", "where is that", "where exactly is that", "where is that exactly", "what country is that", "which country", "where exactly", "what country is it in"):
        if memory.get("capital_ref") or "country" in t:
            return PLACES[prior][0]
        return REGIONS.get(prior, PLACES[prior][2])
    if not (capital or location):
        return None
    memory["capital_ref"]=bool(capital)
    phrase = (capital or location)[1] or ""
    code = COUNTRIES.get(phrase) or COUNTRIES.get(phrase.removeprefix("the "))
    if capital and not phrase:
        code = prior
    if capital and code:
        memory["country"] = code
        return SEATS.get(code, PLACES[code][1] or "no capital listed")
    if location and (code or phrase in CAPITALS) and t.startswith("what continent"):
        code=code or CAPITALS[phrase]
        memory["country"]=code
        return REGIONS[code] if code in ("RU","TR") else PLACES[code][2]
    if location and code:
        memory["country"] = code
        return REGIONS.get(code, PLACES[code][2])
    if location and phrase in CAPITALS and phrase!="it":
        code = CAPITALS[phrase]
        memory["country"] = code
        name = PLACES[code][0]
        return "in " + ("the " if code in ("US", "GB", "PH", "NL", "AE") else "") + name
    memory.pop("country",None)
    return None


# Each opinion has a short answer and concrete reasons. They are fictional
# tastes, not claims about a physical address, personal life or match history.
VIEWS = {
    "city": ("Tokyo", "late night ramen", "i'd take the trains over sitting in traffic", "i'd get lost in those record shops"),
    "anime": ("Haikyuu", "they made me care about the other team too", "even a single block feels like a match point", "Tsukishima's block against Ushijima"),
    "music": ("alt rock", "i like the drums a little too loud", "Paramore mostly", "try Hard Times by Paramore"),
    "movie": ("Coco", "that last song with his grandma got me", "the song means something totally different by the end", "the way she starts singing along"),
    "drink": ("boba", "i want a snack with my drink", "brown sugar with less ice", "the pearls are half the point"),
    "football": ("Ronaldo", "watch how he loses his marker before the pass", "that bicycle kick against Juventus", "he makes those runs look so easy"),
    "color": ("blue", "navy goes with almost everything", "red's too loud for me"),
    "game": ("Minecraft", "i like building stuff with friends", "you start with a house and end up building a whole town"),
    "map": ("Homestead", "i like chasing people around the barn", "there's more than one way to lose the beast"),
}
TITLES = ("FPS", "DNA", "ATP", "pH", "PC", "PCs", "Runner", "AI", "Earth", "Old Quarter", "Louvre", "Bernabeu", "UK", "Tokyo", "Karasuno", "Nekoma", "Kenma", "Haikyuu", "Tsukishima", "Ushijima", "Coco", "Remember Me", "Paramore", "Hard Times", "Messi",
          "Ronaldo", "Cristiano", "Juventus", "Moon", "Sun", "After Laughter", "Riot", "Sporting CP", "Sporting", "United", "CR7", "World Cup", "Misery Business", "Neymar", "Croatia", "Barcelona", "Seine", "Cebu", "Visayas", "La Paz", "The Hague",
          "Tango", "Roblox", "Minecraft", "Valorant", "Fortnite", "Homestead", "UCL", "PC", "FTF", "NBA", "PCs",
          "Flee the Facility", "Rocket League", "Naruto", "Rock Lee", "Lee", "Gaara", "Frieren", "One Piece", "Attack on Titan", "Death Note", "Shippuden", "Luffy", "Goku", "Dragon Ball", "Shoto", "Spotify", "Madrid", "Real Madrid", "Barca", "Barça", "Bachira", "Blue Lock", "Jujutsu Kaisen", "Gojo", "Eren", "Levi", "Hinata", "Kageyama", "Bokuto", "Demon Slayer", "Bleach", "FIFA")
# Avoid capitalizing common English words such as 'nice' or 'reading'.
CANON = {s.lower(): s for s in [*(x for row in PLACES.values() for x in row if x), *TITLES]}
PROPER = re.compile(r"\b(?:" + "|".join(map(re.escape, sorted(CANON, key=len, reverse=True))) + r")\b", re.I)
RISK = re.compile(r"(?:https?[:/]|www\.|@|[\w-]+\.(?:com|net|org|gg|io|me|xyz|co|app|dev)\b|"
                  r"\b(?:discord|snapchat|instagram|tiktok|whatsapp|telegram|facebook|youtube|twitter|wechat|"
                  r"my address|my number|text me at|call me at|my email|my school is|"
                  r"fuck\w*|shit\w*|bitch\w*|asshole\w*|dickhead\w*|cunt\w*|kys|stfu)\b|(?:\d[\s().+-]*){7})", re.I)


NOTES=read_notes()
NOTES.update({
    "latency": ("it's the delay between sending something and getting a response", "high ping can make a hit show up late"),
    "ping": ("it's the time a message takes to reach the server and come back", "lower ping usually means faster feedback"),
    "fps": ("frames per second | how often the picture updates", "low fps looks choppy even if your ping is fine"),
    "gravity": ("it's what pulls masses toward each other", "it's why the Moon stays in orbit"),
    "light year": ("the distance light travels in one year", "light from four light years away takes four years to arrive"),
    "photosynthesis": ("plants use light to turn water and carbon dioxide into sugars", "they also release oxygen"),
    "solar eclipse": ("the Moon blocks our view of the Sun", "it has to pass between Earth and the Sun"),
    "lunar eclipse": ("the Moon moves through Earth's shadow", "sunlight through our atmosphere can make it look red"),
    "tides": ("the Moon's gravity is the main reason oceans have tides", "the Sun affects them too"),
    "plate tectonics": ("Earth's outer shell is split into slowly moving plates", "when they slip past each other you can get earthquakes"),
    "inflation": ("prices rise overall so the same money buys less", "one expensive item alone doesn't mean inflation"),
    "opportunity cost": ("it's the best thing you give up by choosing something else", "chasing one player means giving up time to check the PCs"),
    "confirmation bias": ("you notice evidence you agree with and overlook the rest", "like calling a map cursed and only remembering the losses"),
    "straw man": ("arguing against a weaker version of what someone said", "liking Ronaldo doesn't mean i think Messi is bad"),
    "correlation": ("two things tend to change together", "it doesn't prove one caused the other"),
    "probability": ("how likely something is to happen", "two heads in a row is one chance in four with a fair coin"),
    "offside": ("being ahead of the ball and second last opponent isn't enough on its own", "you also have to get involved in the play"),
    "hat trick": ("three goals by one player in a match", "they don't have to be consecutive"),
    "extra time": ("extra play to break a tie in some knockout games", "stoppage time is different | that covers time lost during play"),
    "metaphor": ("describing something as something else", "saying the lobby is a ghost town"),
    "sarcasm": ("saying something you don't really mean to make a point", "like saying nice aim after i hit the wall"),
    "machine learning": ("software learns patterns from examples", "like recognizing what a message means even with a typo"),
    "overfitting": ("a model learns the practice questions too well and struggles with new ones", "that's why you test on different examples"),
    "the greenhouse effect": ("gases in the atmosphere slow the loss of heat to space", "more carbon dioxide strengthens that effect"),
    "rainbow": ("light bends and reflects inside water droplets", "different colors bend by different amounts"),
    # Short explanations and one concrete follow-up. Keep the game-specific
    # examples separate from any assertion about the state of the live match.
    "dna": ("it stores genetic instructions in living things", "the letters stand for deoxyribonucleic acid"),
    "cell": ("the basic living unit of an organism", "a red blood cell carries oxygen around your body"),
    "genes": ("sections of DNA that help make a working product like a protein", "some help determine the color of your eyes"),
    "mitochondria": ("parts of cells that turn energy from food into ATP", "your muscles use ATP to contract"),
    "osmosis": ("water moving across a selective membrane toward the more concentrated side", "it's why a raisin swells up in water"),
    "respiration": ("cells release energy from nutrients to make ATP", "plants do it too even at night"),
    "ecosystem": ("living things and their surroundings interacting", "even a small pond has one"),
    "food chain": ("it shows how energy passes from one organism to another", "grass feeds rabbits and rabbits feed foxes"),
    "natural selection": ("inherited traits can spread if they help organisms leave more offspring", "better camouflage can help a moth avoid birds"),
    "biodiversity": ("the variety of living things in an area", "a reef has everything from tiny algae to sharks"),
    "atom": ("the smallest unit of an element that keeps its chemical identity", "its nucleus is tiny compared to the whole atom"),
    "molecule": ("a group of atoms bonded together as one unit", "water has two hydrogen atoms and one oxygen atom"),
    "element": ("a substance made of one kind of atom", "gold and oxygen are both elements"),
    "isotopes": ("atoms of the same element with different numbers of neutrons", "they have the same number of protons"),
    "ion": ("an atom or group of atoms with a net electric charge", "losing an electron makes a neutral atom positive"),
    "chemical reaction": ("atoms get rearranged into new substances", "iron turning into rust is one"),
    "ph": ("a scale for how acidic or basic a solution is", "lemon juice has a lower pH than water"),
    "catalyst": ("it speeds up a reaction without being used up overall", "it offers a path that takes less energy to start"),
    "periodic table": ("it orders elements by their number of protons", "elements in one column often behave alike"),
    "evaporation": ("liquid turns into gas at the surface", "a puddle can dry up without ever boiling"),
    "density": ("mass divided by volume", "ice floats because it's less dense than liquid water"),
    "inertia": ("things keep moving at the same velocity unless a net force acts", "you feel it when a bus stops and you lean forward"),
    "momentum": ("mass times velocity", "at the same speed a truck has more momentum than a bike"),
    "velocity": ("speed with a direction", "turning a corner changes your velocity even at the same speed"),
    "acceleration": ("how quickly velocity changes", "slowing down counts too"),
    "friction": ("it resists sliding between surfaces", "you need it to push off when you sprint"),
    "kinetic energy": ("energy something has because it's moving", "double the speed and you get four times the energy for the same mass"),
    "potential energy": ("stored energy due to position or arrangement", "stretching a spring stores energy"),
    "electric current": ("how much electric charge flows past a point per second", "it's measured in amps"),
    "voltage": ("the difference in electric potential between two points", "a volt is one joule per coulomb"),
    "refraction": ("light can change direction when it enters another material", "that's why a straw looks bent in water"),
    "sound": ("a vibration that travels through matter", "there's no sound in a vacuum"),
    "blue sky": ("air scatters blue light more than red light", "at sunset light travels through more air so more blue scatters away"),
    "algebra": ("using symbols to describe relationships between numbers", "if twice a number is ten then the number is five"),
    "prime numbers": ("whole numbers above one with exactly two positive factors", "two is the only even prime"),
    "pythagorean theorem": ("in a right triangle the squared legs add up to the squared hypotenuse", "legs of three and four give a hypotenuse of five"),
    "pi": ("a circle's circumference divided by its diameter", "it stays the same for every circle"),
    "derivative": ("how fast a function changes at a point", "the derivative of position over time is velocity"),
    "integral": ("a way to add up tiny contributions", "integrating speed over time gives distance traveled"),
    "fraction": ("one number divided by another nonzero number", "three slices out of eight is three eighths"),
    "percentage": ("a share measured out of a hundred", "twenty five percent is a quarter"),
    "mean": ("add the values and divide by how many there are", "one huge score can pull the mean way up"),
    "median": ("the middle value once you sort the numbers", "with an even count take the mean of the middle two"),
    "mode": ("the most common value in a set", "you can have more than one mode"),
    "standard deviation": ("a measure of how spread out values are around the mean", "if every score is the same it's zero"),
    "compound interest": ("you earn interest on earlier interest too", "the amount you earn can grow even if the rate stays the same"),
    "budget": ("a plan for what comes in and what you spend", "i'd set aside the essentials first"),
    "active recall": ("try answering from memory before checking your notes", "close the book and explain it in your own words"),
    "spaced repetition": ("review things again after increasing gaps", "try tomorrow then a few days later then next week"),
    "procrastination": ("putting off a task even when the delay could hurt you", "try opening the assignment and doing just the first question"),
    "burnout": ("long periods of stress can leave you exhausted and detached", "even things you usually enjoy can start to feel like work"),
    "empathy": ("understanding how something feels from someone else's side", "ask what happened before deciding someone threw the round"),
    "fallacy": ("a flaw in how an argument is put together", "everyone agreeing doesn't prove a claim"),
    "opinion": ("a personal judgment or preference", "i'd pick Ronaldo | you can pick someone else"),
    "lag": ("the game responds later than you expect", "if everyone freezes but your camera moves it might be the connection"),
    "cooldown": ("the wait before you can use a skill again", "use Runner too early and you might need it around the next corner"),
    "hitbox": ("the region a game uses to check if something was hit", "it doesn't always line up perfectly with the model"),
    "kiting": ("keeping someone chasing you while staying out of reach", "a long chase buys your team time to hack"),
    "camping": ("staying in one spot to guard it or wait for someone", "if the beast won't leave a pod the others can work on PCs"),
    "mass vs weight": ("mass measures inertia | weight is the pull of gravity on that mass", "your mass stays the same on the Moon but you weigh less"),
    "speed vs velocity": ("speed says how fast | velocity includes direction", "you can keep the same speed while turning and still change velocity"),
    "mean vs median": ("the mean averages all the values | the median takes the middle after sorting", "one extreme score can move the mean a lot more than the median"),
    "atom vs molecule": ("an atom is one unit of an element | a molecule has atoms bonded together", "a water molecule contains three atoms"),
    "heat vs temperature": ("heat is energy transferred because of a temperature difference", "two cups of water can have the same temperature but different amounts of thermal energy"),
    "ping vs fps": ("ping measures network delay | FPS measures how often the screen updates", "your camera can move smoothly while everyone else freezes"),
    "water cycle": ("water moves between the ground and the atmosphere", "water evaporates then condenses into clouds and falls as rain or snow"),
    "clutch": ("pulling off a play when the pressure is on", "like getting the last save and both escaping"),
    "free round": ("the beast lets survivors finish and escape", "ask first before assuming it's free"),
    "runner": ("a short speed boost for the beast", "use it on a clear stretch since you can't jump during it"),
    "skill check": ("a timing prompt while you hack", "a miss can give away which PC you're on"),
})



ALIASES={
    "gene":"genes","mitochondrion":"mitochondria","cellular respiration":"respiration",
    "natural selection in biology":"natural selection","electricity current":"electric current",
    "average":"mean","arithmetic mean":"mean","percent":"percentage","pythagoras theorem":"pythagorean theorem",
    "maths":"studying mathematics","arithmetic average":"mean",
    "the runner perk":"runner","runner perk":"runner","lag in games":"lag","hit boxes":"hitbox",
    "active recall method":"active recall","spaced practice":"spaced repetition",
}

def lookup(words):
    w=re.sub(r"^(?:(?:yo|bro|hey|wait|so|ok|and|tango|btw) )+","",words)
    w=re.sub(r"(?: please| pls| again| in simple terms| simply| in simple words| for me| like im five| in ftf)+$","",w)
    contrast=re.fullmatch(r"(?:what(?:s| is) the difference between )?([a-z ]+?) (?:vs|versus|and) ([a-z ]+)",w)
    if contrast and ("difference between" in w or " vs " in w or " versus " in w):
        for a,b in (contrast.groups(),contrast.groups()[::-1]):
            if a+" vs "+b in NOTES:
                return a+" vs "+b
    if w in ("why is the sky blue","why does the sky look blue","why is sky blue"):
        return "blue sky"
    query=re.fullmatch(r"(?:(?:can|could|would) (?:u|you) )?(?:explain|define|tell me about|what is|what are|whats|how does|how do|what about|how about|do (?:u|you) know what) (?:an? )?(.+?)(?: works?| is| does)?",w)
    if not query:
        query=re.fullmatch(r"(?:what does |whats )?(.+?) (?:mean|means|meaning|do)",w)
    if not query:
        return None
    topic=query[1]
    for term in (topic,topic+"s","the "+topic,topic.removeprefix("the "),topic.removesuffix("s")):
        name=ALIASES.get(term,term)
        if name in NOTES:
            return name
    return None


def style(line, original):
    """Apply case and punctuation only after checking the unmodified text."""
    if RISK.search(line) or re.search(r"(?:^|[\s,])(?:\[?skip\]?|<skip>)\s*[.!?]*$", line, re.I):
        return ""
    line = line.strip().lower().replace("’", "'")
    contractions = {"im":"i'm","youre":"you're","ive":"i've","youve":"you've","theyre":"they're","thats":"that's",
                    "whats":"what's","whos":"who's","wheres":"where's","isnt":"isn't","wasnt":"wasn't","dont":"don't",
                    "arent":"aren't","wouldnt":"wouldn't","couldnt":"couldn't","shouldnt":"shouldn't","doesnt":"doesn't",
                    "havent":"haven't","didnt":"didn't","cant":"can't","wont":"won't","theres":"there's"}
    line=re.sub(r"\b[a-z]+\b",lambda m:contractions.get(m[0],m[0]),line)
    line=re.sub(r"^lets ", "let's ", line)
    line=re.sub(r"^id (pick|rather|choose|say|take|go|love|prefer|want|be)\b",r"i'd \1",line)
    question = line.endswith("?")
    line = re.sub(r"(?<![a-z])'|'(?![a-z])", "", line)
    line = " ".join(re.sub(r"[^\w\s']|_", " ", line).split())
    if not line or line=="skip":
        return ""
    if re.match(r"^(?:what(?:'s)?|where(?:'s)?|when(?:'s)?|which|whose|who(?:'s)?|how|why) (?:do|did|is|was|are|were|would|should|can|could|have|has|does|made|happened|about|come|else)\b|^(?:do|did|are|can|could|would|have|will) (?:you|we|u)\b",line):
        question=True
    if question and not re.match(r"^(?:i(?:'m|'ve|'d|'ll)? |we (?:are|can|will) |that's |it's |my |yeah |thanks |got it$)", line):
        line += "?"
    # Preserve a proper name even when the player shouts.
    shout = original.isupper() and sum(c.isalpha() for c in original) >= 3
    if shout:
        line = line.upper()
    return PROPER.sub(lambda m: CANON[m[0].lower()], line)


def resolve_view(t):
    t=re.sub(r"\bu\b","you",t)
    # Never confuse a request about the speaker or a third party with our taste.
    if re.search(r"\b(?:my|his|her|their|he|she|they|we|our|me and|(?:do|did|would|should|am|can|could) i|i (?:like|love|picked|prefer|said)|who made|came out|released|written|real life|irl|actually live|right now)\b",t):
        return None
    if re.search(r"\bwhat would you listen to\b",t):
        return "music"
    if re.search(r"\b(?:what|who|which) (?:music |band |song )?(?:do )?you (?:normally |usually )?listen to|\b(?:favou?rite|fav) song\b", t):
        return "music"
    if re.fullmatch(r"(?:(?:whats|what is|tell me) )?(?:(?:your|ur) )?(?:favou?rite|fav) (?:video )?game(?: of all time)?",t):
        return "game"
    if re.search(r"\b(?:favou?rite|fav|best|what|which) (?:ftf )?map\b",t) and not re.search(r"\b(?:where|is this|are we|is it|has|sided|most|vote|voting|next|left|for)\b",t) and ("fav" in t or "best" in t or "like" in t):
        return "map"
    if re.fullmatch(r"(?:(?:whats|what is|tell me) )?(?:(?:your|ur) )?(?:favou?rite|fav) colou?r",t):
        return "color"
    if re.search(r"\b(?:live|move|stay|travel|visit|go) (?:in |to )?(?:[a-z]+ ){1,4}or ",t):
        return None
    if re.search(r"\b(?:live|move|stay|travel|visit|go) (?:anywhere|(?:in|to) (?:any|another) (?:city|country))\b|"
                 r"\banywhere (?:to |you could |u could )?(?:live|move|visit|go)\b|"
                 r"\bwhere (?:would|could|wanna) .*?\b(?:live|move|visit|travel)\b|"
                 r"\b(?:dream city|favou?rite city|city would you live in)\b", t):
        return "city"
    if re.fullmatch(r"(?:(?:bro|pick|choose|would you rather have|which do you prefer|which one|do you prefer) )?(?:coffee or (?:boba|bubble tea)|(?:boba|bubble tea) or coffee)(?: tho| bro)?", t):
        return "drink"
    if re.search(r"\b(?:fav|favorite|favourite|best|top|what|which|last|name a|recommend|whats)\b", t):
        for kind, pattern in (("anime", "anime"), ("music", "music|genre|bands?"), ("movie", "movie|film")):
            if re.search(r"\b(?:" + pattern + r")\b", t) and not re.search(
                    r"\b(?:came out|released|directed|made by|wrote|created|won|grossed|in the world|means|my|history|industry|about|soundtrack of)\b", t):
                if re.search(r"\b(?:fav|favorite|favourite|best|top|hit|like|into|love|recommend|your|last|pick|ur)\b", t):
                    return kind
    return None


def challenge(t):
    return bool(re.search(r"\b(?:pick a side|which one is it|(?:what|which|which one) did (?:u|you) pick|why (?:did )?(?:u|you) (?:pick|choose|change)|"
                          r"switched up|switching up|you switched|changed (?:ur|your) mind|no real reason|"
                          r"doesnt (?:even )?match|contradict|earlier you said|just talking|believe that|"
                          r"what (?:u|you) said earlier|are (?:you|u) sure|stand by that|just tell me where)\b", t))


def focus(memory, now):
    view = memory.get("view")
    return view[0] if view and now - view[1] < 120 else None


def related(t,kind):
    if not kind:
        return False
    if challenge(t) or short_followup(t) or mentions(t,key(VIEWS[kind][0])):
        return True
    return bool(re.search(r"\b(?:"+{
        "anime":r"anime|teams?|characters?|block|players?|volleyball|recommend it|watch it|kenma|nekoma|tsukishima|karasuno|ushijima|who (?:do )?(?:u|you) like",
        "movie":r"movie|film|song|grandma|scene|ending|part|remember me",
        "music":r"music|rock|band|song|paramore|genre|album|drums|listen|when ur mad|when youre mad|when you are mad",
        "drink":r"drink|flavou?r|coffee|tea|ice|sugar|pearls|milk",
        "city":r"city|japan|country|trains|ramen|move there|live there|there|desert|oasis",
        "football":r"messi|ronaldo|cr7|football|goat|world cup|him|he|club|tap in|united|what year|switch|switched|soccer|and yours|who did i pick|mine|goals?|headers?|passing|knockouts|ucl|assists?|finishing|trophies|better|barca|playmaking|finisher|in the air|striker|penalty|penalties|at the start|switched teams|overall",
        "color":r"colou?r|shade|navy|red",
        "map":r"map|barn|airport|prison|loop|chase",
        "game":r"game|minecraft|build|survival|creative|server|roblox",
    }[kind]+r")\b",t) or re.fullmatch(r"(?:(?:ok|so|but|nah|bro|wait) )*(?:which|what|why|who|where|how|like|name)(?: about| else| tho| one| kind| him| them| there| that| which| then| who| it| exactly| though| you| say| said| did| u| pick| again| like| liked| the| other| meant| reason| side| bro| lol| fr)*",t))


def commit(memory, words, lines, now):
    """Advance topic and subtopic only as far as the other player heard."""
    text = key(" ".join(lines))
    old=focus(memory,now)
    topic=lookup(words)
    if topic and key(NOTES[topic][0])==text:
        memory["note"]=(topic,now)
    else:
        memory.pop("note",None)
    kind = resolve_view(words)
    if not kind:
        if re.search(r"\b(?:messi|ronaldo|cr7|goat|footballer)\b",words):
            kind = "football"
        elif words in ("red or blue", "blue or red"):
            kind = "color"
        elif words in ("what about you","how about you","wbu","hbu","no i meant yours","i meant yours","yours","what about yours"):
            kind=memory.get("subject",(None,))[0]
    if kind not in VIEWS and memory.get("subject",("",0))[1]==now:
        kind=memory["subject"][0]
    if kind not in VIEWS and alternatives(words):
        kind=next((k for k,v in VIEWS.items() if key(v[0]) in alternatives(words) and mentions(text,key(v[0]))),None)
    if kind in VIEWS and (mentions(text,key(VIEWS[kind][0])) or (kind=="music" and "paramore" in text)):
        memory["view"]=(kind,now)
        memory["picks"][kind]=VIEWS[kind][0]
        memory.pop("detail",None)
    elif related(words,old):
        memory["view"]=(old,now)
        kind=old
    else:
        memory.pop("view",None)
        memory.pop("detail",None)
    if kind=="football" and "ronaldo" in text and re.search(r"\b(?:header|headers|striker|finisher|penalty|penalties|in the air)\b",words):
        memory["detail"]="finisher"
    if kind=="football" and "messi" in text and re.search(r"\b(?:passer|passing|playmaking|final pass|through ball)\b",words):
        memory["detail"]="passer"
    if kind=="drink":
        if "milk tea" in text and re.search(r"\b(?:no|without|ran out of) (?:the )?(?:pearls|boba)\b",words):
            memory["detail"]="plain"
        elif "brown sugar" in text and memory.get("detail")!="plain":
            memory["detail"]="flavor"
    if kind=="music" and "hard times" in text:
        memory["detail"]="song"
    if kind=="music" and ("misery business" in text or text=="riot"):
        memory["detail"]="riot"
    if kind=="anime":
        for name in ("tsukishima","kenma","nekoma"):
            if mentions(text,name):
                memory["detail"]=name
                break
    if memory.get("view") and (not memory.get("subject") or memory["subject"][1]!=now):
        memory["subject"]=(memory["view"][0],now)
        memory["last_owner"]="bot"


def short_followup(t):
    return bool(re.fullmatch(r"(?:ok |but |nah |bro |so |wait )*(?:why|why (?:do|would) (?:u|you) (?:think|say) (?:that|so)|how come|how so|why not|wdym|really|so what|what about you|what (?:makes|made) (?:u|you) (?:pick|say|choose) (?:that|it|that one)|"
                             r"which one|where|where exactly|just say it|give me a reason|name one|explain|prove it|"
                             r"why (?:do|did|would) (?:you|u) (?:like|choose|pick|want) (?:that|it|that one)|why that one|why there|why that|what kind|what song|which song|are you serious|you sure|what for)(?: tho| bro| lol| then| fr| though)*", t))


def grounded(words, person, now, recent, role):
    """Return None for open dialogue. Keep an unknown answer unknown."""
    t = re.sub(r"\b(?:u|ur|r|cuz|tmr|tmrw|rn|fav|wut)\b",
               lambda m: {"u":"you","ur":"your","r":"are","cuz":"because","tmr":"tomorrow",
                          "tmrw":"tomorrow","rn":"right now","fav":"favorite","wut":"what"}[m[0]], words)
    t = re.sub(r"^(?:yo |bro |hey |wait |so )+", "", t).strip()
    def fresh(*choices):
        used = {key(old) for old in recent}
        return next((c for c in choices if any(key(bit) not in used for bit in c.split("|"))), "[skip]")

    if re.search(r"\b(?:called me|said i was|said im|told me im|keeps calling me) (?:an? )?(?:trash|idiot|stupid|useless|loser|noob|bad|selfish|mean|rude|annoying|toxic)\b",t):
        return fresh("that's rough | what happened?", "you don't owe them a reaction")
    if re.fullmatch(r"(?:you |youre |your )?(?:are )?(?:wrong|so wrong|so off|way off|not even close)(?: bro| lol)?", t):
        return fresh("which part?", "what am i missing?")
    if RISK.search(words) or re.search(r"\b(?:your|my|send|drop|give me) (?:phone|number|address|email|socials|insta|snap)\b", t):
        return "let's keep it in game"
    if re.fullmatch(r"(?:(?:what|where)(?:s| is) )?(?:your |the )?(?:best|favorite) hiding (?:spot|place)(?: on this map)?",t):
        return fresh("nice try | i'm not giving that away","somewhere with a window nearby")
    if re.fullmatch(r"(?:are )?you (?:actually |really )?(?:a real person|real|human|a human)(?: bro| fr)?",t):
        return "nah i'm Tango and i use ai"
    if re.fullmatch(r"(?:what|which) (?:anime|show|series) (?:is|was) [a-z]+ from",t):
        series={"goku":"Dragon Ball","vegeta":"Dragon Ball","luffy":"One Piece","naruto":"Naruto","sasuke":"Naruto",
                "tsukishima":"Haikyuu","kenma":"Haikyuu","kageyama":"Haikyuu","gojo":"Jujutsu Kaisen","levi":"Attack on Titan"}
        if t.split()[-2] in series:
            return series[t.split()[-2]]
    if re.fullmatch(r"(?:why|how come) (?:do|does) (?:cats|a cat) purr",t):
        return "usually when they're relaxed | sometimes when they're stressed too"
    if re.fullmatch(r"(?:you good|you ok|you alright|are you good|how are you|how are you doing)(?: bro| today| rn)?",t):
        return fresh("yeah i'm good", "i'm alright | you?")
    if re.fullmatch(r"(?:how much|how often|how long) (?:do |have )?you (?:actually )?(?:play|played)(?: this| this game| ftf| roblox)?",t):
        return "i don't keep track"
    if re.fullmatch(r"(?:wyd|what (?:are )?you doing|what you up to)(?: bro| right now)?", t):
        return {"lobby":"waiting for the next round", "beast":"looking for survivors", "survivor":"trying to get out"}[role]
    if re.search(r"\b(?:weather|raining|snowing|temperature)\b", t) and re.search(r"\b(?:there|outside|like|today|right now|where you|over|is it)\b", t):
        return fresh("no clue | i can't check live weather", "i can't see the forecast")
    if re.search(r"\b(?:you got|you have|you go to|you in|you have to go to|got) (?:a |any )?(?:school|class|classes|homework)\b", t) or t=="what about school":
        return fresh("nah no school for me", "i don't go to school")
    if re.fullmatch(r"why (?:are )?you (?:still )?(?:up|awake)(?: (?:so |this )?late| right now| bro)?", t):
        return "no bedtime here | what's keeping you up?"
    if re.fullmatch(r"(?:where (?:do )?you live|where are you from|where do you go to school)(?: irl| bro)?", t):
        return "i don't live anywhere irl"
    if re.search(r"\b(?:you|ever) .*(?:rage quit|ragequit)\b", t) and not re.search(r"\b(?:why did|made|making|when)\b", t):
        return "nah | i'd be asking for a rematch"
    if re.fullmatch(r"(?:(?:are|do) )?you (?:into|watch|like) anime(?: or nah| or not| too)?", t):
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
    if re.fullmatch(r"(?:(?:nah|bro|lol) )?(?:my bad|mb|sorry|i was joking|im joking|just kidding|jk)(?: bro| lol)?", t):
        return fresh("we're good", "all good")
    if t in ("how do i stop procrastinating","how can i stop procrastinating"):
        return "give it five minutes | just do the first question"
    if t in ("how do i study for a test","how should i study","how do i revise","how can i remember what i study"):
        return "close your notes and quiz yourself | review what you missed tomorrow"
    if t=="what does dna stand for":
        return "deoxyribonucleic acid"
    if t=="what does fps stand for":
        return "frames per second"
    if t in ("what does pc stand for","what does pc mean in ftf"):
        return "personal computer"
    subject=lookup(t)
    if subject:
        return NOTES[subject][0]
    note=person.get("note")
    if note and now-note[1]<60 and t in ("why","why tho","give an example","any examples","can you give an example","example pls","tell me more","go on","what else","example","give me an example","like what","can you give me an example","how so"):
        return fresh(NOTES[note[0]][1])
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
    if last=="anime" and re.search(r"\b(?:hate|dont like|not into|dont care (?:for|about)) (?:sports|volleyball)\b",t) and re.search(r"\b(?:still|even if|watch|recommend)\b",t):
        return "yeah | the rivalries are half the fun"
    if last=="anime" and person.get("detail") in ("kenma","tsukishima"):
        which=person["detail"]
        if re.fullmatch(r"(?:why|how come|why him|why that guy|why "+which+r")(?: tho| bro| then)?",t):
            if which=="tsukishima":
                return fresh("he acts like he doesn't care | then he gets that one block and loses it","he reads the hitter so well")
            return fresh("he wins points by getting in your head","he's already thinking two plays ahead")
        if re.fullmatch(r"(?:which|what) team(?: is he on| does he play for)?",t):
            return "Karasuno" if which=="tsukishima" else "Nekoma"
    if last=="music" and person.get("detail")=="song":
        if re.fullmatch(r"(?:why|why (?:this|that) song|why (?:that|this) one|how come)(?: tho)?",t):
            return fresh("it sounds so upbeat until you hear the lyrics","that bassline gets stuck in my head")
        if t in ("which one","which song","what song","what was it called"):
            return "Hard Times"
    if last=="music" and t in ("what band","which band","who sings it","whos it by","who by"):
        return "Paramore"
    if last=="drink" and person.get("detail") in ("plain","flavor") and re.fullmatch(r"(?:(?:ok|but|so|then) )*(?:why|how come|why that one|why tho|why though|why then)(?: bro| lol)?",t):
        return fresh("i still like the tea itself","brown sugar's good on its own") if person["detail"]=="plain" else fresh("more ice just waters it down","i like the caramel taste")
    if last=="drink" and t in ("what about the other one","what about coffee","why not coffee"):
        return "coffee's a bit too bitter for me"
    if last=="city" and t in ("what city","which city","name the city","what city was it"):
        return "Tokyo"
    if last=="city" and re.fullmatch(r"(?:(?:i said|i meant|but) )?(?:what|which|name the) country(?: is (?:that|it|tokyo) in| tho| bro)?",t):
        return "Japan"
    if last=="drink" and re.search(r"\b(?:no|without|ran out of) (?:the )?(?:pearls|boba)\b",t):
        return "then it's just milk tea | i'd still take it"
    if last and re.fullmatch(r"(?:what|which|which one) did (?:you|u) (?:say|pick|choose)(?: (?:you|u) liked| again| earlier)?",t):
        if last=="anime" and person.get("detail") in ("kenma","tsukishima"):
            return person["detail"]
        return VIEWS[last][0]
    if last=="anime" and re.fullmatch(r"(?:name one|which team|what team|who|like who|give me an example)(?: then| bro)?",t):
        return fresh("Nekoma | i wanted Kenma to win too","Nekoma for sure")
    if last=="anime" and re.search(r"\b(?:favorite character|who (?:do )?you like|who is your favorite)\b",t):
        return "Tsukishima | his block against Ushijima was so good"
    if re.fullmatch(r"(?:(?:do you|you) (?:actually )?live (?:there|in tokyo)|is that where you (?:actually )?live)(?: right now)?",t) and (last=="city" or "in tokyo" in t and "city" in person["picks"]):
        return "nah | that's where i'd go"
    if last=="drink" and re.fullmatch(r"(?:which|what) (?:one|kind|flavo[u]?r)(?: tho)?",t):
        return "brown sugar milk tea with less ice"
    if last=="movie" and re.fullmatch(r"(?:what|which) (?:part|scene|song)(?: tho)?",t):
        return "when he sings Remember Me to his grandma"
    if last and (short_followup(t) or challenge(t)):
        if re.search(r"\b(?:pick|choose) [a-z]+ (?:over|instead of) ",t) or re.search(r"\bwhy (?:did )?you (?:pick|choose) (?!(?:that|it|this|"+key(VIEWS[last][0])+r")\b)",t):
            return None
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
    words = re.sub(r"^(?:yo |bro |would (?:u|you) (?:pick|rather|visit) |do (?:you|u) prefer |pick one |choose |pick )+", "", words)
    words=re.sub(r"^(?:have|watch|play|visit|move to|live in|go to|eat|drink) ","",words)
    words = re.sub(r"\b(?:cr7|cristiano ronaldo|cristiano)\b","ronaldo",words)
    words = words.replace("lionel messi","messi")
    m = re.fullmatch(r"([a-z0-9 ]{1,26}) (?:or|vs) ([a-z0-9 ]{1,26}?)(?: bro| tho)?", words)
    if not m or any(len(side.split()) > 4 for side in m.groups()):
        return None
    if re.search(r"\b(?:you|u|ur|i|we|what|where|how|who|why|is|was|are|nah|not|they|he|she|it|youre|do|did|just|never|actually|hit|capture|help|chase|follow|kick|stop|my|their|his|her|me|him|them|yes|no)\b", words):
        return None
    if m[1]==m[2] or " or " in m[2]:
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
        if challenge(words) or short_followup(words) or "the other one" in words or any(mentions(words, side) for side in pair):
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
     ("goals win games bro", "exactly | that's why i like Ronaldo", "ucl has the best teams", "true | the pressure's higher")),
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
