"""Validate the two standalone Lua clients and replay the same Live inputs on 5.4."""
from pathlib import Path
from run_transitions import here,harness
import argparse

parser=argparse.ArgumentParser()
parser.add_argument('--baseline',type=Path)
args=parser.parse_args()
source=args.baseline or here.parent/'v5'
classic=here.parent/'v5_classic'

for name in ('cycles55','walk55'):
    output=harness((here/(name+'.luau')).read_text(),source).strip()
    print(output,flush=True)
    if args.baseline:
        continue
    rows={k:values for k,*values in (r.split() for r in output.splitlines())}
    if name=='cycles55':
        assert rows['AISLE'][:3]==['96','96','0'] and float(rows['AISLE'][3])<=.35
        assert rows['CONTROLS']==['10'] and rows['NEWROOM']==['5','5']
        assert rows['RETURNS']==['2','2'] and rows['GATE']==['4','4'] and rows['CROSSING']==['10']
    else:
        assert rows['WALK'][:4]==['72','72','0','0'] and float(rows['WALK'][4])<4.5

if args.baseline:
    raise SystemExit
# Prove identical interaction bodies without imposing the Live navigation
# model on the older controller. Both files are standalone.
a,b=source.read_text(),classic.read_text()
for start,end in (('function FH.ComputerSlotTaken','function FH.PodContactReady'),
                  ('function Follow.Hold','function Follow.ActiveDoor'),
                  ('function FH.ExitSpan','-- Keep a short route history'),
                  ('function Cmd.capture','function Cmd.runnerLane')):
    section=a[a.index(start):a.index(end,a.index(start))].rstrip()
    assert section in b,start
print('Same PC interaction, hold, exit and pod confirmation bodies',flush=True)

# Keep the legacy dispatcher and steering tests separate. The shared cases
# still execute the full client, commands, PC interaction and gate handoff.
cases=(here/'v5_cases.luau').read_text()
for start,end in (('-- BEGIN Live follow dispatch','-- END Live follow dispatch'),
                  ('-- BEGIN Live path and pace','-- END Live path and pace')):
    assert cases.count(start)==cases.count(end)==1
    cases=cases[:cases.index(start)]+cases[cases.index(end):]
cases=cases.replace('-- END Live follow dispatch',(here/'classic55.luau').read_text())
shared=harness(cases,classic)
assert 'unload ok' in shared and '[Follow] loi' not in shared
print('Classic shared scenarios',shared.count(' ok'),flush=True)
for name in ('exit_rearm','route_playback','emote54','help54','delivery'):
    report=harness((here/(name+'.luau')).read_text(),classic).strip()
    if name=='route_playback':
        rows=[r.split() for r in report.splitlines()]
        assert len(rows)==12 and all(row[3:9]==['8','8','0','0','0','0'] for row in rows),report
        report='WALK 96 96'
    elif name=='delivery':
        assert report.splitlines()[-1].split()==['recover','9','11','nil','SENT']
        report='DELIVERY OK'
    else:
        expected={'exit_rearm':'REARM 96 96 24 8 8 0','emote54':'WORSHIP 96 NECK 69 RENDER OK','help54':'HELP 22'}
        assert report.split()==expected[name].split(),report
    print('Classic',*report.split(),flush=True)
for script in (classic,source):
    report=harness((here/'patrol55.luau').read_text(),script)
    assert report.split()==['LOOKOUT','6']
    print(script.name,*report.split(),flush=True)
