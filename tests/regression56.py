"""Classic-specific movement and input tests. No Roblox instance or network."""
from run_transitions import here, harness
for name,expected in {
    "emotes57":"CHARACTER 69 POSES 60 WORSHIP 16",
    "movement56":"PACE 4050 0 HANDOFF 24 LOBBY 1",
    "beast56":"VAULT 13 SWING 8 ROPE 400 600 CANCEL 5 SIGHT 1",
    "hide56":"CORNERS 10 PC RELEASE 1",
    "patrol55":"LOOKOUT 6",
}.items():
    report=harness((here/(name+".luau")).read_text()).strip()
    print(report,flush=True)
    assert report.split()==expected.split(),report
for name in ("aisle56","walk55"):
    result=harness((here/(name+".luau")).read_text()).strip()
    print(result,flush=True)
    values=result.split()
    if name=="aisle56":
        assert values[:4]==["AISLE","96","96","0"] and float(values[4])<=.35 and values[5:]==["CONTROLS","10"]
    else:
        assert values[:5]==["WALK","72","72","0","0"] and float(values[5])<4.5
# Reuse the floor, simulated actuator and clock from the shared route fixture.
prefix=(here/"route_playback.luau").read_text().split("    local function run(tok,vary,object)")[0]
body=(here/"long56.luau").read_text().replace("-- INSERT PLAYBACK",prefix)
report=harness(body).strip()
print(report,flush=True)
assert report.split()=="LONG 8 STOPS 0 TIMEOUT 1".split(),report
