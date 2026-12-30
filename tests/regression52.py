"""Same fixture on the release and on the original controller."""
from run_transitions import harness, here
import sys
baseline = '--baseline' in sys.argv
source = sys.argv[-1] if len(sys.argv)>1 else here.parent/'v5'

def check(name,expected):
    result = harness((here/(name+'.luau')).read_text(), source).strip()
    print(result)
    if not baseline:
        assert result.split()==expected.split(),result

check('exit_rearm','REARM 96 96 24 8 8 0')
check('bend52','BENDS 64 64 0 0 0')
check('decision52','DECISIONS 10 8 4')
out=harness((here/'chase52.luau').read_text(),source).strip()
print(out)
if not baseline:
    assert len(out.splitlines())==7
    for row in out.splitlines():
        label,m,ok,n,worst,stops,hits,flips = row.split()
        assert ok==n and float(worst)>=6.5 and stops==hits==flips=='0'
if not baseline: check('handoff52','HANDOFF ok DEADEND ok')
if not baseline: check('crossing52','CROSSING 12')
