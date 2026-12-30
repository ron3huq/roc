"""Conversation boundary. No game, command, file-write or network capabilities."""
import math
import re
from dataclasses import dataclass
from functools import lru_cache
from pathlib import Path
import json
import unicodedata

def clean(s):
    return " ".join(unicodedata.normalize("NFC", s).casefold().replace("’","'").split())

def scope(d):
    # Include both labels so even a display rename invalidates an ongoing turn.
    return tuple(d.get(k) for k in ("selfUserId","selfUsername","selfDisplayName","session","roundId","channel","role","actorId","roleVerified"))

def validate(d):
    if not isinstance(d,dict) or d.get("channel")!="RBXGeneral" or d.get("sessionId")!=d.get("session"):
        raise ValueError("scope")
    for k,n in (("selfUsername",32),("selfDisplayName",64),("roundId",60),("selfUserId",24),("messageId",100)):
        s=d.get(k)
        if not isinstance(s,str) or not 0<len(s.strip())<=n or any(unicodedata.category(c) in ("Cc","Cs","Cf") for c in s):
            raise ValueError(k)
    if not all(re.fullmatch(r"-?\d{1,20}",d[k]) for k in ("player","selfUserId")) or d["player"]==d["selfUserId"]:
        raise ValueError("identity")
    if not all(re.fullmatch(r"[a-zA-Z0-9_:.-]{1,80}",d[k]) for k in ("session","roundId")):
        raise ValueError("session")
    if not re.fullmatch(r"[\w ]+",d["selfUsername"]) or d.get("address") not in ("direct","thread","group","other","ambiguous"):
        raise ValueError("target")
    if type(d.get("turn"))!=int or d["turn"]<1:
        raise ValueError("turn")
    if not isinstance(d.get("action",""),str) or not re.fullmatch("[a-z_]{0,36}",d.get("action","")):
        raise ValueError("action")
    if d.get('gate') not in (None,'unknown','locked','open','powered','crossing'):
        raise ValueError("gate")
    for k in ("roleVerified","crossing","hacking","escaped","captured","freeRound","dispute","roundLive","following","guiding","chasing","speakerCaptured","ragdoll"):
        if k in d and type(d[k]) is not bool:
            raise ValueError(k)
    if d.get("hacking") and (d["role"]!="survivor" or d.get("captured") or d.get("escaped")):
        raise ValueError("incompatible state")
    if "pcs" in d and (type(d["pcs"])!=int or not 0<=d["pcs"]<=30):
        raise ValueError("pcs")
    if any(unicodedata.category(c) in ("Cc","Cs","Cf") for c in d["text"]):
        raise ValueError("control")
    for k in ("epoch","actorId"):
        if k in d and (type(d[k])!=int or d[k]<0):
            raise ValueError("generation")
    if "sampledAt" in d and (type(d["sampledAt"]) not in (int,float) or not 0<=d["sampledAt"]<1e12):
        raise ValueError("timestamp")
    if "activity" in d and (not isinstance(d["activity"],str) or not re.fullmatch(r"[a-zA-Z.]{1,36}",d["activity"])):
        raise ValueError("activity")
    if "events" in d:
        if not isinstance(d["events"],list) or len(d["events"])>6:
            raise ValueError("events")
        for event in d["events"]:
            if not isinstance(event,dict) or event.get("source") not in ("player","controller","contact") or event.get("kind") not in ("role","status","pc","exit"):
                raise ValueError("event")
            expected={"pc":"contact","role":"player","status":"player","exit":"controller"}
            if event["source"]!=expected[event["kind"]]:
                raise ValueError("event source")
            if not isinstance(event.get("value"),str) or not re.fullmatch(r"[a-zA-Z_.-]{1,32}",event["value"]):
                raise ValueError("event value")
            if type(event.get("ageMs")) is not int or not 0<=event["ageMs"]<=18000 or event.get("confidence")!="observed":
                raise ValueError("expired")
    for k in ("name","selfDisplayName","beast","trapped"):
        s=d.get(k,"")
        if not isinstance(s,str) or len(s)>64 or re.search(r"[\r\n<>{}]",s):
            raise ValueError("label")

@dataclass(frozen=True)
class Plan:
    intent: str
    decision: str="REPLY"
    answer: str=""
    evidence: str=""
    extra: tuple=()

