-- Aggregate geometry and timing from the 5.7 recordings. World services,
-- rays and the input writer are simulated. No player names or live data.
local function test()
    local p=node({UserId=22,Parent=Players})
    -- INSERT VECTORS
    local now=2900
    os={clock=function()return now end}
    Vector3.zero=vec(0,0,0)
    local map=node({Parent=Workspace})
    GetCurrentMap=function()return map end
    RootNow=function()return a end
    GetHumanoid=function()return hum end
    a.Position,a.Size,a.Parent=vec(64.3,51.5,220.5),vec(2,2,1),LocalPlayer.Character
    a.CFrame,a.AssemblyLinearVelocity={LookVector=vec(-1,0,0)},Vector3.zero
    b.Position,b.Parent=vec(42,39,216),p.Character
    hum.RootPart,hum.Parent,hum.WalkSpeed=a,LocalPlayer.Character,16
    hum.Sit,hum.PlatformStand,hum.FloorMaterial=false,false,Enum.Material.WoodPlanks
    hum.GetState=function()return Enum.HumanoidStateType.Running end
    local user,visible,beast=false,false,true
    Ctl.On=function()return user end
    Fly.Active=false
    Workspace.Raycast=function()if not visible then return {Normal=vec(1,0,0),Distance=1} end end
    Players.GetPlayers=function()return {LocalPlayer,p} end
    Follow.Picking,Follow.Target,Follow.AutoFarm=false,nil,true
    AH.Down,AH.BusyFlag,AR.BusyFlag,TR.BusyFlag=none,false,false,false
    FH.MatchOn,FH.InMatchPlayer,FH.ApproachClear=yes,yes,yes
    FH.ActiveSurvivor=function(who)return who==p end
    FH.AmBeast=function()return beast end
    FH.True,FH.RefreshFilter,FH.VentBetween,FH.IsHacking,FH.IsWorking=none,none,none,none,none
    FH.Feet=function(_,r)return r.Position.Y-3 end
    CB.Active,CB.Mode=false,"off"
    Cmd.ActiveId,Cmd.round=nil,nil
    local calls,hits=0,0
    local realHit=Cmd.Hit
    Cmd.Hit=function(who,_,id,_,_,_,q)
        assert(who==p and Cmd.CanAct(id) and FH.Prio() and q.mode=="normal")
        hits+=1
    end
    local desk=node({Parent=map})
    Computers,Doors,ExitDoors={desk},{},{}
    IsRealComputer,FH.Done,FH.KeyboardLane=yes,none,yes
    FH.CompTriggers=function()return {{Parent=desk,Position=vec(3,51,165)}}end
    Follow.WalkTo=function(tok,goal,stop,abort)
        calls+=1
        assert(tok.ok() and goal() and not abort())
        now+=.06
        visible=true
        assert(abort(),"did not intercept during a patrol")
        return "abort"
    end
    Cmd.beastStep()
    user=true
    Cmd.beastStep()
    assert(hits<=1 and not Cmd.ActiveId)
    user=false
    local q=Cmd.round
    if q then
        q.mode,q.friend,q.readyAt="free",p,now+5
        CB.Token+=1
        Cmd.beastStep()
        assert(Cmd.round==q and q.mode=="free" and hits==1)
        q.mode,q.friend,q.readyAt="normal",nil,now+5
        Cmd.beastStep()
        assert(hits==2 and not Cmd.ActiveId)
        Follow.AutoFarm=false
        Cmd.beastStep()
        assert(hits==2)
    end
    print("PATROL",calls,"ACQUIRE",hits)
    Cmd.Hit=realHit
    beast,visible,Follow.AutoFarm=false,true,true
    -- Both open gate models remained when the game removed the levers.
    local gate=node({Parent=map,IsA=yes})
    local other=node({Parent=map,IsA=yes})
    local one=vec(-64.8,43.4,206.3)
    local two=vec(131.6,42.6,366.1)
    local stand=node({Position=vec(-54,39.7,205.8),Parent=gate})
    ExitDoors={gate,other}
    a.Position=vec(83.9,41.2,221.4)
    local open=true
    FH.ExitArea=function(obj)return obj==gate and one or two end
    FH.ExitDoorOpen=function()return open end
    FH.ExitTeamSignal,FH.ExitDanger,FH.ExitThreat,FH.BeastNearPoint,FH.BeastOnTheWay=none,none,none,none,none
    FH.ExitTeamPull=function()return 0 end
    FH.ExitPolicy=function()return true,1 end
    FH.ExitWaitExpired,FH.ExitTeamElsewhere,FH.ExitBeastClosing=none,none,none
    FH.Triggers,FH.ExitOpen,FH.MotionAvailable,FH.MotionValid=empty,yes,yes,yes
    FH.BackInLobby,FH.Prio,FH.InLobby=none,none,none
    FH.Ground=function(v)return v end
    local count,cross,first=0,0,nil
    Follow.WalkTo=function(_,goal,_,abort)
        assert(not abort())
        count+=1
        first=goal()
        a.Position=first
        return "arrived"
    end
    FH.ExitTraverse=function(_,state)
        assert(open and not state.stand and state.door==gate and state.openEntry)
        cross+=1
        return true
    end
    FH.PullExit=function()error("phantom lever")end
    AH.Active=false
    if FH.RememberEntry then FH.RememberEntry(gate,one,{stand}) end
    stand.Parent=nil
    local result=FH.ExitRoute(Follow.Token,{})
    if result=="escaped" then assert(first==stand.Position) end
    FH.ExitEntries=nil
    a.Position=vec(83.9,41.2,221.4)
    FH.ExitRoute(Follow.Token,{})
    open=false
    assert(FH.ExitRoute(Follow.Token,{})~="escaped" and count==cross)
    print("GATES",count,cross)
    -- Simulate a late controller zero and a MoveTo that clears analog input.
    local writer=0
    hum.Move=function(_,dir) hum.MoveDirection=dir end
    hum.MoveTo=function()writer+=1 hum.MoveDirection=Vector3.zero end
    FH.RecoveryAim=function(_,_,v)return v end
    FH.TryJump,FH.LaneRejected,FH.AwaitingFloorRoute,Follow.RescueControlled=none,none,none,none
    local lost,total=0,0
    for _,hz in ipairs({15,30,60,120}) do
        for _,token in ipairs({Follow.Token,{owner="command",hunt=true,ok=yes},{owner="evade",ok=yes},{owner="rescue",ok=yes}}) do
            FH.Motion={untilAt=0}
            a.Position=vec(0,3,0)
            a.AssemblyLinearVelocity=vec(16,0,0)
            for i=1,hz*2 do
                now+=1/hz
                local pt=a.Position+vec(6,0,0)
                if i==1 then FH.Move(token,hum,pt) end
                FH.GroundMoveStep(1/hz)
                if i%4==0 then FH.Move(token,hum,pt) end
                if i%7==0 then hum.MoveDirection=Vector3.zero end
                if FH.CheckDrive then FH.CheckDrive(1/hz) end
                if hum.MoveDirection.X<.9 then lost+=1 end
                total+=1
                a.Position+=hum.MoveDirection*(16/hz)
            end
            if FH.CheckDrive then
                hum.MoveDirection=Vector3.zero
                user=true FH.CheckDrive(1/hz) user=false
                assert(hum.MoveDirection.Magnitude==0)
                Follow.Held=true Follow.InputOwner=token
                FH.CheckDrive(1/hz)
                assert(hum.MoveDirection.Magnitude==0)
                Follow.Held,Follow.InputOwner=false,nil
                FH.ReleaseMotion(token,false)
                FH.CheckDrive(1/hz)
                assert(hum.MoveDirection.Magnitude==0)
            end
        end
    end
    print("DRIVE",total,"ZERO",lost,"WRITES",writer)
    a.Position=vec(14.7,25.9,46.6)
    a.AssemblyLinearVelocity=Vector3.zero
    FH.Motion={untilAt=0}
    FH.LaneRejected=function(r,pt)return pt.X<r.X-.1 end
    FH.ForwardLane=function(_,_,r,pt)return pt.Z>r.Position.Z+1 end
    Workspace.Raycast=function()return {Normal=vec(1,0,0)}end
    local tok=Follow.Token
    local sideways=0
    for i=1,3 do
        now+=.06
        local rejected=a.Position+vec(-4,0,0)
        if FH.Move(tok,hum,rejected) then
            local step=FH.Motion.aim-a.Position
            assert(step.Z>0 and math.abs(step.X)<.1)
            sideways+=1
        end
    end
    print("SIDE",sideways)
end
test()
