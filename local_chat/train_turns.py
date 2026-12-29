"""Train the conversational turn classifier. Development only, no chat logs."""
import json
from pathlib import Path
from sklearn.feature_extraction.text import CountVectorizer
from sklearn.neural_network import MLPClassifier
from sklearn.metrics import classification_report

# Each stem appears under just one label. Validation uses independently written stems.
STEMS={
    'clarify':"what do you mean|wdym|which one|wait what|what does that mean|what are u saying|which thing|what part|explain that|can u be specific|i don't get it|i dont understand|huh what|like what|which person|where exactly|just name one|say what you mean|be specific|what did u say",
    'reason':"why|why not|but why though|how come|whats the reason|what makes u say that|explain why|why would you|is there a reason|what makes you think so|why do u think that|why is that|any reason|why tho|what for|what made u pick it",
    'challenge':"you changed your mind|u just switched up|that's not what you said|u made that up|you said the opposite|but earlier you said|what happened to your pick|you contradicted yourself|i thought you said|youre dodging the question|u sure|you literally said|pick a side|that makes no sense|i don't buy that|thats a lie|are you serious|i disagree|you keep changing your story|make up your mind|so u switched teams|you really switched|you keep switching|why did you change your pick|you flipped sides|you just made it up|nah you said the other thing|what about what you said earlier|thats not what u said|you said something else before",
    'correction':"i meant|no i mean|typo|nah i meant mine|actually i meant the other one|correction|no i was talking about you|i mean my friend|sorry wrong name|not that one|my mistake|the other one|wait i meant him|no the first one|i meant yours|i meant mine|no your pick|talking about theirs|not mine yours|sorry typo i meant them|wrong person|me not him|no i meant her|you misunderstood|i meant my sister|no i said|lemme rephrase",
    'recall':"what did i say|who did i pick|who do i support|what do i like|do u remember what i said|what was my answer|remember my pick|who was my favorite|what team did i choose|what did i tell u|what was i talking about|what did we agree on|do you remember mine|what was my fav|which one was mine|do you remember me",
    'share':"my brother broke my laptop|my cat stole my seat|i finally passed the test|my phone just died|my dog jumped on me|my screen froze|my pc crashed|my game lagged|i dropped my food|i had a terrible day|i got caught at the door|my friend left|i missed the jump|i was so close|my wifi cut out|i got a new keyboard|i just got here|i'm tired|my sister took my chair|i was stuck upstairs|my mouse disconnected|my cousin closed my door|my favorite team lost|i lost my streak",
    'tease':"shut up|lol u sold|look who's talking|ur trash|rich coming from u|skill issue|slowest beast ever|you missed again|bro got cooked|you are so bad|nice aim buddy|you wish|says you|you can't catch me|you're washed|cry about it|bot aim|nice try champ|your aim is terrible|look whos talking|ur one to talk|that's rich coming from you|yeah nice one genius|slowest player alive|did u learn that yesterday|u talk too much|not you saying that|blud missed again|says the guy who missed|you had one job|that was embarrassing|you're the one to talk",
    'neutral':"hi|yo|ok|how are u|hows it going|where is Hanoi|do you like it|you like boba|what's your favorite food|what's the time|what is gravity|how do i play|tell me a joke|do you know|can i ask you something|help me|follow me|do you play football|is this a free round|what map is this|hello|who are you|who is the beast|you good|can we play normally|what does this word mean|what is photosynthesis|where is my friend|was that you|where are you from|what's your favorite anime|what music do u like|football or basketball|whats for dinner|good game|what do you like|where's my team|what's the capital of italy|which map do u prefer|how many pcs left|open the door|u good|who is Ronaldo|can you help|what is a pc|are you new|do you love it|i like music|can you find a pc|yes|nice|what anime do you watch|how do you use runner|where should i go|what do you think about it"
}
HOLDOUT={
    'clarify':["wdym by that","which one exactly","can you explain that part"],
    'reason':["why'd you choose that","why do u say so","how come though"],
    'challenge':["you're changing your mind again","you just switched sides","that's the opposite of what u said"],
    'correction':["no i meant my cousin","sorry i meant you","wait i mean the last one"],
    'recall':["what was my pick","do you remember what i told you","who did i choose"],
    'share':["my cat bumped my mouse","my game just froze","my brother ran off"],
    'tease':["ur so bad at this","skill issue bro","look whos talking now"],
    'neutral':["can u help me find a computer","do u like sports","where is Vietnam","what is chemistry","are we playing"]
}


def train():
    prefixes=["","yo ","wait ","nah ","tango ","bro ","ok ",""]
    suffixes=["","",""," tho"," lol"," fr"," rn","?"]
    samples=[(p+stem+s,key) for key,group in STEMS.items() for stem in group.split('|') for p,s in zip(prefixes,suffixes)]
    rows=sorted(set(samples))
    check=[(t,k) for k,group in HOLDOUT.items() for t in group]
    assert not set(a for a,_ in rows).intersection(a for a,_ in check)
    vector=CountVectorizer(ngram_range=(1,2),binary=True,token_pattern=r'(?u)\b[a-z0-9]+\b',min_df=4)
    x=vector.fit_transform([t for t,_ in rows])
    model=MLPClassifier(hidden_layer_sizes=(40,18),activation="relu",solver="adam",batch_size=64,
                        learning_rate_init=.008,alpha=.035,max_iter=180,random_state=61)
    model.fit(x,[k for _,k in rows])
    pred=model.predict(vector.transform([t for t,_ in check]))
    print(len(rows),"training turns,",len(check),"held out,",model.n_iter_,"epochs")
    print(classification_report([k for _,k in check],pred,zero_division=0))
    print([(t,k,p) for (t,k),p in zip(check,pred) if k!=p])
    weights=dict(vocab=vector.get_feature_names_out().tolist(),labels=model.classes_.tolist(),
                 layers=[(w.round(5).tolist(),b.round(5).tolist()) for w,b in zip(model.coefs_,model.intercepts_)])
    Path(__file__).with_name('turns.json').write_text(json.dumps(weights,separators=(',',':'))+'\n')


if __name__=='__main__':
    train()
