-- Exercise both clients at the boundary between room search and pursuit.
local function patrol()
    local p=node({UserId=22,Parent=Players})
    -- INSERT VECTORS
    local now=200
    os={clock=function()return now end}
    local map=node({Parent=Workspace})
    GetCurrentMap=function()return map end
    RootNow=function()return a end
    GetHumanoid=function()return hum end
    hum.WalkSpeed,hum.RootPart=16,a
    local comp,gate=node({Parent=map}),node({Parent=map})
    local point=vec(85,3,0)
    FH.Feet=function()return 0 end
    FH.IsWorking,FH.True,FH.VentBetween,FH.LaneRejected=none,none,none,none
    IsRealComputer,FH.KeyboardLane,FH.ApproachClear=yes,yes,yes
    FH.CompTriggers=function()return {{Parent=comp,Position=point}}end
    FH.Triggers=function()return {{Parent=gate,Position=vec(42,3,0)}}end
    FH.ExitArea=function()return vec(48,3,0)end
    Cmd.beastEligible,Cmd.visible=yes,yes
    local open
    FH.Done=function(c)assert(c==comp) return open end
    Computers,Doors,ExitDoors={comp},{},{gate}
    local seek=Cmd.lookout or Cmd.patrol
    local function run(case)
        now+=20
        open=case=="gate"
        local valid,observed=true,false
        local q={map=map,mode="normal",cool={}}
        a.Position,a.AssemblyLinearVelocity,a.CFrame=vec(0,3,0),vec(16,0,0),{LookVector=vec(1,0,0)}
        Cmd.MotionFor=function()return {ok=function()return valid end} end
        Cmd.beastPick=function()return observed and p or nil end
        local used
        Follow.WalkTo=function(tok,get,range,stop,opts)
            used=true
            local aim=get()
            assert(tok.hunt and aim.X==(open and 32 or 85))
            now+=.15
            assert(not stop())
            if case=="sight" then observed=true
            elseif case=="cancel" then valid=false
            elseif case=="stale" then
                observed=true
                now+=.16
                assert(stop())
                valid=false
                return "abort"
            elseif case=="timeout" then return "timeout"
            else
                a.Position=aim
            end
            now+=.15
            assert(stop())
            return "abort"
        end
        local target=seek(q,7,a)
        assert(used and (target==p)==(case=="sight"))
        local visited=q.checked or q.visited
        if case=="gate" then assert(visited[gate] and not visited[comp])
        elseif case=="arrive" then assert(visited[comp])
        elseif case=="timeout" then
            assert(q.checked and q.checked[comp]>now or q.blocked and q.blocked[comp]>now)
        else assert(not visited[comp]) end
    end
    for _,case in ipairs({"sight","gate","cancel","stale","arrive","timeout"}) do run(case) end
    print("LOOKOUT",6)
end
patrol()
