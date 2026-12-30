from pathlib import Path
from tempfile import NamedTemporaryFile
import sys, subprocess
here=Path(__file__).resolve().parent
def harness(body,script=None):
    vectors=(here/'v5_cases.luau').read_text().split('-- BEGIN replay vectors')[1].split('-- END replay vectors')[0]
    with NamedTemporaryFile('w',suffix='.luau') as f:
        f.write('\n'.join([(here/'roblox_mock.luau').read_text(),Path(script or here.parent/'v5').read_text(),
                            body.replace('-- INSERT VECTORS',vectors)]))
        f.flush()
        return subprocess.check_output(['luau',f.name],text=True,timeout=18)
if __name__=='__main__':
    print(harness((here/'transitions.luau').read_text(),*sys.argv[1:]))
