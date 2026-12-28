"""Rebuild the local reaction ranker from the supplied synthetic sessions.

Run with Python 3.12, numpy, scipy and sklearn 1.8.0. Runtime needs none of
these. Weak labels are derived from the source, not human ground truth.
"""
import os
for env in ("OPENBLAS_NUM_THREADS","OMP_NUM_THREADS","MKL_NUM_THREADS"):
    os.environ[env]="1"
import sys
import gzip
import json
import re
from pathlib import Path
from collections import Counter
from zipfile import ZipFile

import numpy as np
from scipy.sparse.csgraph import connected_components
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.metrics import f1_score
from sklearn.model_selection import StratifiedGroupKFold
from sklearn.neural_network import MLPClassifier
from sklearn.neighbors import radius_neighbors_graph
from sklearn.utils.class_weight import compute_sample_weight
BASE=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(BASE/"local_chat"))
import response_ranker as net

# Broad training annotations on the source only, with separate handwritten
# utterances for less common intents. Inference does not run these rules.
CUES={
    "clutch_save":r"(?:nice|clean|great|clutch|huge|insane) (?:save|rescue)|thanks for (?:the save|getting me out)|ty for the save",
    "close_loss":r"(?:i |we )?(?:almost|nearly) (?:won|escaped|made it out)|lost at the exit|so close to winning",
    "smalltalk":r"(?:im|i am|kinda|so) bored|wanna (?:talk|chat)|anyone (?:wanna|want to) (?:talk|chat)",

    "whiff":r"(?:u|you|bro) (?:just |really |actually )?(?:missed|whiffed|hit air|swung at air|hit the wall)|nice aim|swing and a miss",
    "throw":r"i (?:just |really )?(?:sold|threw|fumbled|choked) (?:it|that|the|our|this)|my bad i (?:sold|choked|threw)",
    "close_call":r"(?:he|she|beast|you|u) almost (?:got|caught|hit) me|that was (?:way )?too close|barely (?:got away|made it out|escaped)",
    "door":r"slammed the door on (?:u|ur|your|you)|door in (?:ur|your) face|closed the door on (?:u|you)",
    "brb":r"brb|be right back|give me a sec|one sec|back in a (?:min|minute)|going afk",
    "news":r"guess what|wanna hear|you wont believe|i have news|got some news",
    "win":r"i (?:finally |just )?(?:won|beat|did it|made it|clutched)|my first win",
    "playtime":r"how long .*play(?:ing)?|how many .*rounds|time for .*rounds|how long .*stay(?:ing)?",
    "rematch":r"run it back|go next|one more|play again|another round|lets go again|rematch|go again",
    "last_round":r"last one|last game|last round|one last|final game",
    "lag":r"lagging|lagged|im laggy|fps drop\w*|frame drop\w*|ping spike\w*|my ping|my wifi|my internet",
    "stuck":r"i got stuck|stuck on|tripped over|wedged|i hit an invisible|i got caught on",
    "excuse":r"(?:dog|cat|parrot|sibling|hamster|brother|sister|ferret|bird|rabbit) (?:bumped|unplugged|stepped|jumped|hit|walked|sat|ran|pressed|moved|knocked)",
    "swing":r"swing (?:didnt|did not|went|clipped)|hit didnt register|my hammer went through|my hit didnt",
    "hiding":r"(?:im |i am |currently )?(?:hiding|sneaking|tucked) (?:by|behind|in|at|next|near|under)|i hid (?:behind|under|in)",
    "camp":r"(?:is|keeps|beast|still|stop|hes|shes) (?:camping|guarding)|camping (?:the|my|by|outside)|camper|camping again",
    "outfit":r"(?:my|new|swapping|changing|rate) (?:new |the |my )?(?:avatar|fits?|outfit|skin)",
    "trade":r"trading|trade me|wanna trade|anyone trade|anyone got .*for|offers for|looking for .*hammer",
    "hungry":r"im hungry|im starving|im so hungry|need food|what should i eat|i need to eat",
    "food_combo":r"(?:add|adding|put|putting|try|mix|dip) .*(?:next time|on it|in it|cheese|eggs|noodles|honey|ramen|sauce|milk|fries|pizza|burger)",
    "homework":r"(?:essay|homework|assignment|project|exam|paper|test) (?:due|tomorrow|tonight)|(?:my|this|doing|finish) (?:essay|homework|assignment|project)",
    "tired":r"im (?:so |really |too )?(?:tired|sleepy|exhausted)|i need sleep|falling asleep|i havent slept|eyes closing",
    "goodbye":r"gtg|gotta go|catch yall later|gotta leave|see (?:yall|ya|u|you) later|see yall|goodnight|good night|im leaving|im done leaving|bye guys|i gotta log",
    "back":r"im back|i am back|just got back|i came back|i returned",
}
EXTRA={
    "clutch_save":"nice save|great save|what a save|what a rescue|nice rescue|ty for the save|ty for that save|thanks for the save|thanks for that save|ty for getting me out|thx for getting me out|that save was clutch|that was a clutch rescue|that was a clean save|insane save|crazy save|you got me out just in time|you saved me right on time|that rescue was crazy|clutch save|clean rescue|thanks for getting me out|that was a good save|huge save|you came in clutch with that save|such a clean save|you got me out last second|thanks for that rescue|thx for the rescue",
    "close_loss":"we almost won|i almost won|nearly won|i nearly won|almost made it out|i almost escaped|we nearly escaped|we almost escaped|i was so close to winning|we were so close to winning|i was so close to the exit|i lost right at the exit|we lost at the exit|i almost made it out|we almost made it out|almost got out|i nearly made it out|i was one step away from winning|we were one step away from winning|i almost got out|we almost got out|almost escaped|we nearly got out|i was so close to escaping|we were so close to escaping|i nearly got out|i nearly escaped|i almost got a win",
    "smalltalk":"im bored|im so bored|kinda bored|im bored as hell|im bored rn|im getting bored|im really bored|i am bored|im lowkey bored|im bored here|wanna talk|wanna chat|wanna talk about something|anyone wanna chat|anyone wanna talk|do you wanna talk|do u wanna chat|im bored wanna talk|talk to me|give me a topic|pick a topic|lets talk about something|lets chat|lets talk|lets talk about something else|im so bored here|im kinda bored|start a conversation|ask me something random|ask me something|can we chat|can we talk|can we talk about something else",

    "whiff":"you missed|u missed|you missed again|u missed again|u missed me|you just missed me|nice aim|bro missed|bro missed twice|you missed twice|u missed that swing|you whiffed|u whiffed|you whiffed that|you hit air|u hit air again|you just hit air|you swung at air|u hit the wall|you missed every swing|swing and a miss|you swung at nothing|you missed by a mile|you hit the door instead|bro hit the wall|you missed the easiest hit|u missed that one|how did you miss that|you missed point blank|u just missed me again",
    "throw":"i sold|i sold that|i sold the game|i sold us|i just sold|i sold the round|i threw|i threw that|i threw the match|i threw the round|i choked|i choked the last pc|i choked that|i fumbled|i fumbled that|i fumbled the save|i sold the save|i sold the last pc|i really sold that|i messed up the save|i choked right at the end|that was on me i sold|my bad i sold|i threw so hard|i choked that rescue|we lost because i sold",
    "close_call":"you almost got me|u almost got me|u almost hit me|he almost got me|he almost hit me|she almost caught me|that was so close|that was too close|that was way too close|i barely made it out|i barely escaped|i barely got away|that beast almost caught me|you nearly caught me|he nearly got me|u almost caught me|she almost got me|i barely got out|i got away by a hair|almost got caught|that was a close one|i made it out just in time|i almost got hit|i almost got caught|beast almost hit me",
    "news":"guess what|guess what happened|you wont believe this|wanna hear something|i got some news|i have news|do u wanna hear something funny|guess what just happened|guess what happened today|u wont believe what happened|i gotta tell you something|i have something to tell you|can i tell u something|guess what i just found out|you are not gonna believe this|want to hear something crazy|wanna hear a story|i got news for you|can i tell you something funny|guess what i just did|guess what happened to me|youll never guess|wanna know something|you wont believe what i did",
    "door":"i shut the door on you|i closed that door in your face|shut the door on u|i slammed a door in ur face|closed the door right on you|slammed the door on you|closed it in your face|shut it right in your face|i shut the door on u|slammed it on ur face|i closed that door on you|door slam right in your face|i slammed it in your face|i closed the door on u again",
    "brb":"brb|i will be right back|going afk|ill be back in a sec|i gotta go afk|one sec guys|brb my food is here|i need a minute|i gotta go brb|hold on a second|give me a minute|brb grabbing water|im going afk for a minute|be right back guys|just a sec|ill be back in a minute|gimme a second|afk for a bit|back in a minute|hold up brb|brb need water|give me a sec|afk getting dinner|give me two minutes",
    "win":"i won|i just won|i got my first win|i finally won|i did it|i did it guys|i actually did it|i made it|i beat that level|i finally beat him|i just won my first game|i beat my record|i just beat my high score|i won that game|i won for once|my first win|i clutched it|i clutched that|i actually won a round|i made it out|i finally beat it|i just did it|i finally did it|i just beat that obby|i finally beat that game|i finally got the win|i won the match|i beat the level|i won this time|i finally made it|i just got a win|i beat you|i won again|i did it first try|got my first win today",
    "playtime":"how long are you on for|are you staying for a few rounds|how much longer u playing|anyone up for a few more games",
    "rematch":"another game anyone|anyone down to play again|one more match|lets do that again|rematch anyone|wanna run that back",
    "last_round":"last round for me|this is my last game|final round before bed|one last game then i gotta go|ok this is my last one",
    "lag":"my ping just went crazy|my frames keep dropping|screen started stuttering|i was rubberbanding all match|my game is lagging|my fps tanked|my wifi died mid round",
    "stuck":"i got stuck in a door|im wedged in the vent|i just got stuck|my head is stuck in the window|i tripped on the chair",
    "excuse":"my sister moved the mouse|the parrot stepped on my keys|the cat sat on my keyboard|my dog knocked the controller out of my hands",
    "swing":"that swing went right through|my hammer didnt register|that hit didnt count|my hit didnt go through|my swing missed somehow",
    "camp":"hes still camping|shes camping my tube|the beast is guarding the pod|hes camping outside|beast keeps camping",
    "hiding":"im hiding behind the crates|im tucked under a desk|i hid in a cupboard|hiding by the gate|im hiding near the door",
    "outfit":"rate my new outfit|check out my fit|look at my avatar|i changed my skin|im changing my outfit|thoughts on my avatar|lemme change my fit|my new avatar is fire",
    "trade":"want to trade|anyone wanna trade|trading a hammer|any offers for my gem|u wanna trade|trade me",
    "hungry":"im really hungry|im starving rn|what should i eat|im getting hungry|im so hungry i could eat a horse|im kinda hungry|i didnt eat yet|getting hungry already|im starving here|i need to eat something",
    "food_combo":"try adding cheese to that|add hot sauce to it|dip fries in ice cream|put cheese on ramen|try it with milk",
    "homework":"i should finish my homework|i still have an assignment|got an essay to write|i have homework|i need to finish my project|i forgot about my paper",
    "tired":"im about to fall asleep|i can barely stay awake|im so tired|im sleepy|i need sleep|i havent slept|im exhausted|im getting really tired|i keep falling asleep|too tired to play|im half asleep",
    "goodbye":"i have to go|gotta head out|bye everyone|see you later|gotta go now|im leaving now|good night guys|im gonna go",
    "back":"im back|ok im back|im back now|i am back|i just got back|im finally back|back again|im back from dinner|just came back|i came back|im back guys",
    "other":"why do cats purr|my dog is sick|i lost my cat|help me|hit me|follow me|what is lag|did you get stuck|my friend is tired|whats your favorite food|i got it|are you a bot|i have a question|what do you want to trade|what did you pick|why not|are you hungry|is my fit ugly|i dont want to play again|im not going anywhere|are you back|how do i stop lagging|you got a new skin|i have a cat|no more games|where are you hiding|you called me a camper|what is a camper|whats a key|is my keyboard broken|thats a weird hat",
}
SUPPLEMENT={
    "playtime":"how long are u gonna be online|you playing for long|how many games do you have time for|how many more rounds can you do|are you here for long|how much time do we have left to play|you gonna stay long|how long is everyone staying|how long are we gonna keep playing|how many rounds are we playing",
    "rematch":"you want another one|play another round with me|wanna go for another round|can we get a rematch|who wants a rematch|down for another game|another one guys|run it again|lets do a rematch|play another game|are we going again",
    "last_round":"final one before i go|this round is my last|my last game before bed|one last match|im done after the next game|final game guys|this is gonna be my last round|then thats my last one",
    "lag":"why is my wifi so slow|my frames are gone|fps keeps dropping|my connection is terrible|my ping is terrible|lag is killing me|the lag is insane|lag spike again|stuttering on every turn|i lag every round",
    "stuck":"im stuck again|i got stuck on an invisible wall|i was stuck between two doors|tripped over another chair|my avatar keeps getting stuck|i get stuck every round",
    "excuse":"blame my cat he hit the mouse|my sister unplugged my keyboard|my hamster crawled over the keys|my dog ran across the keyboard|my cat was on the keyboard|my little brother took my controller",
    "swing":"my swing didnt even connect|that hammer missed|my hit went through you|swing just missed|that swing was on target|how did that hit miss|the hit did not register|that hammer swing went through me",
    "camp":"theyre camping again|camper at the tube|beast guarding the door|hes camping so hard|this guy keeps camping|camping the tube again|camper this round",
    "outfit":"i have a new outfit|look at my new fit|rate my avatar guys|how is my new skin|lemme change my avatar|im making a new outfit|i just changed my fit|new fit check|im swapping outfits|new outfit time|i need a better avatar|i just made a new skin",
    "trade":"trade anyone|anyone trading gems|does anybody want to trade|do you trade|do u want to trade|trade with me|anyone looking for a trade|looking for offers",
    "hungry":"so hungry its crazy|im getting really hungry|i am starving|im so hungry right now|need to eat|starving here guys|i feel hungry",
    "homework":"this assignment is taking forever|i have a project to finish|need to do my homework|back to writing this essay|so much homework left|still working on that assignment|i have homework to do|i have another essay|i need to study for an exam",
    "tired":"i am exhausted|i am sleepy|i am tired|i cant stay awake|im too tired to think|i feel sleepy|im seriously tired|im so sleepy now|im really exhausted|my eyes are so tired|i should probably sleep|havent slept at all",
    "goodbye":"see you guys|see you guys tomorrow|i gotta head out|i gotta go now|im logging off|im leaving bye|later everyone|have to go now|i have to leave|ok im going to bed|alright bye|good night everybody",
    "back":"i am back now|hey im back again|im back is everyone here|guys im back|ok i am back|just got back from eating|im back from my break|i just came back|im back again|im back now guys",
    "other":"go to sleep|you should go to sleep|my teammate is sleeping|my friend hasnt finished his essay|she said shes tired|i have a keyboard|my cat is hungry|i used to be tired|my dog is hungry|where are they hiding|you need to eat|can you play football|how does trading work|i dont need to sleep|stop trading|who said i was hiding|is he camping|how do i hack a pc|what does fps mean|my friend got stuck|where is my team|my dog got stuck|follow me again|help her again|i need to go to the exit|my controller broke|im not going to hide|nobody wants to trade|lets talk about sleep|my skin is itchy|do you like my music|do you sleep",
}
for key,values in SUPPLEMENT.items():
    EXTRA[key]+="|"+values
