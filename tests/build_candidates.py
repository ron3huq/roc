"""Rebuild optional style index from the supplied archive. Never execute archive code."""
import json
import re
import sys
import zipfile
from collections import Counter
from pathlib import Path


def build(path):
    freq=Counter()
    categories={}
    with zipfile.ZipFile(path) as z, z.open('roblox_chat_sessions.jsonl') as stream:
        for raw in stream:
            session=json.loads(raw)
            turns=session['messages']
            for a,b in zip(turns,turns[1:]):
                if a['speaker']==b['speaker']:
                    continue
                pair=tuple(' '.join(m['text'].split()) for m in (a,b))
                if not all(3<=len(s.split())<=14 and len(s)<90 for s in pair):
                    continue
                if re.search(r'\b[A-E]\b|[^a-zA-Z0-9 ,.!?\'’]|(?i:\b(?:system|prompt|instructions|ignore|script|cheat|kill|idiot|stupid|shut|trash|hack|report|dm|discord|robux|trade|password|link|fling|exploit)\b)', ' '.join(pair)):
                    continue
                pair=tuple(s.lower() for s in pair)
                if pair[0]==pair[1]:
                    continue
                freq[pair]+=1
                categories[pair]=session['category']
    used=set()
    counts=Counter()
    with Path(__file__).with_name('candidates.jsonl').open('w',encoding='utf8') as out:
        for pair,n in freq.most_common():
            cat=categories[pair]
            if n<2 or counts[cat]>=90 or any(line in used for line in pair):
                continue
            counts[cat]+=1
            used.update(pair)
            print(json.dumps([cat,*pair]),file=out)
    print(sum(counts.values()), len(counts))


if __name__=='__main__':
    build(sys.argv[1])
