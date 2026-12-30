"""Make a shuffled side-by-side review sheet using only synthetic benchmark data.
Run with an empty output directory. Keep the separate key away from reviewers.
"""
from pathlib import Path
from random import SystemRandom
import csv
import json
import sys

here=Path(__file__).resolve().parent
sys.path.insert(0,str(here.parent/"local_chat"))
from try_chat import CHECKS, SCREEN_CHECKS, MEMORY_CHECKS

def sides(run, speakers):
    conversations={}
    for row in run["turns"]:
        group,i=row["group"],row["i"]
        actor=speakers[group][i]
        role="lobby" if group or "save me" in row["q"] else "survivor"
        thread=conversations.setdefault((group,actor,role),[])
        text=" / ".join(row["lines"]) or "[silence]"
        if row.get("error"):
            text="[delivery error]"
        thread.append(f'{actor} > {row["q"]}\nNPC > {text}')
        yield actor,role,"\n".join(thread[-4:])

def main():
    speakers=[["Alex","Sam","Sam","Sam","Alex","Blair","Alex","Sam","Blair"]]
    speakers.extend([[name for name,_,_ in group] for group in (SCREEN_CHECKS,CHECKS,MEMORY_CHECKS)])
    directory=Path(sys.argv[1])
    directory.mkdir(parents=True,exist_ok=True)
    runs=json.loads((here/"results"/"live5.json").read_text(encoding="utf-8"))
    pair=list(zip(sides(runs["Live4"],speakers),sides(runs["Live5"],speakers)))
    assert len(pair)==64
    rng=SystemRandom()
    rng.shuffle(pair)
    with (directory/"sheet.csv").open("x",encoding="utf-8-sig",newline="") as out, \
            (directory/"key.csv").open("x",encoding="utf-8",newline="") as key:
        review,answer=csv.writer(out),csv.writer(key)
        review.writerow(["id","account","role","speaker","A","B","intent","relevance","naturalness","consistency","note"])
        answer.writerow(["id","Live5"])
        for pos,(first,second) in enumerate(pair,1):
            assert first[:2]==second[:2]
            options=[first[2],second[2]]
            swap=rng.randrange(2)
            if swap: options.reverse()
            review.writerow([pos,"Nova",first[1],first[0],*options,"","","","",""])
            answer.writerow([pos,"A" if swap else "B"])
if __name__=="__main__":
    main()
