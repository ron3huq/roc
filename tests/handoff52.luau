local function handoff()
    local p=node({UserId=22,Name="Sam",Parent=Players})
    -- INSERT VECTORS
    local now=210
    os={clock=function()return now end}
    local map=node({Parent=Workspace})
    local door=node({Parent=map})
    local comp=node({Parent=map})
    local tok={owner="command",hunt=true,ok=yes}
    a.Position,a.AssemblyLinearVelocity,a.CFrame=vec(0,3,0),vec(16,0,0),{LookVector=vec(1,0,0)}
    hum.RootPart,hum.WalkSpeed,hum.FloorMaterial=a,16,Enum.Material.Plastic
    GetHumanoid=function()return hum end
    RootNow=function()return a end
    GetCurrentMap=function()return map end
    FH.Feet=function()return 0 end
    FH.ApproachClear,FH.MotionValid,FH.MotionAvailable,Follow.GoalOnFloor=yes,yes,yes,yes
    FH.VentBetween,FH.LaneRejected,FH.True,FH.IsWorking,FH.IsBad,FH.RefreshFilter=none,none,none,none,none,none
    Ctl.On,Fly.Active=none,false
    Doors,ExitDoors,Computers={door},{},{comp}
    FH.DoorBounds=function()return vec(0,3,0)end
    FH.DoorGeom=function()return {Center=a.Position,Dir=vec(1,0,0),FloorY=0}end
    FH.DoorBlocked=none
    AH.Active=true
    AH.Eval=function()return {pos=vec(-8,3,0),vel=vec(0,0,0)}end
    local closed=false
    FH.ForwardLane=function(_,_,root,pt)return not closed end
    assert(Follow.ClearThreshold(tok,hum,a).X>4)
    closed=true
    assert(not Follow.ClearThreshold(tok,hum,a))
    closed=false
    FH.DoorBlocked=yes
    assert(not Follow.ClearThreshold(tok,hum,a))
    FH.DoorBlocked=none
    ExitDoors={door}
    assert(not Follow.ClearThreshold(tok,hum,a))
    -- Never suppress a gate re-entry, nor hold a heading into a new wall.
    local m={token=tok,hum=hum,taskId=1}
    Workspace.Raycast=none
    FH.FlipState=nil
    FH.FlipGuard(m,a,vec(6,0,0))
    now+=.1
    assert(FH.FlipGuard(m,a,vec(-6,0,0)).X<0)
    now+=.1
    closed=true
    assert(FH.FlipGuard(m,a,vec(6,0,0)).X>0)
    closed=false
    FH.ExitTraversal={root=a,token=tok}
    assert(FH.FlipGuard(m,a,vec(-6,0,0)).X<0)
    FH.ExitTraversal=nil
    -- A lateral lead would run into the frame. The sightline is still open.
    local aim
    b.Position,b.AssemblyLinearVelocity=vec(14,3,0),vec(0,0,13)
    FH.Move=function(_,_,point)aim=point return true end
    FH.TraversalLane=function(_,_,_,pt)return math.abs(pt.Z)<.1 end
    Follow.ActiveEscape=none
    Cmd.runnerStep=none
    assert(Cmd.pursue(tok,{auto=true,seen=true},a,b,vec(14,3,4),now))
    assert(aim.X>0 and aim.Z==0)
    local visible=true
    Cmd.visible=function()return visible end
    local chase={auto=true}
    assert(Cmd.observe(chase,a,b,now))
    visible=false
    b.Position=vec(80,3,-15)
    assert(not Cmd.observe(chase,a,b,now+.1) and chase.corner.Z>0 and chase.corner.X==14)
    b.Position=vec(65,3,44)
    assert(not Cmd.observe(chase,a,b,now+.5) and chase.corner.X==14)
    visible=true
    assert(Cmd.observe(chase,a,b,now+.7) and not chase.corner)
    -- Classic uses Cmd.lookout. patrol55 covers its patrol-to-chase handoff.
    if Cmd.patrol then
        Cmd.patrolGoal=function()return comp,vec(25,3,0)end
        Cmd.MotionFor=function()return tok end
        Cmd.beastPick=function()return p end
        Cmd.beastEligible=yes
        Follow.WalkTo=function(_,_,_,stop)
            now+=.11
            assert(stop())
            return "abort"
        end
        assert(Cmd.patrol({},3,a)==p)
        visible=false
        assert(not Cmd.patrol({},3,a))
    end
    -- React to a wall appearing during an unstick. Never walk back to
    -- a passed aim nor continue to call Move for the whole recovery timer.
    FH.Seg=function()return 0 end
    local calls=0
    FH.Move=function(_,_,point)
        assert(not closed and point.X>a.Position.X)
        calls+=1
        return true
    end
    task.wait=function(dt) now+=dt closed=true end
    FH.Unstick(hum,a,tok,vec(25,3,0),.45)
    assert(calls==1)
    print("HANDOFF","ok")
end
handoff()

local function deadEnd()
    local p=node({UserId=22,Parent=Players})
    -- INSERT VECTORS
    local now=100
    os={clock=function()return now end}
    a.Position=vec(0,3,0)
    hum.FloorMaterial,hum.WalkSpeed=Enum.Material.Plastic,16
    RootNow=function()return a end
    GetHumanoid=function()return hum end
    FH.MotionValid,FH.MotionAvailable=yes,yes
    FH.Feet=function()return 0 end
    FH.IsWorking,FH.ExitPriority,FH.LaneRejected,FH.VentBetween,AH.PodsPending,AH.Down=none,none,none,none,none,none
    AH.Eval=function()return {danger=true,pos=vec(-10,3,0),dist=10}end
    AH.PickFlee=function()return vec(42,3,0)end
    Doors={}
    FH.Ground=function(pos)return pos,{Normal=vec(0,1,0)}end
    FH.ApproachClear=function(_,pt)return pt.Z>2 end
    FH.ForwardLane=function(_,_,_,pt)return pt.Z>2 end
    local tries,first=0,nil
    Follow.WalkTo=function(_,goal,_,abort)
        tries+=1
        if tries==1 then
            first=goal()
            assert(first.Z>2,"chose a long blocked ray over a clear first leg")
        else assert((goal()-first).Magnitude>6,"retried a stationary route") end
        assert(not abort())
        now+=.6
        assert(abort(),"did not yield after losing progress")
        return "abort"
    end
    local state,tok={}, {owner="evade",ok=yes}
    AH.PathEscape(tok,state)
    AH.PathEscape(tok,state)
    assert(tries==2)
    print("DEADEND","ok")
end
deadEnd()
