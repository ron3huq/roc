local function scenario()
    local p=node({UserId=22,Name="Alex",Parent=Players})
    -- INSERT VECTORS
    local now=100
    os={clock=function()return now end}
    local map=node({Parent=Workspace})
    GetCurrentMap=function()return map end
    RootNow=function()return a end
    GetHumanoid=function()return hum end
    a.Position,a.Size,a.Parent=vec(0,3,0),vec(2,2,1),LocalPlayer.Character
    b.Position,b.Parent=vec(24,3,0),p.Character
    a.CFrame,b.CFrame={LookVector=vec(1,0,0)},{LookVector=vec(1,0,0)}
    a.AssemblyLinearVelocity,b.AssemblyLinearVelocity=vec(16,0,0),vec(16,0,0)
    hum.Parent,hum.Sit,hum.PlatformStand=LocalPlayer.Character,false,false
    hum.RootPart,hum.WalkSpeed,hum.MoveDirection=a,16,vec(1,0,0)
    hum.FloorMaterial,hum.UseJumpPower,hum.JumpPower=Enum.Material.Plastic,true,50
    local body=Enum.HumanoidStateType.Running
    p.Character.FindFirstChildOfClass=function()return {Health=100,GetState=function()return body end}end
    local rag,cap=false,false
    FH.True=function(who,flag)return who==p and (flag==FH.RAG and rag or flag==FH.CAP and cap)end
    FH.Stat,FH.IsWorking,FH.IsHacking,FH.AmBeast,FH.ExitOpen,FH.BackInLobby=none,none,none,none,none,none
    FH.InMatchPlayer,FH.MatchOn,FH.MotionAvailable,FH.MotionValid=yes,yes,yes,yes
    FH.HealthFraction=function()return 1 end
    FH.Feet=function()return 0 end
    FH.SampleWorld=function()return {epoch=FH.Flow.epoch,role="survivor"}end
    FH.RefreshFilter,FH.Done,FH.ComputerSlotTaken,FH.ComputerContactClear=none,none,none,none
    FH.ApproachClear,IsRealComputer=yes,yes
    FH.VentBetween,FH.LaneRejected,AH.Unsafe,AR.Pending,AR.LowHealth=none,none,none,none,none
    AH.Eval=function()return {free=true}end
    AR.Pods=empty
    Ctl.On,Ctl.Gate=none,none
    Follow.AutoFarm,Follow.Target,Follow.AutoBeastActive=false,p,false
    AH.BusyFlag,AR.BusyFlag,TR.BusyFlag=false,false,false
    local pc=node({Parent=map,GetPivot=function()return {Position=vec(-26,3,0)} end})
    local slot={Position=vec(-22,3,0),Parent=pc}
    Computers={pc}
    FH.CompTriggers=function()return {slot}end
    task.wait=coroutine.yield
    local calls=0
    local epoch=Follow.Token
    Follow.WalkTo=function(token,goal,stop,abort,opts)
        assert(token==epoch and Follow.Target==p and not Follow.AutoFarm)
        calls+=1
        if calls==1 then
            assert(not abort() and goal()==b.Position and not Follow.Farming)
            rag=true
            assert(abort(),"down must cancel current chase")
        elseif calls==2 then
            assert(goal()==slot.Position and opts.approachModel==pc and Follow.Farming,"farm not selected")
            b.Position=vec(8,3,5)
            assert(not abort(),"knockback treated as recovery")
            rag=false
            body=Enum.HumanoidStateType.GettingUp
            assert(not abort())
            body=Enum.HumanoidStateType.Running
            assert(not abort())
            now+=.11 assert(not abort(),"bounce too early")
            now+=.09 assert(abort(),"no resume")
            b.Position=vec(25,3,3)
        elseif calls==3 then
            assert(not Follow.Farming and goal()==b.Position and not abort(),"lost leader")
        end
        return "abort"
    end
    local loop=coroutine.create(Follow.Main)
    for _=1,5 do
        local ok,dt=coroutine.resume(loop,epoch,p)
        assert(ok,tostring(dt))
        now+=dt or .03
        if calls>=3 then break end
    end
    assert(calls==3 and Follow.Target==p and Follow.Token==epoch)
    coroutine.close(loop)
    for _,name in ipairs({"Running","Freefall","Jumping","Climbing","Ragdoll","Physics","FallingDown","GettingUp"}) do
        body=Enum.HumanoidStateType[name]
        assert(Follow.downed(p)==(name=="Ragdoll" or name=="Physics" or name=="FallingDown" or name=="GettingUp"),name)
    end
    cap,rag=true,true assert(not Follow.downed(p),"captured goes to rescue")
    cap,rag=false,false
    local state={}
    a.Position,b.Position=vec(0,3,0),vec(6,3,0)
    b.AssemblyLinearVelocity=vec(0,0,0)
    for i=1,60 do
        now+=.04
        a.Position+=vec(.52,0,0)
        b.Position+=vec(.52,0,0)
        local amount=Follow.paceScale(state,hum,a,b,6,now)
        if i>1 then assert(amount>.75 and amount<.85,"lost velocity sample") end
    end
    now+=.5
    assert(Follow.paceScale(state,hum,a,b,6,now)<1e-6)
    print("DOWN",3,"STATES",9,"PACKETS",59)
end
scenario()
