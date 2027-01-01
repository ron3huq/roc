"""Compare the same simulated late input, pursuit and exit failures across releases."""
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory
from run_transitions import here, harness

root=here.parent
fixture=(here/"field58.luau").read_text()
with TemporaryDirectory() as tmp:
    old=Path(tmp)/"classic57"
    old.write_bytes(subprocess.check_output(["git","show","a6146e39db8afa1773fa3daae605e9e8635a2c1f:v5"],cwd=root))
    for version,script,expected in [
        ("5.7",old,"PATROL 0 ACQUIRE 0 GATES 0 0 DRIVE 1800 ZERO 484 WRITES 292 SIDE 0"),
        ("5.8",root/"v5","PATROL 1 ACQUIRE 2 GATES 2 2 DRIVE 1800 ZERO 0 WRITES 16 SIDE 3"),
    ]:
        observed=" ".join(harness(fixture,script).split())
        print(version,observed)
        assert observed==expected,observed
report=" ".join(harness((here/"chase58.luau").read_text()).split())
print(report)
assert report=="INTERCEPT 1 STOPS 0 CAMERA 4 SHORT 2",report
for name in ("classic56","v5"):
    src=(root/name).read_text()
    assert "DG.recorder" not in src and "ROC_Recorder" not in src
    subprocess.run(["luau-compile","--null",root/name],check=True)
