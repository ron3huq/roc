"""Fit the *soft* dialogue hint only. Fixed human-written partitions, no downloads."""
from pathlib import Path
import collections, hashlib, math, json, sys
root=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(root/'local_chat'))
import situations as sit
src=root/'training'/'intent.tsv'
rows=[line.split('\t') for line in src.read_text().splitlines() if line and not line.startswith('#')]
train,dev,test=[[(r[0],s) for r in rows for s in r[col].split('|')] for col in range(1,4)]
assert len({sit.clean(s) for _,s in train+dev+test})==len(train+dev+test)
freq=collections.Counter(f for _,s in train for f in sit.features(s))
idf={f:round(1+math.log((len(train)+1)/(c+1)),6) for f,c in sorted(freq.items())}
def vector(s):
    terms=sorted(sit.features(s))
    norm=math.sqrt(sum(idf[f]**2 for f in terms))
    return {f:round(idf[f]/norm,6) for f in terms}
model=dict(source=hashlib.sha256(src.read_bytes()).hexdigest(),idf=idf,examples=[[label,vector(s)] for label,s in train])
(root/'local_chat'/'intent.json').write_text(json.dumps(model,sort_keys=True,separators=(',',':'))+'\n')
print('fit',len(train))
for name,split in [('validation',dev),('test',test)]:
    matrix=collections.Counter((k,sit.nearest(s)) for k,s in split)
    f=[]
    for label,*_ in rows:
        tp=matrix[label,label]
        p=tp/max(1,sum(v for (_,j),v in matrix.items() if j==label))
        r=tp/sum(v for (i,_),v in matrix.items() if i==label)
        f.append(2*p*r/(p+r) if tp else 0)
        print(label,round(p,3),round(r,3))
    print(name,len(split),round(sum(f)/len(f),4),dict(matrix))