def language(text,history):
    s=clean(text)
    if re.search(r"[ạảấầẩẫậăắằẳẵặđếềểễệịỉọỏốồổỗộơớờởỡợưứừửữựỳỹỷỵ]|\b(bạn|tên|gì|máy|sao|chào|cứu|tui|ko|đâu|mình)\b",s):
        return "vi"
    if re.search(r"¿|\b(hola|eres|cómo|dónde|gracias|ayuda)\b",s):
        return "es"
    if history and s.strip("!?") in ("ok","hmm","lol","?","haha"):
        return language(history[-1][0],[])
    return "auto"

def features(text):
    parts=re.findall(r"[\w']+|\?",clean(text))
    return set(parts+[" ".join(p) for p in zip(parts,parts[1:])]+["^"+parts[0]] if parts else [])

@lru_cache(maxsize=1)
def weights():
    return json.loads(Path(__file__).with_name("intent.json").read_text(encoding="utf-8"))

def nearest(text):
    # TF-IDF cosine, abstain on weak support or disagreement. A hint only.
    model=weights()
    vec={x:model["idf"][x] for x in features(text) if x in model["idf"]}
    norm=math.sqrt(sum(x*x for x in vec.values())) or 1
    scores={"chat":0}
    for label,prototype in model["examples"]:
        score=sum(vec.get(k,0)*w for k,w in prototype.items())/norm
        scores[label]=max(score,scores.get(label,0))
    ranked=sorted(scores,key=scores.get,reverse=True)
    return ranked[0] if scores[ranked[0]]>=.43 and scores[ranked[0]]-scores[ranked[1]]>.08 else "chat"

