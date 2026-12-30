"""Synthetic situation fixtures, independent of fit_intent. No LLM."""
from pathlib import Path
import sys,json,collections,time,statistics,tracemalloc
folder=Path(__file__).resolve().parent
sys.path.insert(0,str(folder.parent/'local_chat'))
from test_situations import data
import situations as sit,live

def run():
    matrix=collections.Counter()
    decisions=correct=0
    for line in (folder/'scenes.jsonl').read_text().splitlines():
        row=json.loads(line)
        history=collections.defaultdict(list)
        for entry in row['turns']:
            speaker,text=entry.split('|',1)
            packet=data(text,role=row['role'],address=row['target'],**row['state'])
            plan=sit.decide(packet,history[speaker])
            if plan.answer:
                history[speaker].append((text,plan.answer))
        matrix[row['intent'],plan.intent]+=1
        decisions+=plan.decision==row['decision']
        ok=(plan.intent==row['intent'] and plan.decision==row['decision'] and row.get('must','') in plan.answer
            and row.get('avoid','UNSET') not in plan.answer)
        if not ok: print('FAIL',row,plan)
        correct+=ok
    n=sum(matrix.values())
    labels=set(i for i,j in matrix)
    macro=statistics.mean(2*matrix[x,x]/sum((int(i==x)+int(j==x))*z for (i,j),z in matrix.items()) for x in labels)
    print('situations',correct,'/',n,'decisions',decisions,'labels',len(labels),'macro-F1',round(macro,4))
    assert correct==n
    room=live.Room()
    tracemalloc.start()
    for i in range(3000):
        r=room.reply(data("who are u?",player=str(i%60+201),turn=i+1))
        assert r==['Nova']
        room.delivered(str(i%60+201),i+1,1,time.monotonic())
        if i in (999,1999,2999): print('bounded',i+1,len(room.pending),len(room.people),tracemalloc.get_traced_memory())
    assert len(room.pending)==64 and len(room.people)==32
if __name__=='__main__':
    run()
