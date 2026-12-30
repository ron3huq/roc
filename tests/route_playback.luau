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
    FH.Feet=function()return 0 end
    FH.Tick,FH.RefreshFilter,FH.TryJump,FH.VentBetween=none,none,none,none
    FH.RejectLane,FH.LaneRejected=none,none
    FH.Line=function()return true,0,0 end
    Follow.OwnedLaneClear=yes -- stale planner, not the body sensor
    Follow.GoalGround=function(pt)return vec(pt.X,0.5,pt.Z)end
    Follow.CenterAim=function(_,pt)return pt end
    FH.ApproachClear=yes
    FH.BanDirect=0
    local wall,side=false,1
    local function crosses(pos,to)
        if not wall then return false end
        if pos.X>7 or to.X<7 or to.X<=pos.X then return false end
        return side*(pos.Z+(to.Z-pos.Z)*(7-pos.X)/(to.X-pos.X))<2.6
    end
    Workspace.Raycast=function(_,pos,d)
        if d.Y<0 then return {Position=vec(pos.X,0,pos.Z),Normal=vec(0,1,0),Distance=pos.Y} end
        if crosses(pos,pos+d) then return {Position=vec(7,pos.Y,pos.Z),Normal=vec(-1,0,0),Distance=7-pos.X} end
    end
    local probes,contact,heading,reversed,steps,waited=0,0,nil,0,0,0
    FH.ForwardLane=function(_,_,r,point)
        probes+=1
        return not crosses(r.Position,point) and point.Z*side>=-0.2
    end
    Follow.RouteProfile=function(_,_,r,point,_,reach)
        local d=Flat(point-r.Position)
        if crosses(r.Position,r.Position+d.Unit*math.min(reach,d.Magnitude)) then return "wall" end
    end
    FH.Move=function(tok,h,point)
        FH.Motion.token,FH.Motion.hum,FH.Motion.aim=tok,h,point
        return true
    end
    Follow.PlanStep=function(tok,h,r,goal)
        if not crosses(r.Position,goal) then return FH.Move(tok,h,goal) end
        return false
    end
    task.wait=function()
        now+=dt
        steps+=1
        local aim=FH.Motion.aim or a.Position
        local d=Flat(aim-a.Position)
        a.AssemblyLinearVelocity=vec(0,0,0)
        if d.Magnitude<0.1 then waited+=1 return end
        local nextPos=a.Position+d.Unit*math.min(16*dt,d.Magnitude)
        if crosses(a.Position,nextPos) then contact+=1 return end
        if heading and heading:Dot(d.Unit)<-0.5 then reversed+=1 end
        heading=d.Unit
        a.AssemblyLinearVelocity=d.Unit*16
        a.Position=nextPos
    end
    local function run(tok,vary,object)
        a.Position,a.AssemblyLinearVelocity=vec(0,3,0),vec(16,0,0)
        heading=nil
        FH.Motion.aim,FH.Motion.token=nil,nil
        wall=object
        FH.BanDirect,FH.GridBan,FH.NoProgressSpot,FH.Arrival=0,0,nil,nil
        local calls=0
        local goal=vec(14,3,0)
        local ok,res=pcall(Follow.WalkTo,tok,function() calls+=1 assert(calls<250,"no yield") return goal end,
            vary and function()return 1.2 end or 1.2,none,{maxTime=3,windows=false})
        if not ok then return false,res end
        return Flat(goal-a.Position).Magnitude<=1.3,res
    end
    for _,tok in ipairs({Follow.Token,{owner="rescue",ok=yes},{owner="evade",ok=yes},{owner="command",hunt=true,ok=yes}}) do
        for i=1,3 do
            local total,good,errorCount=0,0,0
            steps,contact,reversed,probes,waited=0,0,0,0,0
            local err
            for _,period in ipairs({0.03,0.05,0.08,0.12})do
                dt=period
                for _,sign in ipairs({-1,1})do
                    side=sign
                    total+=1
                    local ok,result=run(tok,i==2,i==3)
                    if ok then good+=1 else
                        err=result
                        if string.find(result,":") then errorCount+=1 end
                    end
                end
            end
            print("walk",type(tok)=="number" and "farm" or tok.owner,i,good,total,errorCount,waited,contact,reversed,probes,steps,err)
        end
    end
end
playback()
