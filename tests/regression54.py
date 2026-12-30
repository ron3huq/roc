"""Run Live 5.4 emote, manual input and opt-in server simulations."""
from run_transitions import harness, here

for name,expected in (("emote54","WORSHIP 96 NECK 69 RENDER OK"),
                      ("help54","HELP 22"),("server54","SERVER OK")):
    fixture=(here/(name+".luau")).read_text()
    if name=="server54":
        fixture=fixture.replace("-- INSERT SERVER",(here.parent/"server/SilentHelp.luau").read_text())
    result=harness(fixture).strip()
    print(result,flush=True)
    assert result.split()==expected.split(),result