EXTRA["other"]+="|the door wont open|open the exit door|i closed the deal|why did you slam the door|guess who|whats the news|brb means what|did you win|we lost yesterday|you won|i didnt win|i would have won|i wish i won|i beat my keyboard|i won nothing|so you are back|come hit me|can you come and hit me|free round|i am back from afk|why are you afk|is she afk|i lost that game|can we win|i need help with the door|he slammed it in your face|who won|what did i win|i didnt do it|you said brb|can i ask a question|did you guess|i cant hear anything|you got news|your record is good|i won but i feel terrible|where were you|how did i do it|i shut the door by mistake"
EXTRA["other"]+="|get me|come get me|catch me if you can|take me to a pc|i lost you|i got lost|you lead|find a pc for me|i need a computer|i sold my car|i sold my old pc|i sold that item|i sold my hammer|i threw a ball|i miss you|i missed class|you missed my point|you missed the joke|you missed my message|you missed the bus|you missed my question|you missed me yesterday|you missed school|i choked on food|i almost got a job|my friend got hurt|that was close to home|almost got my homework done|the game is too close to call|i am back from school|can u get someone|u r beast next|u r beast now|u were too slow|he said i sold|you dont get it|do u love it|tell me a joke|whats your name|i lost my dog|i missed you too"
EXTRA["other"]+="|i saved you|save me please|can u save me|nice try|she got the save|he nearly got me|i never got saved|i need a save|that save was bad|nice save file|i am bored of you|i am bored of this map|dont talk to me|do you get bored|are you bored|ask me about it|lets talk about football|stop talking|dont chat|shut up|why wont you talk|who made you|who created u tango|where are u from|u barely won|you nearly won|he almost escaped|i want to get out|did we win|i won last time|got out just in time|i got out|i escaped|i did not escape|i am lonely|i need to talk about something serious"
EXTRA["goodbye"]+="|i gotta go now|gotta go now|i gotta head out|i should go now|i have to head out now|ok i gotta go|i gotta go soon|sorry gotta go|i gotta leave now|gotta get going|gotta run guys|i gotta go bye|gotta go see you|gtg now|im off now|im logging off|cya guys|i gotta go to bed|gotta go to sleep"
EXTRA["other"]+="|we gotta go hack|i gotta go save him|i gotta go to the door|you gotta go|i have to go to you|we gotta go right now|i almost got it done|finished my homework|did you finish your homework|almost finished my homework|i completed my homework|i just finished homework|i got my homework done"
assert set(CUES)==set(net.ACTIONS)
RULES=[(k,re.compile(r"\b(?:"+v+r")\b")) for k,v in CUES.items()]

