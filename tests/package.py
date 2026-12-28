"""Rebuild the Windows archive, then exercise the extracted copy."""
from pathlib import Path
from tempfile import TemporaryDirectory
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo
import subprocess
import sys

root=Path(__file__).resolve().parents[1]
base=root/"local_chat"
# Never package private chat logs, platform-tools, or overwrite a saved ADB port.
names="""README.md Start_AI.bat Connect_MuMu.bat Try_AI.bat
server.py launcher.py dialogue.py conversation.py continuity.py try_chat.py response_ranker.py
response_weights.json.gz examples.jsonl places.json countries-LICENSE.txt
test_chat.py test_dialogue.py test_conversation.py""".split()
files={name:base/name for name in names}
files.update({"v5.lua":root/"v5","mumu_port.example.txt":base/"mumu_port.txt"})
with TemporaryDirectory() as tmp:
    path=Path(tmp)/"ROC_AI_60s.zip"
    extracted=Path(tmp)/"extracted"
    recorder=root/"recorder"
    standalone=Path(tmp)/"v5_record.lua"
    standalone.write_bytes(b"-- ROC local record v2\n"+(root/"v5").read_bytes()+b"\n"+(recorder/"session.luau").read_bytes())
    files["v5_record.lua"]=standalone
    (root/"v5recordautohop").write_bytes(standalone.read_bytes())
    for name in ("Replay.html","GUIDE.md","analyze.py"):
        files[name]=recorder/name
    with ZipFile(path,"w",ZIP_DEFLATED) as archive:
        for name,source in sorted(files.items()):
            entry=ZipInfo(name)
            entry.compress_type=ZIP_DEFLATED
            entry.external_attr=0o644<<16
            archive.writestr(entry,source.read_bytes())
    with ZipFile(path) as archive:
        if archive.testzip() or set(archive.namelist())!=set(files):
            raise RuntimeError("corrupt or incomplete archive")
        for name,source in files.items():
            if archive.read(name)!=source.read_bytes():
                raise RuntimeError("wrong file "+name)
        archive.extractall(extracted)
    subprocess.run([sys.executable,"-B","-m","unittest"],cwd=extracted,check=True)
    subprocess.run(["luau-compile","--null","v5.lua","v5_record.lua"],cwd=extracted,check=True)
    (root/path.name).write_bytes(path.read_bytes())
    print(f"Verified {len(files)} files in {path.name}")
