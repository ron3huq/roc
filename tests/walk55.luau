-- The route worker is delayed. A stale provisional plan repeatedly points
-- down the wrong aisle until the body crosses the side opening. Only the
-- shipped WalkTo controller can choose to leave this route.
local function drive()
    local p=node({UserId=22,Parent=Players})
    -- INSERT VECTORS
    local now=100
    os={clock=function()return now end}
    hum.WalkSpeed,hum.RootPart,hum.FloorMaterial,hum.Sit,hum.PlatformStand=16,a,Enum.Material.Plastic,false,false
    hum.GetState=function()return Enum.HumanoidStateType.Running end
    hum.MaxSlopeAngle=45
    a.CFrame={LookVector=vec(1,0,0)}
    hum.Parent,a.Parent,a.Size=LocalPlayer.Character,LocalPlayer.Character,vec(2,2,1)
    local map=node({Parent=Workspace})
    GetCurrentMap=function()return map end
    GetHumanoid=function()return hum end
    RootNow=function()return a end
    FH.MatchOn,FH.True,FH.AmBeast,FH.InMatchPlayer=none,none,none,none
    FH.MotionValid,FH.MotionAvailable=yes,yes
    FH.Feet=function()return 0 end
    FH.Tick,FH.RefreshFilter,FH.TryJump,FH.VentBetween=none,none,none,none
    FH.Line=none
    FH.ApproachClear=yes
    Follow.GoalOnFloor=yes
    Follow.GoalGround=function(pt)return vec(pt.X,.5,pt.Z) end
    Follow.CenterAim=function(_,pt)return pt end
    Follow.RouteProfile,Follow.CrossingPlan=none,none
    Follow.OwnedLaneClear=none
    local endX,side,dt,back,steps,contacts,idle
    local function legal(pos)
        local z=pos.Z*side
        return z>=-.6 and z<=9 and pos.X>=-.1 and pos.X<=25
            and (z<.7 and pos.X<=endX+.1 or pos.X<=6.5 or z>=4)
    end
    local function sweep(from,to)
        for i=1,16 do if not legal(from+(to-from)*(i/16)) then return false end end
        return true
    end
    Workspace.Raycast=function(_,pos,d)
        if d.Y<0 then return {Position=vec(pos.X,0,pos.Z),Normal=vec(0,1,0),Distance=pos.Y} end
        if not sweep(pos,pos+d) then return {Position=pos,Distance=1,Normal=vec(-1,0,0)} end
    end
    FH.ForwardLane=function(_,_,r,pt)return sweep(r.Position,pt) end
    FH.TraversalLane=FH.ForwardLane
    FH.Move=function(tok,h,point)
        FH.Motion.token,FH.Motion.hum,FH.Motion.aim=tok,h,point
        return true
    end
    Follow.PlanStep=function(tok,h,r,goal)
        local pos=r.Position
        if pos.Z*side>=4 then return FH.Move(tok,h,goal) end
        if pos.Z*side>.6 then return FH.Move(tok,h,vec(pos.X,3,6*side)) end
        if pos.X>=endX-.1 then back=true elseif pos.X<.1 then back=false end
        return FH.Move(tok,h,vec(back and 0 or endX,3,0))
    end
    task.wait=function()
        now+=dt
        steps+=1
        local pos=a.Position
        local d=Flat((FH.Motion.aim or pos)-pos)
        assert(steps<500)
        if d.Magnitude<.05 then idle+=1 return end
        local pt=pos+d.Unit*math.min(16*dt,d.Magnitude)
        if not sweep(pos,pt) then contacts+=1 return end
        a.Position,a.AssemblyLinearVelocity=pt,d.Unit*16
    end
    local total,good,worst=0,0,0
    contacts,idle=0,0
    for _,tok in ipairs({Follow.Token,{owner="rescue",ok=yes},{owner="command",hunt=true,ok=yes}}) do
        for _,length in ipairs({8,12,15}) do
            for _,sign in ipairs({1,-1}) do
                for _,period in ipairs({1/60,.05,.08,.12}) do
                    now+=8
                    local start=now
                    steps,endX,side,dt,back=0,length,sign,period,false
                    local goal=vec(24,3,6*side)
                    a.Position,a.AssemblyLinearVelocity=vec(0,3,0),vec(16,0,0)
                    FH.Motion.aim,FH.Motion.token,FH.Motion.replanToken=nil,nil,nil
                    FH.BanDirect,FH.GridBan,FH.NoProgressSpot,FH.Arrival,FH.LiveLanes=0,0,nil,nil,nil
                    Follow.PocketState=nil
                    local result=Follow.WalkTo(tok,function()return goal end,1,none,{maxTime=5,windows=false})
                    total+=1
                    if result=="arrived" and (a.Position-goal).Magnitude<=1.1 then
                        good+=1
                        worst=math.max(worst,now-start)
                    end
                end
            end
        end
    end
    print("WALK",good,total,contacts,idle,string.format("%.2f",worst))
end
drive()
