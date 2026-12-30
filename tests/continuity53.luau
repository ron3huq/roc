-- Render and planner operate on separate clocks.
local function run()
    local p=node({UserId=22,Parent=Players})
    -- INSERT VECTORS
    local now=100
    os={clock=function()return now end}
    hum.WalkSpeed,hum.RootPart,hum.FloorMaterial,hum.Sit,hum.PlatformStand=16,a,Enum.Material.Plastic,false,false
    hum.Parent,a.Parent,a.Size=LocalPlayer.Character,LocalPlayer.Character,vec(2,2,1)
    hum.GetState=function()return Enum.HumanoidStateType.Running end
    hum.MoveTo=none
    GetHumanoid=function()return hum end
    RootNow=function()return a end
    FH.Feet=function()return 0 end
    FH.MotionValid,FH.MotionAvailable=yes,yes
    FH.AmBeast,FH.TryJump,FH.IsWorking,FH.IsHacking,FH.True,FH.LaneRejected,FH.IsBad=none,none,none,none,none,none,none
    FH.VentBetween,Ctl.On,Fly.Active=none,none,false
    local input,blocked,token
    a.CFrame={LookVector=vec(1,0,0)}
    hum.Move=function(_,d) input=d end
    FH.ForwardLane=function(_,_,_,pt) return not blocked end
    local function step(dt,sign,why)
        input,blocked=nil,false
        a.Position,a.AssemblyLinearVelocity=vec(0,3,0),vec(16,0,0)
        local pt=vec(2,0,0)
        FH.ReleaseMotion(token,false)
        assert(FH.Move(token,hum,pt))
        local wp,nextWp={Position=pt},{Position=vec(2,0,6*sign)}
        if why=="jump" then nextWp.Action=Enum.PathWaypointAction.Jump end
        if why=="floor" then nextWp.Position=vec(2,6,6*sign) end
        if Follow.QueueTurn then Follow.QueueTurn(token,a,pt,wp,nextWp,0) end
        now+=why=="late" and .2 or dt
        a.Position=vec(2,3,0)
        blocked=why=="blocked"
        if why=="vent" then FH.VentBetween=yes end
        if why=="work" then FH.IsWorking=yes end
        if why=="manual" then Ctl.On=yes end
        if why=="replan" then FH.Motion.replanToken=token end
        if why=="precision" then FH.Motion.precision=true end
        if why=="rescue" then AR.KeyDown=true end
        FH.GroundMoveStep(dt)
        FH.IsWorking,Ctl.On,FH.VentBetween,AR.KeyDown=none,none,none,false
        return input and input.Z*sign>.99
    end
    local good,total,bad=0,0,0
    for _,tok in ipairs({Follow.Token,{owner="command",hunt=true,ok=yes},{owner="rescue",ok=yes},{owner="evade",ok=yes}}) do
        token=tok
        for _,dt in ipairs({1/60,1/30,.07,.12}) do
            for _,sign in ipairs({-1,1}) do
                total+=1
                if step(dt,sign) then good+=1 end
                for _,why in ipairs({"blocked","jump","floor","late","vent","work","manual","replan","precision","rescue"}) do
                    if step(dt,sign,why) then bad+=1 end
                end
            end
        end
    end
    print("TURNS",good,total,bad)
    if not Follow.Pocket then return end
    FH.ReleaseMotion(token,false)
    local goal=vec(15,3,0)
    local function probe()
        return Follow.Pocket(token,hum,a,goal,0,now)
    end
    -- The only way out initially points left. A streamed change blocks it.
    FH.ForwardLane=function(_,_,_,pt) return pt.Z>2 end
    Follow.PocketState=nil
    assert(not probe())
    now+=.4
    assert(probe().Z>2)
    now+=.04
    FH.ForwardLane=function(_,_,_,pt)return pt.Z< -2 end
    local alt=probe()
    assert(alt and alt.Z< -2)
    -- A single apparently clear lane never moves the root. Abandon it
    -- rather than issuing the same useless order indefinitely.
    Follow.PocketState=nil
    assert(not probe())
    for _=1,3 do
        now+=.4
        assert(probe().Z< -2)
    end
    now+=.4
    local _,_,enclosed=probe()
    assert(enclosed)
    for _,why in ipairs({"input","door","typing","air","work","ragdoll","exit"}) do
        now+=.42
        Ctl.On=why=="input" and yes or none
        Follow.DoorTraversal=why=="door" and {token=token} or nil
        FH.IsHacking=why=="typing" and yes or none
        hum.FloorMaterial=why=="air" and Enum.Material.Air or Enum.Material.Plastic
        FH.IsWorking=why=="work" and yes or none
        FH.True=why=="ragdoll" and yes or none
        FH.ExitTraversal=why=="exit" and {token=token} or nil
        assert(not probe(),why)
    end
    FH.ExitTraversal=nil
    FH.IsWorking,FH.True=none,none
    FH.CollisionBody=function()return .8,4,.1 end
    local normal=vec(0,1,0)
    Workspace.Blockcast=none
    for _,case in ipairs({"step","shaft","gap","ceiling","vent","belt","edge"}) do
        FH.VentBetween=case=="vent" and yes or none
        FH.BeltDirection=function()return case=="belt" and -1 or 0 end
        FH.TraversalSweep=function()return true,case=="ceiling" and {} or nil end
        Workspace.Raycast=function(_,pt)
            if case=="gap" and pt.X>4 and pt.X<5 then return nil end
            local floor=case=="shaft" and -8 or case=="edge" and pt.Z>.3 and -5 or -2
            return {Normal=normal,Position=vec(pt.X,floor,pt.Z)}
        end
        assert(Follow.LowStep(token,hum,a,vec(7,3,0),0)==(case=="step"),case)
    end
    print("SUPPORT",7)
    -- Prefer the unvisited end of a nearly symmetric pair of rooms.
    local map=node({Parent=Workspace})
    local left,right=node({Parent=map}),node({Parent=map})
    Computers,Doors,ExitDoors={left,right},{},{}
    IsRealComputer,FH.Done,FH.KeyboardLane,FH.ApproachClear=yes,none,yes,yes
    FH.CompTriggers=function(c)return {{Parent=c,Position=vec(c==left and -19 or 19,3,0)}} end
    local q={map=map}
    a.Position,a.AssemblyLinearVelocity=vec(0,3,0),vec(16,0,0)
    assert(Cmd.patrolGoal(q,a,now)==right)
    Cmd.visitArea(q,vec(19,3,0),now)
    assert(Cmd.patrolGoal(q,a,now+2)==left)
    assert(Cmd.patrolGoal(q,a,now+21)==right)
    for i=1,70 do Cmd.visitArea(q,vec(i*7,3,0),now+i) end
    assert(#q.trail==24)
    FH.ForwardLane=function(_,_,_,pt)return pt.Z< -5 end
    local lane=Cmd.sweep(q,a,now+100,token)
    assert(lane and lane.Z< -5)
    FH.ForwardLane=none
    assert(not Cmd.sweep(q,a,now+100,token))
    print("PATROL",6)
end
run()
