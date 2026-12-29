"""Train a small context router. It selects facts, never replies or actions."""
import json
import math
import random
import re
from collections import Counter
from pathlib import Path

# Synthetic player utterances only. No response texts, game logs or external training services.
examples={
    "football": "football|soccer|your goat|who's the goat|my goat is Messi|cr7|ronaldo|messi|best striker|Messi or Ronaldo|can he pass|what about passing|who's better at passing|a header in the last minute|what about a penalty|soccer or basketball|is Cristiano washed|which football club|who's winning the world cup|did you switch teams|goalkeeper|ucl final|who do you pick messi or ronaldo|who is your goat",
    "anime": "favorite anime|anime|what anime do you watch|u into anime|what anime do i like|got any anime recs|which manga|favorite manga|best anime character|do you watch haikyuu|is Naruto good|who do you like in haikyuu|top anime",
    "music": "music|what music are u into|favorite band|what song|songs|any song recs|artist|rock or pop|what's on your playlist|what are you listening to|which singer|favorite album|what kinda music u like|paramore",
    "drink": "coffee|boba|coffee or boba|tea or coffee|favorite drink|what do you drink|without the pearls|milk tea|coffee vs tea|how much sugar in your tea|what if there were no pearls|bubble tea|would u rather have boba or coffee",
    "urgent": "RUN|HELP|HELP ME|OMG|NO WAY|WE WON|BEHIND YOU|I DID IT|LET'S GO|HURRY|HURRY UP|BEAST BEHIND U|I MADE IT|WATCH OUT|WHAT A CLUTCH|FINALLY|I ESCAPED|GO GO GO|QUICK|YOU SAVED ME|SHES RIGHT THERE RUN|GET OUT NOW|HE'S COMING|CLOSE IT QUICK|I GOT OUT|THE DOOR IS OPEN RUN|I CLUTCHED THAT|WE MADE IT|OPEN IT NOW",
    "other": "where are you|who is that|i got hit|you good|so you switched|why|you like it|do you love it|what about you|what about me|i won a while ago|are you a bot|call me|i'm lost|how do i run|what is runner|run faster than what|how do you help|can you help me with math|how are u|SHUT UP|I HATE THIS|WHAT|WHY|WHO IS IT|HI|WHAT'S THE CAPITAL|where is Hanoi|how many pcs left|follow me|did it work|open it|gg|nice game|you never came|i'm new|who did i pick|who do u like|favorite movie|name a place|i got kicked|what anime is goku from|the door is open|what if we split|hello|pass the test|did you switch maps|i need a team|who's winning this round|favorite map|i was hacking|who's in a pod|WHO ARE YOU|WHAT TIME IS IT|I LIKE IT|TELL ME WHY|i'm bored|what are you doing|how do i help my friend|nice to meet you|you love that|whats ur name|last minute save|what is the meaning of life",
}


def train():
    from live import features
    rows=[(features(text),key) for key,group in examples.items() for text in group.split('|')]
    rng=random.Random(17)
    weights={key:Counter() for key in examples}
    for epoch in range(65):
        rng.shuffle(rows)
        for x,y in rows:
            scores={key:sum(w[t] for t in x) for key,w in weights.items()}
            maximum=max(scores.values())
            scores={key:math.exp(v-maximum) for key,v in scores.items()}
            total=sum(scores.values())
            for key,w in weights.items():
                delta=((key==y)-scores[key]/total)*0.22/(1+epoch/32)
                for term in x:
                    w[term]=w[term]*0.9998+delta
    path=Path(__file__).with_name("context.json")
    path.write_text(json.dumps({key:{k:round(v,4) for k,v in w.items() if abs(v)>0.04} for key,w in weights.items()},sort_keys=True))
    print(len(rows),"synthetic examples",len(weights),"classes")

if __name__=="__main__":
    train()
