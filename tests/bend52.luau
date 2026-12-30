-- A short bend between two straight corridors while the native path yields.
-- Use the release's PlanStep, Pick, Move, FlipGuard and GroundMoveStep.
local function bends()
    local p=node({UserId=22,Parent=Players})
    -- INSERT VECTORS
    local now=100
    os={clock=function()return now end}
    GetHumanoid=function()return hum end
    RootNow=function()return a end
    hum.WalkSpeed,hum.RootPart,hum.FloorMaterial,hum.Sit,hum.PlatformStand=16,a,Enum.Material.Plastic,false,false
    hum.Parent,a.Parent,a.Size=LocalPlayer.Character,LocalPlayer.Character,vec(2,2,1)
    hum.GetState=function()return Enum.HumanoidStateType.Running end
    hum.MoveTo=none
    FH.Feet=function()return 0 end
    FH.MotionValid,FH.MotionAvailable=yes,yes
    FH.AmBeast,FH.TryJump,FH.IsWorking,FH.IsHacking,FH.True,FH.LaneRejected,FH.IsBad=none,none,none,none,none,none,none
    FH.VentBetween,Ctl.On,Fly.Active=none,none,false
    Follow.GoalGround=function(pt)return vec(pt.X,.5,pt.Z)end
    Follow.CrossingPlan=none
    local side,corner,pressed,closed
    local function safe(rp,pt)
        if closed then return false end
        local d=pt-rp
        for i=1,20 do
            local sample=rp+d*(i/20)
            if sample.X>corner+0.96 or (sample.X<corner-0.96 and math.abs(sample.Z)>0.76) then return false end
        end
        return true
    end
    Follow.OwnedLaneClear=function(_,_,_,pos,pt)return safe(pos,pt)end
    FH.ForwardLane=function(_,_,r,pt)return safe(r.Position,pt)end
    Follow.RouteProfile=function(_,_,r,pt)if not safe(r.Position,pt) then return "wall" end end
    AH.Scan=function(rp,dir)
        for n=4,20,4 do if not safe(rp,rp+dir*n) then return n-4,0 end end
        return 20,0
    end
    hum.Move=function(_,d) pressed=d end
    local good,total,reverse,stall,collision=0,0,0,0,0
    for _,tok in ipairs({Follow.Token,{owner="rescue",ok=yes},{owner="evade",ok=yes},{owner="command",hunt=true,ok=yes}})do
        for _,dt in ipairs({.03,.05,.08,.12}) do
            for _,offset in ipairs({2.9,3.3}) do
                for _,sign in ipairs({-1,1}) do
                    corner,side,closed=offset,sign,false
                    local goal=vec(corner,3,15*side)
                    total+=1
                    a.Position,a.AssemblyLinearVelocity=vec(0,3,0),vec(16,0,0)
                    FH.ReleaseMotion(tok,false)
                    local steer={}
                    for j=1,math.ceil(1.7/dt) do
                        pressed=nil
                        local moving=Follow.PlanStep(tok,hum,a,goal,0,steer)
                        if not moving then break end
                        FH.GroundMoveStep(dt)
                        if not pressed or pressed.Magnitude<.1 then stall+=1 break end
                        if pressed.X<-.45 or pressed.Z*side<-.45 then reverse+=1 break end
                        local point=a.Position+pressed*math.min(dt*16,Flat(FH.Motion.aim-a.Position).Magnitude)
                        if not safe(a.Position,point) then collision+=1 break end
                        a.Position,a.AssemblyLinearVelocity=point,pressed*16
                        now+=dt
                        if Flat(goal-point).Magnitude<2 then good+=1 break end
                    end
                    now+=2
                end
            end
        end
    end
    print("BENDS",good,total,reverse,stall,collision)
end
bends()
