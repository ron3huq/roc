from pathlib import Path
from run_transitions import here,harness
from tempfile import TemporaryDirectory
import sys,subprocess
sys.path.insert(0,str(here.parent / "recorder"))
from build_classic import clients, instrument, root
def run(name,source):
    try:
        return harness((here/(name+'.luau')).read_text(),source).strip()
    except subprocess.CalledProcessError as err:
        print(err.output[-450:])
        raise

with TemporaryDirectory() as path:
    for ver,code in clients().items():
        artifact=root/("classic"+ver.replace(".","")+"_record")
        assert artifact.read_text()==instrument(code,ver),"rebuild classic recorders"
        plain=Path(path)/"client"
        plain.write_text(code)
        result=run('emotes57',plain)
        assert result.split()=='CHARACTER 69 POSES 60 WORSHIP 16'.split(),result
        marker="-- Appended inside the client scope"
        script=artifact.read_text()
        assert script.count(marker)==1
        plain.write_text(script.replace(marker,(here/"classic_disk.luau").read_text()+marker))
        result=run('recorder57',plain)
        print(result)
        assert result.split()==f"REC {ver} SOURCES 2 RING 96 RETRY OK".split()
result=run("follow57",root/"v5")
print(result)
assert result.split()=="DOWN 3 STATES 9 PACKETS 59".split()
vault=(here/'vault57.luau').read_text()
geo=(here/'beast56.luau').read_text()
vault=vault.replace('    -- INSERT GEOMETRY',geo[:geo.index('    for _,case')])
vault=vault.replace('        -- INSERT CASE',geo[geo.index('        now+=3'):geo.index('        local ok,landing')])
result=harness(vault).strip()
print(result)
assert result.split()=="FOLLOW VAULT 3 BLOCK 8".split()
door=(here/'cycles55.luau').read_text()
report=harness(door[:door.index('    local bad,found,total')]+door[door.index('    local map=node'):door.index('    local cleared=0')]+'end\nrun()').strip()
print(report)
assert report.split()=="NEWROOM 5 5 RETURNS 2 2".split()
