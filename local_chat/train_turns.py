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
# Synthetic follow-ups. Keep ownership, denials, challenges and explanations
# distinct. No usernames, video transcripts or private player logs.
MORE={
    "clarify":"which one did you mean|like where specifically|who exactly|what do u mean by that|say the name|u mean which door|what place tho|more specific pls|name the show|just pick one|who are we talking about|wait which pc|what are u on about|what does it mean|who u talking to|what are we even talking about|who were you talking about|so which is it",
    "reason":"why that one|why that place|why that show|what made you like it|what made u choose it|why is it ur favorite|how come you think that|what makes it so good|whats so special about it|give me a reason|what's the reason for that|any reason for it|what makes him better|and why is that|why would u say that|why do you like him|why pick them",
    "challenge":"you said different earlier|that's not what i asked|ur switching it up again|thats not what you told me|nah u changed ur answer|u switched so fast|that's a different answer|you keep dodging it|u just contradicted urself|you said that last time|ur making stuff up|why are you avoiding the question|why are u changing the subject|didn't u just say the opposite|u literally said something different|you just changed your answer|you forgot already|no u never said that",
    "correction":"i said my sister not my brother|i meant the other player|sorry wrong name|oops typo|i meant my sister|i meant her not him|no i said tea|no the one downstairs|nah i meant the first one|not her i meant him|i was talking about her|wait i meant the left one|nvm i meant coffee|my bad i meant him|no i said my cat|scratch that i meant tea",
    "recall":"what was my favorite again|what was my choice|who was my favorite|what was mine again|what did i just say|which one did i say|what did i tell you about my dog|what team did i say i like|remember what i chose|do you remember my pick|who did i say i liked|what did i call it|what was my answer|what did i choose earlier|what was i saying|what did i pick before|which did i like|what was yours earlier|what did you pick before|what was your pick again|what did u choose earlier",
    "share":"i finally got out|my game keeps crashing|my frames just dropped|my wifi is cooked|my mouse died|my controller disconnected|my team just won|i finally won|my dog just ate my homework|i barely made it|my keyboard is dying|my ping is terrible|i missed the jump|i got stuck on a tree|i keep getting stuck|my screen froze|i fell off the stairs|i got a new keyboard",
    "tease":"bro walked into a wall|bro is fighting the wall|did the wall win|are u lost again|that aim tho|u got juked|did u forget how to walk|u got stuck again|u missed me again|nice one bro|bro is lost|u fell for that|you good there buddy|who taught you to run|bro got lost again|even the door dodged u",
    "neutral":"where is the pc|what is a molecule|can you get me|go find a pc|where did the beast go|are you stuck|how do i run|how do u open doors|is there a pc upstairs|i need a rescue|are you leading|can you guide me|how do i escape|i'm lost can you help me|wait for me|i like coffee|coffee or tea|can u hear me|what is newton's second law|does water boil|can u tell me a joke|how far away is it|can u explain photosynthesis|i need help|what anime do you like most|do you know how to play|what's your favorite band"
}
MORE["challenge"]+="|you keep changing ur mind|you changed what you said|you were saying something different|that's a totally different story|you keep changing your answer|quit dodging it|stop changing the topic|quit avoiding my question|you still haven't answered me|that isn't what you said|that's not the same as before|but yesterday u told me otherwise|you told me the opposite|how is that the same thing|you keep avoiding my point|that contradicts your first answer|youre not answering me"
MORE["clarify"]+="|who did you mean|which person do u mean|what are we talking about now|who is that about|which door do you mean|who does that refer to|could you clarify that|who do u mean by they"
MORE["tease"]+="|did that door beat you|the wall is carrying you|you lost a fight to a door|are you trying to hug the wall|who won you or the door|getting cooked by a wall|the wall got more wins than you|even the stairs won"
for label,extra in MORE.items():
    STEMS[label]+="|"+extra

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


EXTRA_CHECK={
    "clarify":["who do you mean here","name one specifically","which pc are we talking about"],
    "reason":["why would you pick him","what makes that one special","how come u like it"],
    "challenge":["you told me something else tho","you literally changed ur answer again","stop dodging my question"],
    "correction":["sorry i meant the one on the right","wait no i meant my sister","oops i meant a different name"],
    "recall":["what did i say my favourite was","what did i pick again","what was your choice earlier"],
    "share":["my keyboard just broke","my wifi dropped mid game","i just missed that jump"],
    "tease":["bro got juked again","who taught u to aim","is the wall winning"],
    "neutral":["where can we find a pc","please lead me to the exit","do u know what gravity is"]
}


def train():
    prefixes=["","yo ","wait ","nah ","hey ","bro ","ok ",""]
    suffixes=["","",""," tho"," lol"," fr"," rn","?"]
    samples=[(p+stem+s,key) for key,group in STEMS.items() for stem in group.split('|') for p,s in zip(prefixes,suffixes)]
    rows=sorted(set(samples))
    check=[(t,k) for suite in (HOLDOUT,EXTRA_CHECK) for k,group in suite.items() for t in group]
    assert not set(a for a,_ in rows).intersection(a for a,_ in check)
    vector=CountVectorizer(ngram_range=(1,2),binary=True,token_pattern=r'(?u)\b[a-z0-9]+\b',min_df=4)
    x=vector.fit_transform([t for t,_ in rows])
    model=MLPClassifier(hidden_layer_sizes=(40,18),activation="relu",solver="adam",batch_size=64,
                        learning_rate_init=.008,alpha=.035,max_iter=180,random_state=61)
    model.fit(x,[k for _,k in rows])
    pred=model.predict(vector.transform([t for t,_ in check]))
    assert len(set(a for a,_ in rows))==len(rows)
    print(len(rows),"training turns,",len(check),"held out,",model.n_iter_,"epochs")
    print(classification_report([k for _,k in check],pred,zero_division=0))
    print('Misclassified:',[(t,k,str(p)) for (t,k),p in zip(check,pred) if k!=p])
    weights=dict(vocab=vector.get_feature_names_out().tolist(),labels=model.classes_.tolist(),
                 layers=[(w.round(5).tolist(),b.round(5).tolist()) for w,b in zip(model.coefs_,model.intercepts_)])
    Path(__file__).with_name('turns.json').write_text(json.dumps(weights,separators=(',',':'))+'\n')


if __name__=='__main__':
    train()
    import live
    for suite in (HOLDOUT,EXTRA_CHECK):
        rows=[(t,k,live.turn_type(t)) for k,group in suite.items() for t in group]
        print("Runtime with confidence threshold",sum(k==g for _,k,g in rows),"/",len(rows))
        print([r for r in rows if r[1]!=r[2]])
