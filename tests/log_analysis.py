"""Test the packaged analyzer on out-of-order, partial and discontinuous traces."""
import csv
import json
import sys
import tempfile
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/"recorder"))
from analyze import analyze


def track(t,x,act):
    return dict(t=t,k="tracks",d=[[who,role,x,0,0,1,0,0,0,0,1,"Running",10,0,act]
                                    for who,role in (("me","survivor"),("P1","beast"))])


def write(folder,slot,number,start,data,damage=False):
    h=dict(t=start,k="header",map="Mall",mode="follow",schema=1,session="a",serial=number,round=4)
    text="".join(json.dumps(row)+"\n" for row in [h]+data)
    (folder/f"part_{slot:03}.jsonl").write_text(text+("{" if damage else ""),encoding="utf8")


with tempfile.TemporaryDirectory() as tmp:
    d=Path(tmp)
    write(d,192,192,0,[track(i/5,i%2*2,"reverse" if i else "start") for i in range(8)])
    write(d,1,193,1.55,[track(1.6,4,"turn"),track(1.8,200,"discontinuity"),track(2,202,"takeoff"),
                         dict(k="marker",t=2.1,d={}),dict(k="stall",t=2.2,d={"p":[5,0,3]})],True)
    assert analyze(d)==(2,4)
    def read(name):
        with (d/name).open(encoding="utf-8-sig") as f:
            return list(csv.DictReader(f))
    stats=read("movement.csv")
    assert len(stats)==4 and stats[0]["file"]=="part_192.jsonl"
    assert stats[2]["studs"]=="4.0" and stats[2]["takeoffs"]=="1"
    assert {row["reason"] for row in read("review.csv")}=={"marker","stall","invalid JSON line","check oscillation"}
    assert {row["group"] for row in read("zones.csv")}=={"follow","peer"}
    print("log analysis, same-session continuity, ring wrap, separated roles, bad lines and sudden changes ok")

    def sample(t,x,air=0):
        return [t,8,x,0,8,0,0,1,0,1,0,air,1]
    write(d,2,194,3,[dict(k="cadence",t=3.02,d=[sample(3,1),sample(3.01,0)])])
    write(d,3,195,3.02,[
        dict(k="cadence",t=3.08,d=[sample(3.0183,1),sample(3.03,-1),sample(3.04,1,1),sample(3.05,-1)]),
        dict(k="round",t=3.09,d={"map":"Airport"}),
        dict(k="cadence",t=3.2,d=[sample(3.10,1),sample(3.12,0),sample(3.45,1)])])
    assert analyze(d)==(4,6)
    issues=read("review.csv")
    assert [i["reason"] for i in issues[4:]]==["brief input gap","input reversed"]
    assert issues[4]["detail"].startswith("8 ms")
    print("cadence across parts, 8 ms interruption, reversal, takeoff and round boundaries ok")
