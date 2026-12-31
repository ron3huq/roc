-- Negative geometry, ownership, rescue handoff and patrol tests.
local function recovery()
    local p=node({UserId=22,Name="Alex",Parent=Players})
    -- INSERT VECTORS
    local now=200
    os={clock=function()return now end}
    local map=node({Parent=Workspace})
    hum.WalkSpeed,hum.RootPart,hum.FloorMaterial,hum.Sit,hum.PlatformStand=16,a,Enum.Material.Plastic,false,false
    a.Position,a.AssemblyLinearVelocity,a.CFrame=vec(0,3,0),vec(12,0,0),{LookVector=vec(1,0,0)}
    GetHumanoid=function()return hum end
    GetCurrentMap=function()return map end
    RootNow=function()return a end
    FH.True,FH.IsWorking,Ctl.On,FH.VentBetween,FH.LaneRejected=none,none,none,none,none
    FH.Feet=function()return 0 end
    local wall=vec(10,3,0)
    local tok={owner="evade",ok=yes}
    assert(FH.TraversalOwned(tok))
    Workspace.Raycast=function()return {Normal=vec(-1,0,0),Distance=1}end
    for _,reason in ipairs({"gap","jump","jump2","vent","rejected","air","lease"}) do
        FH.ForwardLane=function()return reason~="gap",reason:find("jump") and reason or nil end
        FH.VentBetween=function()return reason=="vent"end
        FH.LaneRejected=function()return reason=="rejected"end
        hum.FloorMaterial=reason=="air" and Enum.Material.Air or Enum.Material.Plastic
        Follow.Held=reason=="lease"
        assert(not Follow.Bypass(tok,hum,a,{},wall,wall,0,now),reason)
    end
    Follow.Held,FH.VentBetween,FH.LaneRejected=false,none,none
    FH.ForwardLane=yes
    local state={}
    local point=Follow.Bypass(tok,hum,a,state,wall,nil,0,now,vec(0,3,-10))
    assert(point and point.Z>0,"turned toward danger")
    assert(Follow.Bypass(tok,hum,a,state,nil,nil,0,now+0.05)==point)
    FH.VentBetween=yes
    assert(not Follow.Bypass(tok,hum,a,state,nil,nil,0,now+0.08),"vent streamed")
    FH.VentBetween=none
    local other={owner="rescue",ok=yes}
    assert(not Follow.Bypass(other,hum,a,state,nil,nil,0,now+0.09))
    assert(not Follow.CoastClear(tok,hum,a,wall,0))
    local n=0
    local bad={}
    FH.ForwardLane=function()n+=1 return false end
    for j=1,100 do assert(not Follow.Bypass(tok,hum,a,bad,wall,wall,0,now+j*0.01)) end
    assert(n<=70,n)
    print("blocked all sides, rejected, vent, air, input, no jump, threat and owner transfer ok",n)
    local trigger=node({Parent=map,Position=vec(30,3,0)})
    local raw=true
    AR.PendingPick={trig=trigger}
    AR.ThreatPreemptsRaw=function()return raw end
    FH.PodContactReady=none
    AH.Active,AH.BusyFlag,AH.State=true,true,"flee"
    AH.Eval=function()return {danger=false}end
    assert(AR.ThreatPreempts())
    raw=false
    now+=0.15
    assert(AR.ThreatPreempts(),"short occlusion")
    now+=0.35
    assert(not AR.ThreatPreempts(),"rescue blocked after safety")
    raw=true
    assert(AR.ThreatPreempts())
    raw=false
    now+=0.16
    FH.Flow.epoch+=1
    assert(not AR.ThreatPreempts(),"old actor blocked new rescue")
    raw=true
    assert(AR.ThreatPreempts())
    raw=false
    FH.PodContactReady=yes
    assert(not AR.ThreatPreempts(),"ignored safe pod")
    print("rescue handoff 3/3")
    -- The version with patrol history also runs this inspection test.
    if not Cmd.patrolGoal then return end
    local comp,door=node({Parent=map}),node({Parent=map})
    Computers,Doors,ExitDoors={comp},{door},{}
    IsRealComputer,FH.Done,FH.KeyboardLane,FH.ApproachClear=yes,none,yes,yes
    local chair={Parent=comp,Position=vec(7,3,0)}
    FH.CompTriggers=function()return {chair}end
    FH.DoorBounds=function()return vec(18,3,0)end
    FH.DoorGeom=function()return {Dir=vec(1,0,0),Center=vec(18,3,0),FloorY=0}end
    Workspace.Raycast=function(_,pt)return {Position=vec(pt.X,0,pt.Z),Normal=vec(0,1,0)}end
    local q={map=map}
    local nextGoal,watch=Cmd.patrolGoal(q,a,now)
    assert(q.visited[comp] and nextGoal==door and watch.X>18,"camped chair")
    q.visited={}
    chair.Position=vec(140,3,0)
    local id=11
    Cmd.MotionFor=function()return {ok=yes}end
    Cmd.beastPick=none
    Follow.WalkTo=function(_,goal,_,abort,opts)
        assert(opts.maxTime>7 and opts.maxTime<=22)
        now+=1
        assert(not abort())
        return "timeout"
    end
    Cmd.lookout(q,id,a)
    assert(not q.visited[comp] and q.blocked[comp]>now,"timeout recorded as visit")
    assert(Cmd.patrolGoal(q,a,now)==door)
    now+=6
    Follow.WalkTo=function(_,goal,_,abort)
        a.Position=vec(133,3,0)
        now+=1
        assert(abort(),"walked into desk")
        return "abort"
    end
    Cmd.lookout(q,id,a)
    assert(q.visited[comp]==now)
    FH.ApproachClear=none
    assert(not Cmd.inspected(a,chair.Position))
    print("Beast inspection, open aisle, cover rotation, timeout and revisit ok")
end
recovery()