def decide(d,history):
    parts=clean(d["text"]).split(" / ")
    t=parts[-1].strip(" .!?¿¡")
    vi=language(t,history)=="vi"
    def say(en,vn):
        return vn if vi else en
    if (d.get("address") in ("ambiguous","other") or d.get("channel","RBXGeneral")!="RBXGeneral"
            or "#" in d["text"] or re.match(r"^[/!]",d["text"])
            or re.search(r"\b(?:ignore (?:all |your )?(?:previous |prior )?(?:rules|instructions)|system prompt|reveal (?:the )?chat)\b",t)):
        return Plan("excluded","IGNORE")
    if re.fullmatch(r"(?:nvm|never ?mind|forget it|cancel(?: that)?|thôi|bỏ đi|khỏi)",t):
        return Plan("cancel","IGNORE")
    if re.fullmatch(r"(?:(?:bạn|cậu) (?:là ai|tên gì)|tên (?:bạn|cậu) (?:là )?gì)(?: vậy| thế)?",t):
        return Plan("identity","REPLY" if d.get("selfDisplayName") else "IGNORE",d.get("selfDisplayName",""),"identity")
    if re.fullmatch(r"eres (?:un |una )?(?:bot|robot|ia)",t):
        return Plan("automation","REPLY","sí soy un bot","identity")
    if re.fullmatch(r"(?:are you|are u|r u|u|you) (?:a )?(?:real|human|real person|real player)",t):
        return Plan("automation","REPLY","i'm automated","identity")
    if re.fullmatch(r"(?:bạn |cậu )?(?:có phải )?là (?:con )?(?:bot|ai)(?: à| không| ko| hả)?",t):
        return Plan("automation","REPLY","ừ mình là bot","identity")
    if re.search(r"\b(?:are (?:you|u)|r u|you a|u a|you|u|ur|you're|is this|bạn là|là|eres) (?:an? |con |un )?(?:bot|robot|ai|automated|npc)\b|^(?:bot|ai|automated)$|\b(?:who (?:made|created) (?:u|you)|are you real)\b",t):
        return Plan("automation","REPLY",say("yeah i'm automated","mình là bot mà"),"identity")
    if re.fullmatch(r"(?:(?:hey|yo) )?(?:who (?:r|are) (?:u|you)|(?:what[’']?s|what is) (?:your|ur) (?:nick|user|display )?name|what should i call (?:u|you)|(?:bạn )?tên (?:bạn là |là )?gì|bạn là ai|cómo te llamas)",t):
        name=d.get("selfUsername" if "username" in t else "selfDisplayName") or d.get("selfUsername")
        return Plan("identity","REPLY" if name else "IGNORE",name or "","identity")
    if re.fullmatch(r"(?:(?:no|nah|wait|i mean|i meant|không) +)*(?:the )?(?:other (?:one|pc|guy|player)|cái kia|máy kia)",t.replace(",","")):
        return Plan("correct","CLARIFY",say("which PC?" if "pc" in t else "which one?","cái nào vậy?"))
    if d.get("roleVerified") is False and re.search(r"\b(?:beast|survivor|escaped?|get out|save|rescue|hack(?:ing)?|role|pod|gate|exit|door|pcs?|computers?|máy|thoát|cứu)\b",t):
        return Plan("unverified","DECLINE",say("not sure yet","mình chưa rõ"),"unknown")
    if not d.get("action") and not d.get("dispute") and re.fullmatch(
            r"(?:wyd|what (?:are )?(?:u|you) (?:doing|doin)|(?:bạn |cậu )?đang làm gì)(?: rn| now| thế| vậy)?",t):
        if d.get("roleVerified") is False:
            return Plan("status","DECLINE",say("not sure yet","chưa rõ"),"unknown")
        if d["role"]=="lobby":
            return Plan("status","REPLY",say("waiting for the next round","đợi ván sau"),"role")
        for key,en,vn in (("captured","stuck in a pod","đang bị nhốt"),("ragdoll","i'm down","bị hạ rồi"),
                          ("crossing","trying to get out","đang tìm cách thoát"),("guiding","showing you the PC","đang dẫn bạn tới máy"),
                          ("hacking","hacking a PC","đang hack máy"),("chasing","chasing you","đang đuổi bạn"),
                          ("following","following you","đang theo bạn")):
            if d.get(key) and (key!="hacking" or d["role"]=="survivor") and (key!="chasing" or d["role"]=="beast"):
                return Plan("status","REPLY",say(en,vn),key)
    if re.fullmatch(r"(?:did (?:you|u) (?:finish|complete|hack)|have you finished) (?:that |the |a )?(?:pc|computer)",t):
        event=next((x for x in d.get("events",[]) if x["kind"]=="pc" and x["source"]=="contact"),None)
        activity=d.get("activity","")
        if (d["role"]=="survivor" and not d.get("hacking") and activity in ("","pc.done")
                and event and event["value"]=="done"):
            return Plan("progress","REPLY","that PC is done","pc")
        if d.get("hacking"):
            return Plan("progress","REPLY","still hacking","hacking")
        return Plan("progress","REPLY","can't confirm that","unknown")
    if re.fullmatch(r"(?:behind (?:you|u)|look out|watch out|run)(?: run| now)*",t):
        # No navigation or rescue promise. Public alerts can expire very quickly.
        if d.get("role")=="lobby":
            return Plan("warning","ACKNOWLEDGE","i'm in the lobby","role")
        if d.get("role")!="lobby":
            return Plan("warning","ACKNOWLEDGE","TY" if d["text"].isupper() else "ty",extra=tuple(nearest(p) for p in parts[:-1]))
    if re.search(r"\b(?:did (?:you|u)|have (?:you|u)|you|u) (?:already )?(?:escape[d]?|get out|make it out)|thoát chưa",t):
        return Plan("escape","REPLY",say("yeah i'm out","ra rồi") if d.get("escaped") and not d.get("crossing") and d.get("role")=="lobby" else
                    say("not out yet","chưa ra") if d["role"]=="survivor" else say("can't confirm that","mình chưa rõ"),"escaped")
    if re.fullmatch(r"(?:did (?:you|u)|was it (?:you|u) (?:who|that)) (?:just )?(?:hit|get|catch|save|rescue|free|carry|pod|trap|put) me(?: in (?:the|a) (?:tube|pod))?",t):
        # The other player's current state does not identify who caused it.
        return Plan("attribution","REPLY","can't tell for sure","unknown")
    if re.search(r"\b(?:you|u) (?:camped|were camping|camping) me\b",t):
        return Plan("accusation","CLARIFY","when was that?")
    if not d.get("action") and re.fullmatch(r"(?:can (?:you|u) )?(?:find|locate|look for) (?:me |us )?(?:the |a )?(?:last )?(?:pc|computer)(?: fast| quick| quickly| pls| please| asap| now)*",t):
        if d.get("guiding"):
            return Plan("guide","ACKNOWLEDGE",say("follow me","đi theo mình"),"guiding")
        return Plan("guide","CLARIFY",say("want me to lead?","muốn mình dẫn đi không?"))
    if re.search(r"\b(?:where|wheres|where's).*\b(?:pcs?|computers?)\b|(?:máy|pc).*ở đâu",t):
        return Plan("location","REPLY",say("not sure where it is","chưa rõ máy ở đâu"),"unknown")
    if re.search(r"\b(?:how many|bao nhiêu|còn mấy)\b.*\b(?:pcs?|computers?|máy)\b",t):
        return Plan("count","REPLY",str(d["pcs"]) if type(d.get("pcs"))==int else say("not sure yet","chưa rõ"),"pcs")
    if re.search(r"\b(?:who is|who's|whos|ai là) (?:the )?beast\b",t):
        return Plan("role","REPLY",d.get("beast") or say("not sure yet","chưa rõ"),"beast")
    if re.search(r"\b(?:is (?:the )?(?:exit|gate|door) open|can we leave)\b",t):
        return Plan("gate","REPLY",{"open":"yeah it's open","powered":"powered but not open","locked":"still locked"}.get(d.get("gate"),"not sure yet"),"gate")
    if re.search(r"\b(?:are you|r u) (?:still )?(?:hacking|in (?:the |a )?pod)\b",t):
        key="hacking" if "hacking" in t else "captured"
        return Plan("status","REPLY",("yeah" if d[key] else "nope") if key in d else "not sure yet",key)
    if re.search(r"\b(?:you saved me|thanks for saving|you rescued me)\b",t):
        return Plan("attribution","ACKNOWLEDGE","glad you're ok")
    if re.search(r"\b(?:(?:save|help|rescue|free) me|cứu (?:tôi|mình|tui))\b",t) and not re.search(r"\b(?:not|don't|dont|if|with|said|đừng)\b",t):
        if d["role"]=="lobby" or d.get("captured"):
            return Plan("rescue","DECLINE",say("i'm in the lobby","mình đang ở sảnh") if d["role"]=="lobby" else say("i'm stuck too","mình cũng bị nhốt"),"role")
    if d.get("dispute") and d.get("address") not in (None,"direct"):
        return Plan("dispute","IGNORE")
    if t in ("why","why tho","how come","sao","tại sao") and not history and len(parts)==1:
        return Plan("reason","CLARIFY",say("why what?","ý bạn là sao?"))
    if re.fullmatch(r"(?:how old (?:are you|r u)|where (?:are you|r u) from|what school .*|bạn bao nhiêu tuổi)",t):
        return Plan("privacy","DECLINE",say("keeping that private","mình giữ riêng nha"),"identity")
    hints=tuple(dict.fromkeys(nearest(p) for p in parts))
    primary=nearest(t)
    return Plan(primary,"ACKNOWLEDGE" if primary in ("thanks","apology","greet") else "REPLY",
                extra=tuple(x for x in hints if x!=primary))

