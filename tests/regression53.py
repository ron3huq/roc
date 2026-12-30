"""Compare the same deterministic inputs against the previous release."""
from run_transitions import harness,here
import sys
baseline="--baseline" in sys.argv
source=sys.argv[-1] if baseline else here.parent/"v5"

def run(name):
    return harness((here/(name+".luau")).read_text(),source).strip()

out=run("pocket53")
print(out,flush=True)
if not baseline:
    key,ok,n,delay=out.split()
    assert key=="POCKET" and ok==n=="32" and float(delay)<.55
out=run("continuity53")
print(out,flush=True)
if not baseline:
    assert out.split()=="TURNS 32 32 0 SUPPORT 7 PATROL 6".split()
    # The full control path in regression54 now tests both animation phases
    # and all head sources without requiring legacy arm masks.

# Deliberately include faster pursuers. Report catches as well as passes.
s=(here/'chase52.luau').read_text()
total=good=0
for secs,start,turn,speeds in [(3.5,(-11,-3),'.33','14,15,16,17'),(2,(-9,-5),'.25','15,16,18'),
                              (1.8,(-11,-1),'.6','16,18,21'),(1.5,(-7,-6),'.42','15,18,20')]:
    sample=(f'local scenario53={{duration={secs},x={start[0]},z={start[1]},'
            f'interval={turn},speeds={{{speeds}}}}}\n'+s)
    result=harness(sample,source).strip()
    print("EXTENDED",secs,result,flush=True)
    label,m,ok,n,worst,stops,hits,flips=result.split()
    good+=int(ok)
    total+=int(n)
    if not baseline:
        assert stops==hits==flips=="0"
print("EXTENDED total",good,total)
if not baseline:
    assert total==130 and good>=100
