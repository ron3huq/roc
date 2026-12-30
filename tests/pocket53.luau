-- Exercise the shipped WalkTo, not an equivalent planner. Flat floor,
-- stale "line clear", a late body obstruction and synthetic humanoid.
local function playback()
    local p=node({UserId=22,Name="Alex",Parent=Players})
    -- INSERT VECTORS
    local now,dt=100,0.05
    os={clock=function()return now end}
    hum.MaxSlopeAngle=45
    Follow.GoalOnFloor=yes
    Follow.RescueSurfaceLane=none
    Follow.CrossingPlan=none
    hum.WalkSpeed,hum.RootPart,hum.FloorMaterial,hum.Sit,hum.PlatformStand=16,a,Enum.Material.Plastic,false,false
    a.Size,a.Parent=vec(2,2,1),LocalPlayer.Character
    local map=node({Parent=Workspace})
    GetCurrentMap=function()return map end
    GetHumanoid=function()return hum end
    RootNow=function()return a end
    FH.MatchOn,FH.True,FH.InMatchPlayer,FH.AmBeast=none,none,none,none
    FH.MotionAvailable,FH.MotionValid=yes,yes
    local function floor(p) return (p.X< -1.25 or math.abs(p.Z)>1 or p.X>1) and -2 or 0 end
    FH.Feet=function()return floor(a.Position) end
    FH.CollisionBody=function()return .8,4,.1 end
    Workspace.Blockcast=none
    FH.TraversalSweep=function(_,origin,dir,reach,height,radius,depth,movement)
        if movement then return true,nil end
        return true,dir.X>-.9 and {Normal=vec(-1,0,0),Distance=.5} or nil
    end
    FH.Tick,FH.RefreshFilter,FH.TryJump,FH.VentBetween=none,none,none,none
    FH.RejectLane,FH.LaneRejected=none,none
    FH.Line=function()return true,0,0 end
    Follow.OwnedLaneClear=yes -- stale planner, not the body sensor
    Follow.GoalGround=function(pt)return vec(pt.X,0.5,pt.Z)end
    Follow.CenterAim=function(_,pt)return pt end
    FH.ApproachClear=yes
    FH.BanDirect=0
    local side,blocked,wait
    local function legal(p)
        -- A hedge with a blind gap; movement to the goal must first go
        -- BACK, through the entry, and only then turn into the open aisle.
        return p.X<=-3 or p.X>=3 or math.abs(p.Z)<.85 and p.X<.8 or p.Z*side>3.9
    end
    local function clear(rp,pt)
        for k=1,24 do if not legal(rp+(pt-rp)*(k/24)) then return false end end
        return true
    end
    Workspace.Raycast=function(_,pos,d)
        if d.Y<0 then return {Position=vec(pos.X,floor(pos),pos.Z),Normal=vec(0,1,0),Distance=pos.Y} end
        if not clear(pos,pos+d) then return {Position=pos,Normal=vec(-1,0,0),Distance=.5} end
    end
    FH.ForwardLane=function(_,_,r,pt)return floor(r.Position)==floor(pt) and clear(r.Position,pt) end
    Follow.RouteProfile=function(_,_,r,pt,_,reach)
        local d=Flat(pt-r.Position)
        if not clear(r.Position,r.Position+d.Unit*math.min(d.Magnitude,reach)) then return "wall" end
    end

    -- While pathfinding is pending, the provisional path repeatedly
    -- suggests the same obstructed lane. Only real displacement counts.
    Follow.PlanStep=function(tok,h,r,goal)
        local rp=r.Position
        if rp.X<=-3 and rp.Z*side<4.5 then return FH.Move(tok,h,vec(rp.X,3,6*side)) end
        if rp.X>3 or rp.Z*side>=4.5 then return FH.Move(tok,h,goal) end
        return false
    end
    FH.TraversalLane=FH.ForwardLane
    local pressed
    hum.GetState=function()return Enum.HumanoidStateType.Running end
    hum.MoveTo=none
    hum.Move=function(_,d) pressed=d end
    local first
    task.wait=function()
        pressed=nil
        FH.GroundMoveStep(dt)
        now+=dt
        local d=pressed or vec(0,0,0)
        if d.Magnitude<.01 then wait+=dt return end
        local nextPos=a.Position+d*16*dt
        if not clear(a.Position,nextPos) then blocked+=dt return end
        a.AssemblyLinearVelocity=d*16
        a.Position=vec(nextPos.X,floor(nextPos)+3,nextPos.Z)
        first=first or now
    end
    local good,total,worst=0,0,0
    for _,tok in ipairs({Follow.Token,{owner="evade",ok=yes},{owner="rescue",ok=yes},{owner="command",hunt=true,ok=yes}}) do
        for _,period in ipairs({.03,.05,.08,.12})do
            dt=period
            for _,sign in ipairs({-1,1})do
                side=sign
                total+=1
                a.Position,a.AssemblyLinearVelocity,a.CFrame=vec(0,3,0),vec(0,0,0),{LookVector=vec(1,0,0)}
                FH.Motion.aim,FH.Motion.token=nil,nil
                FH.BanDirect,FH.GridBan,FH.NoProgressSpot,FH.Arrival=0,0,nil,nil
                Follow.PocketState=nil
                local start=now
                wait,blocked,first=0,0,nil
                local goal=vec(14,1,0)
                local status=Follow.WalkTo(tok,function()return goal end,1.3,none,{maxTime=3.5,windows=false})
                if status=="arrived" then
                    if first and first-start<.7 and blocked<.15 then good+=1 end
                end
                worst=math.max(worst,(first or now)-start)
                now+=2
            end
        end
    end
    print("POCKET",good,total,string.format("%.2f",worst))
end
playback()
