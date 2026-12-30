"""Same four owners, two wall orientations and four scheduler intervals.
Use --baseline OLD_SCRIPT for comparison without new API assertions."""
from run_transitions import harness,here
import sys
baseline='--baseline' in sys.argv
source=sys.argv[-1] if len(sys.argv)>1 else here.parent/'v5'
def run(name):
    return harness((here/(name+'.luau')).read_text(),source)
out=run("route_playback")
print(out)
rows=[r.split('\t') for r in out.splitlines() if r.startswith("walk\t")]
assert len(rows)==12
print("arrived",sum(int(r[3]) for r in rows),"/",sum(int(r[4]) for r in rows))
if not baseline:
    for r in rows:
        assert r[3:9]==["8","8","0","0","0","0"],r
    print(run('role_recovery'))
out=run('delivery')
print(out)
if not baseline:
    stages={k:(int(n),int(sent),err,phase) for k,n,sent,err,phase in (r.split('\t') for r in out.strip().splitlines())}
    assert stages['greeting']==(1,2,"nil","SENT")
    assert stages['followups'][0]==3
    assert stages['social'][1]-stages['ack'][1]==2
    assert stages['filter'][1]==stages['social'][1]+1 and stages['filter'][-1]=='CHANGED'
    assert stages['legacy'][2]=='UPDATE AI' and stages['offline'][2]=='TIMEOUT'
    assert stages['recover']==(9,11,"nil","SENT")
