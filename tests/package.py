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
live.py launcher.py try_chat.py context.json turns.json intent.json situations.py test_boundaries.py test_live.py test_situations.py""".split()
files={name:base/name for name in names}
files.update({"REPORT.md":root/"LIVE55.md","v5.lua":root/"v5","mumu_port.example.txt":base/"mumu_port.txt"})
files["v5_classic.lua"]=root/"v5_classic"
files["server/SilentHelp.luau"]=root/"server/SilentHelp.luau"
with TemporaryDirectory() as tmp:
    path=Path(tmp)/"ROC_AI_60s.zip"
    extracted=Path(tmp)/"extracted"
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
    for client in ("v5.lua","v5_classic.lua"):
        subprocess.run(["luau-compile","--null",client],cwd=extracted,check=True)
    subprocess.run(["luau-compile","--null","server/SilentHelp.luau"],cwd=extracted,check=True)
    (root/path.name).write_bytes(path.read_bytes())
    print(f"Verified {len(files)} files in {path.name}")
