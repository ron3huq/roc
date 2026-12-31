local function hazards()
    local p=node({UserId=22,Parent=Players})
    -- INSERT VECTORS
    local now=100
    os={clock=function() return now end}
    local map=node({Parent=Workspace})
    GetCurrentMap=function()return map end
    Players.GetPlayers=function() return {LocalPlayer,p} end
    RootNow=function() return a end
    GetHumanoid=function() return hum end
    a.Position,a.AssemblyLinearVelocity=vec(0,3,0),vec(0,0,0)
    b.Position,b.AssemblyLinearVelocity,b.CFrame=vec(-14,3,6),vec(16,0,0),{LookVector=vec(1,0,0)}
    hum.RootPart,hum.Health=a,100
    FH.True=function(pl,k)return pl==p and k==FH.BEASTN end
    FH.RefreshFilter,FH.DoorOf,FH.VentBetween,FH.Stat=none,none,none,none
    FH.MatchOn,FH.ActiveSurvivor=yes,yes
    AH.RoundStep,AH.RescueContext,AH.NoteMeet,AH.SeerActive,AH.ChatFreeRound=none,none,none,none,none
    local edge=-4
    -- At z=3 the original sightline hits the short wall at x=-7.
    -- The Beast can pass the end at x=-4 without crossing that wall.
    Workspace.Raycast=function(_,pt,dir)
        if math.abs(dir.Z)<.001 then return end
        local t=(3-pt.Z)/dir.Z
        if t>=0 and t<=1 and pt.X+dir.X*t<=edge then return {Instance=map} end
    end
    local function sample()
        now+=1
        AH.ResetThreat()
        return AH.Eval()
    end
    local e=sample()
    assert(e.cutIn and e.danger and not AH.BeastMotion[p].seenAt,"no early corner signal")
    edge=100
    now+=.03
    assert(not AH.Eval().danger,"sealed wall")
    edge=-4
    b.AssemblyLinearVelocity=vec(-15,0,0)
    assert(not sample().danger,"walking away")
    b.AssemblyLinearVelocity=vec(16,0,0)
    b.Position=vec(-14,16,6)
    assert(not sample().danger,"another floor")
    b.Position=vec(-14,3,6)
    AH.ChatFreeRound=yes
    assert(not sample().danger,"free round")
    AH.ChatFreeRound=none
    AH.RescueContext=yes
    assert(not sample().danger,"prediction overrode rescue")
    AH.RescueContext=none
    FH.VentBetween=yes
    assert(not sample().danger,"vent")
    FH.VentBetween=none
    b.AssemblyLinearVelocity=vec(0,0,0)
    assert(not sample().danger)
    for i=1,2 do
        now+=.03
        b.Position+=vec(.48,0,0)
        e=AH.Eval()
    end
    assert(e.danger and e.cutIn and math.abs(e.vel.X-16)<.01,"lost velocity at 30ms intervals")
    -- Two crossing paths, neither actor moving head on.
    assert(AH.cutIn(vec(-12,3,8),vec(16,0,0),a.Position,vec(0,0,10)))
    Workspace.Raycast=function(_,pt,dir)
        if pt.X< -8 and pt.X+dir.X>=-8 then return {Instance=map} end
    end
    assert(not AH.cutIn(vec(-12,3,8),vec(16,0,0),a.Position,vec(0,0,10)))
    local t={owner="evade",ok=yes}
    local fled=0
    AH.Eval=function()return e end
    AH.SetState,AH.PodsPending,AH.Down,FH.ExitPriority,FH.Prio,Ctl.On=none,none,none,none,none,none
    FH.MotionAvailable=yes
    AH.Cool=0
    Follow.InputOwner,Follow.Held=Follow.Token,"key"
    FH.MarkWork(Follow.Token,"hack")
    FH.True=function(pl,k)return pl==LocalPlayer and k==FH.HACK_TYPING end
    AH.Go=function(tok)
        assert(AH.BusyFlag and not Follow.Held and not Follow.InputOwner)
        assert(not FH.IsHacking(tok))
        fled+=1
    end
    AH.Step(t)
    assert(fled==1 and not AH.BusyFlag)
    now+=.5
    assert(FH.IsHacking(t))
    print("CORNERS",10,"PC RELEASE",fled)
end
hazards()