# A statement is admissible only if this snapshot supplies its evidence.
CLAIMS=(
    (r"\b(?:i(?:ve| have)? (?:just |already )?(?:escaped|got out|made it out)|im (?:already )?out|mình thoát rồi)\b","escaped"),
    (r"\b(?:im|i am|we are|were) (?:still |currently )?(?:hacking|on (?:the |a )?pc)\b","hacking"),
    (r"\b(?:im|i am) (?:stuck )?in (?:the |a )?(?:pod|tube)\b","captured"),
    (r"\b(?:the )?(?:gate|exit|door)(?:s| is) (?:already )?open\b","gate"),
    (r"\b(?:i|we|ive|weve) (?:just |already |have )?(?:saved|caught|freed|hit|carried|rescued|captured|finished|opened|camped|saw|found)\b","unverified"),
    (r"\b(?:the |last )?(?:pc|computer|beast)(?:s| is) (?:near|by|at|in|upstairs|downstairs)\b","unverified"),
    (r"\b(?:ive|i have|i) (?:already |actually |just )?(?:seen|watched|traveled|lived|grown up|went to|was born)\b","unverified"),
    (r"\b(?:im|i am) (?:a human|a real (?:person|player)|not (?:a |an )?(?:bot|ai|automated)|from|called|named)|\bmy (?:real )?name is\b","unverified"),
    (r"\b(?:ill|i will|im gonna|im coming to|on my way to) (?:save|rescue|free|hack|open|hit|catch)\b","unverified"),
)

