"""Build independently runnable recorders from pinned Classic and the current client."""
from pathlib import Path
import hashlib
import subprocess
from zipfile import ZipFile, ZipInfo, ZIP_DEFLATED

root = Path(__file__).resolve().parents[1]
version = "94076b1d2a4ce83b68c7f70efab877ce4a3db277"

def clients():
    original = subprocess.check_output(["git","show", version + ":v5"], cwd=root).decode()
    if hashlib.sha256(original.encode()).hexdigest() != "dba3fe5432617dc63657f4f6c250a332a55937e8768aed5b27e13bd409179043":
        raise RuntimeError("unexpected Classic baseline")
    # Preserve both comparison builds even while v5 advances.
    current = subprocess.check_output(["git","show","a6146e39db8afa1773fa3daae605e9e8635a2c1f:v5"],cwd=root).decode()
    def part(code,start,end):
        i=code.index(start)
        return code[i:code.index(end,i)]
    old=original
    for start,end in [
        ("function EM.Animator(hum)", "-- Normal speed of every track"),
        ("local crawlTrack, zeroVel, zeroAtt", "-- Both switches start on."),
    ]:
        old=old.replace(part(original,start,end),part(current,start,end),1)
    old=old.replace("-- ROC Classic 5.6 |", "-- ROC Classic 5.6 + Head |",1)
    assert (root/"classic56").read_text()==old
    return {"5.6":old,"5.7":current,"5.8":(root / "v5").read_text()}

def instrument(client,build):
    anchor="    unloaded = true\n    Hub.cancelHelp()"
    assert client.count(anchor)==1
    client=client.replace(anchor,"    unloaded = true\n    if DG.recorder then pcall(DG.recorder.close) end\n    Hub.cancelHelp()")
    recording=(root/"recorder/classic.luau").read_text()
    assert recording.count("__BUILD__")==1
    return client+"\n"+recording.replace("__BUILD__",build)

def package():
    files={}
    for build,client in clients().items():
        short=build.replace(".","")
        code=instrument(client,build)
        script=root/f"classic{short}_record"
        script.write_text(code)
        subprocess.run(["luau-compile","--null",script],check=True)
        files[script.name+".lua"]=code.encode()
    for name in ["CLASSIC.md","Replay.html","analyze.py"]:
        files[name]=(root/"recorder"/name).read_bytes()
    archive=root/"ROC_Classic_Recorders.zip"
    with ZipFile(archive,"w") as z:
        for name,data in files.items():
            entry=ZipInfo(name)
            entry.compress_type=ZIP_DEFLATED
            entry.external_attr=0o644<<16
            z.writestr(entry,data)
    with ZipFile(archive) as z:
        assert z.testzip() is None
        for name,data in files.items():
            assert z.read(name)==data
    print("verified",len(files),"files")
if __name__=="__main__":
    package()
