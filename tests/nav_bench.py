"""Compare CPU time in a deterministic planner microbenchmark, not engine FPS."""
from run_transitions import harness,here
from pathlib import Path
import sys

BENCH=r'''
local function sampleNav()
    local p=node({UserId=22,Name="B_2",DisplayName="Sam",Parent=Players})
    -- INSERT VECTORS
    FH.Profile=none
    local up=vec(0,1,0)
    local deck={Anchored=true,IsA=function(_,k)return k=="BasePart"end}
    local support={Position=vec(0,0,0),Normal=up,Instance=deck}
    local rays=0
    Workspace.Raycast=function()
        rays+=1
        return support
    end
    local from,to=vec(0,0,0),vec(12,0,0)
    local results={}
    for _,speed in ipairs({0,-9,9}) do
        deck.AssemblyLinearVelocity=vec(speed,0,0)
        local times={}
        local accepted=0
        rays=0
        for batch=1,41 do
            local start=os.clock()
            for _=1,100 do
                if FH.Line(from,to,0,0) then accepted+=1 end
            end
            if batch>1 then table.insert(times,(os.clock()-start)*10000) end
        end
        table.sort(times)
        print("SEGMENT",speed,accepted,4100,"rays",rays,"us/call p50",math.floor(times[20]*100)/100,
            "p95",math.floor(times[38]*100)/100)
        if FH.BeltDirection then
            assert(accepted==(speed<0 and 0 or 4100))
            assert(rays==(speed<0 and 4100 or 16400))
        end
    end
end
sampleNav()
'''
if __name__=='__main__':
    for source in sys.argv[1:] or ['v5']:
        print(Path(source).name)
        for line in harness(BENCH,source).splitlines():
            if line.startswith("SEGMENT"):
                print(line)