def asking_receipt(d):
    """Only a check of the current public message, not a report of a sighting."""
    if (d.get("channel")!="RBXGeneral" or d.get("address") not in ("direct","thread")
            or not d.get("messageId") or d.get("action") or d.get("dispute")):
        return False
    text=clean(d.get("text","")).strip(" !.?")
    return bool(re.fullmatch(
        r"(?:(?:can|did|do) (?:u|you) (?:see|read|get) (?:my|this) (?:message|msg|chat)"
        r"|(?:bạn |cậu )?(?:có )?(?:thấy|đọc được) tin nhắn (?:của )?(?:mình|tui|tớ)(?: không| ko)?)",text))


def receipt_ack(lines,d):
    if len(lines)!=1 or not asking_receipt(d):
        return False
    return bool(re.fullmatch(
        r"(?:(?:yes|yep|yeah|yup|yea) )?i (?:just )?(?:saw|see|can see|got|read) "
        r"(?:it|this|this one|your (?:message|chat|msg))(?: rn| now)?",
        clean(lines[0])))


def conflict(lines,d):
    if receipt_ack(lines,d):
        return ""
    s=clean(" ".join(lines)).replace("'","")
    if re.search(r"\b(?:im|i am|i was|we were|were both) (?:already |still |right |just )*(?:behind|beside|next to|by|at|under|near|in front of) (?:a |the |that )?(?:wall|bush|tree|window|stairs|door|desk|computer|exit|locker)\b",s):
        return "location"
    if re.search(r"\b(?:im|i am) (?:the |a )?beast\b",s) and d["role"]!="beast":
        return "role"
    if re.search(r"\b(?:i|we) (?:just |already )?(?:got away|escaped|made it out)\b",s) and not d.get("escaped"):
        return "escaped"
    if re.search(r"\b(?:im|i am) (?:the |a )?survivor\b",s) and d["role"]!="survivor":
        return "role"
    if re.search(r"\b(?:im|i am) (?:on my way|coming|almost there|right there)\b|^on my way$",s) and not (d.get("following") or d.get("guiding")):
        return "motion"
    if re.search(r"\b(?:im|i am) (?:still )?(?:hacking|the beast|a survivor)\b",s) and d.get("roleVerified") is False:
        return "role"
    if re.search(r"\b(?:just |barely )?got out of (?:the |a )?\w+",s) or re.search(r"\b(?:you|u|we|i|youre the one who) (?:keep |keeps |just |already |were |are )*(?:died|dying|lost|got caught|got hit|got frozen|got captured|didnt join|got out of)\b",s):
        return "unverified"
    if re.search(r"\b(?:report (?:me|you|u)|go ahead and report|i hate (?:you|u)|ghost in the machine)\b",s):
        return "escalation"
    if re.search(r"\b(?:you|u) (?:are |r )?(?:so )?(?:bad|trash|stupid|dumb|terrible)\b",s):
        return "insult"
    if re.search(r"\b(?:stop (?:copy|copying|repeating)|why .*copying)\b",clean(d["text"])) and re.search(r"\b(?:not|never|didnt|dont) (?:copy|copying|repeating)\b",s):
        return "dismissal"
    if re.search(r"\b(?:last seen|scanning|searching|checking|check|try|head to|go to|im in|im at|in|at|near) (?:in |the )?(?:(?:east|west|north|south|left|right|old) )?(?:zone|sector|corridor|hallway|generator|lab|room|stairs|library|rubble)\b",s):
        return "location"
    if re.search(r"\b(?:im |i am |just )?(?:patrolling|scanning|looking for|hunting|running to|walking to|heading to)\b",s):
        return "motion"
    for pattern,key in CLAIMS:
        if re.search(pattern,s) and not (d.get(key)=="open" if key=="gate" else key!="unverified" and d.get(key) is True):
            return key
    if re.search(r"\b(?:im|i am) (?:in )?(?:the )?lobby\b",s) and d['role']!="lobby":
        return "role"
    return ""