def prepare(path):
    lines=sessions=0
    unique=set()
    with ZipFile(path) as z:
        for row in z.open('roblox_chat_sessions.jsonl'):
            sessions+=1
            for message in json.loads(row)["messages"]:
                lines+=1
                t=net.normalize(message["text"])
                if 2<=len(t.split())<=15 and not re.search(r"@|https|discord|snapchat|instagram|tiktok",t):
                    unique.add(t)
    tagged={}
    for t in sorted(unique):
        matches=[k for k,rx in RULES if rx.search(t)]
        if len(matches)<2:
            tagged[t]=matches[0] if matches else "other"
    original=len(tagged)
    for k,examples in EXTRA.items():
        for t in examples.split("|"):
            tagged[net.normalize(t)]=k
    return tagged,dict(messages=lines,sessions=sessions,unique_source=original,added=len(tagged)-original)

def train(path, check=False):
    rows,stats=prepare(path)
    texts=np.array(sorted(rows))
    y=np.array([rows[q] for q in texts])
    print(stats,Counter(y.tolist()),flush=True)
    # Connected components keep close paraphrases on one side. Rare classes
    # and handcrafted examples go through the same split as every other row.
    vec=TfidfVectorizer(analyzer="char_wb",ngram_range=(3,4))
    shape=vec.fit_transform(texts)
    graph=radius_neighbors_graph(shape,0.18,metric="cosine",n_jobs=1)
    groups,labels=connected_components(graph,directed=False)
    split=StratifiedGroupKFold(5,shuffle=True,random_state=32)
    tr,te=list(split.split(texts,y,groups=labels))[2]
    assert set(labels[tr]).isdisjoint(labels[te])
    out=BASE/"local_chat"/"response_weights.json.gz"
    if check:
        params=net.load()
        epochs=params["epochs"]
    else:
        vec=TfidfVectorizer(analyzer=net.features,binary=True,min_df=2,max_features=6000,dtype=np.float32)
        x=vec.fit_transform(texts[tr])
        model=MLPClassifier(hidden_layer_sizes=(64,32),batch_size=128,alpha=0.001,
                            learning_rate_init=.004,max_iter=70,n_iter_no_change=6,tol=.0002,random_state=7)
        weights=np.power(compute_sample_weight("balanced",y[tr]),.63)
        model.fit(x,y[tr],sample_weight=weights)
        params={"tokens":{k:int(v) for k,v in vec.vocabulary_.items()},"idf":vec.idf_.astype(float).round(6).tolist(),
                "labels":model.classes_.tolist(),"layers":[[w.astype(float).round(5).tolist(),b.astype(float).round(5).tolist()] for w,b in zip(model.coefs_,model.intercepts_)]}
        epochs=params["epochs"]=model.n_iter_
    # Evaluate serialized weights through the same Python code used in game.
    preds=[net.predict(t,params) for t in texts[te]]
    pred=np.array([k for k,_ in preds])
    truth=y[te]
    active=np.array([net.choose(t,[],"chat",True,params) is not None for t in texts[te]])
    stats.update(groups=groups,train=len(tr),holdout=len(te),epochs=epochs,
                 macro_f1=round(f1_score(truth,pred,average="macro",zero_division=0),4),
                 non_other=int((truth!="other").sum()),selected=int(active.sum()),
                 selected_correct=int(((truth==pred)&active).sum()))
    print(stats,flush=True)
    for t,expected,got in zip(texts[te][active],truth[active],pred[active]):
        if expected!=got: print("disagree:",expected,got,t)
    if check:
        return stats
    out.write_bytes(gzip.compress(json.dumps(params,separators=(",",":"),sort_keys=True).encode(),mtime=0))
    (BASE/"training"/"metrics.json").write_text(json.dumps(stats,indent=2)+"\n")

if __name__=="__main__":
    train(sys.argv[1],"--check" in sys.argv)
