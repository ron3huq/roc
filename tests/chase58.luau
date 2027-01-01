-- Drive the real dispatcher, visible target selection, pursuit loop,
-- lease handoff and release. Substitute only the environment and actuators.
local function run()
    local p=node({UserId=22,Parent=Players})
    -- INSERT VECTORS
    local now=100
    os={clock=function()return now end}
    Vector3.zero=vec(0,0,0)
    local map=node({Parent=Workspace})
    GetCurrentMap=function()return map end
    RootNow=function()return a end
    GetHumanoid=function()return hum end
    a.Position,a.Size,a.Parent=vec(0,3,0),vec(2,2,1),LocalPlayer.Character
    a.CFrame,a.AssemblyLinearVelocity={LookVector=vec(1,0,0)},Vector3.zero
    b.Position,b.Parent=vec(30,3,0),p.Character
    hum.RootPart,hum.Parent,hum.WalkSpeed=a,LocalPlayer.Character,17
    hum.Sit,hum.PlatformStand,hum.FloorMaterial=false,false,Enum.Material.Plastic
    hum.MoveDirection=Vector3.zero
    hum.GetState=function()return Enum.HumanoidStateType.Running end
    hum.MoveTo=none
    hum.Move=function(_,v)hum.MoveDirection=v end
    local active,manual=true,false
    Ctl.On=function()return manual end
    Workspace.Raycast=none
    Players.GetPlayers=function()return {LocalPlayer,p} end
    Follow.Picking,Follow.Target,Follow.AutoFarm=false,nil,true
    AH.Down,AH.BusyFlag,AR.BusyFlag,TR.BusyFlag=none,false,false,false
    FH.MatchOn,FH.InMatchPlayer,FH.ApproachClear=yes,yes,yes
    FH.ActiveSurvivor=function(who)return who==p and active end
    FH.AmBeast=yes
    FH.True,FH.RefreshFilter,FH.VentBetween,FH.IsHacking,FH.IsWorking=none,none,none,none,none
    FH.Feet=function()return 0 end
    FH.ForwardLane,FH.TraversalLane=yes,yes
    FH.RecoveryAim=function(_,_,pt)return pt end
    FH.TryJump,FH.LaneRejected,FH.AwaitingFloorRoute,Follow.RescueControlled=none,none,none,none
    CB.Active,CB.Mode=false,"off"
    Cmd.ActiveId,Cmd.round=nil,nil
    local count,stops,clicks=0,0,0
    Cmd.runnerStep,Cmd.Face,Cmd.crossBarrier=none,none,none
    Cmd.Click=function()clicks+=1 end
    Follow.WalkTo=function()error("should run straight on clear ground")end
    task.wait=function(dt)
        dt=dt or 1/60
        count+=1
        FH.GroundMoveStep(dt)
        if hum.MoveDirection.X<.8 then stops+=1 end
        a.AssemblyLinearVelocity=hum.MoveDirection*17
        a.Position+=a.AssemblyLinearVelocity*dt
        now+=dt
        if clicks>0 or count>150 then manual=true end
    end
    Cmd.beastStep()
    assert(clicks==1 and count<150 and stops==0 and a.Position.X>23,"bad pursuit "..count.."/"..stops.."/"..clicks)
    assert(not Cmd.ActiveId and not Cmd.autoId and not FH.Motion.token)
    local last=count
    Cmd.beastStep()
    assert(last==count,"manual input lost")
    manual=false
    local q=Cmd.round
    q.focus=nil
    b.Position=a.Position+vec(-13,0,0)
    assert(not Cmd.beastPick(q,a,now))
    local realType=typeof
    typeof=function(v)return type(v)=="table" and rawget(v,"Magnitude") and "Vector3" or realType(v)end
    Workspace.CurrentCamera={CFrame={Position=a.Position+vec(8,3,0),LookVector=vec(-1,0,0)}}
    assert(Cmd.beastPick(q,a,now)==p)
    Workspace.Raycast=function()return {Distance=1} end
    assert(not Cmd.beastPick(q,a,now),"solid wall")
    Workspace.Raycast=none
    q.cool[p]=now+1.2
    q.blockedChase={[p]=q.cool[p]}
    assert(Cmd.beastPick(q,a,now)==p)
    active=false
    assert(not Cmd.beastPick(q,a,now))
    local tok={owner="command",hunt=true,ok=yes}
    a.AssemblyLinearVelocity=Vector3.zero
    FH.ForwardLane=function(_,_,r,pt,d)
        return d<3 and pt.Z-r.Position.Z>2 and math.abs(pt.X-r.Position.X)<.1
    end
    local leg=Cmd.sweep(q,a,now,tok)
    assert(leg and leg.Z-a.Position.Z>2)
    FH.VentBetween=yes
    assert(not Cmd.sweep(q,a,now,tok),"vent used as fallback")
    print("INTERCEPT",clicks,"STOPS",stops,"CAMERA",4,"SHORT",2)
end
run()
