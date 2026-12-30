-- Run the full Go loop on continuous moving-threat fixtures. Obstacles
-- already include body radius. No teleport, boost or jump in the actuator.
local function chase(extended,adaptive,scenario)
    scenario=scenario or {}
    local p=node({UserId=22,Parent=Players})
    -- INSERT VECTORS
    local now=100
    os={clock=function()return now end}
    hum.WalkSpeed,hum.RootPart,hum.FloorMaterial,hum.Sit,hum.PlatformStand=16,a,Enum.Material.Plastic,false,false
    a.Parent,a.Size=LocalPlayer.Character,vec(2,2,1)
    a.CFrame={LookVector=vec(1,0,0)}
    hum.GetState=function()return Enum.HumanoidStateType.Running end
    hum.MoveTo=none
    local pressed
    hum.Move=function(_,d) pressed=d end
    RootNow=function()return a end
    GetHumanoid=function()return hum end
    FH.Feet=function()return 0 end
    FH.True,FH.Prio,FH.ExitPriority,FH.Tick,FH.RefreshFilter,FH.IsWorking,FH.IsHacking,FH.IsBad=none,none,none,none,none,none,none,none
    FH.AmBeast,FH.VentBetween,FH.LaneRejected,FH.TryJump,Ctl.On,Fly.Active=none,none,none,none,none,false
    AH.ActiveDrop,AH.DropAim,AH.VaultAim,AH.OpenDoorAim,AH.ComputerAhead=none,none,none,none,none
    AH.PodsPending,AH.Down,AH.RescueContext=none,none,none
    AH.FrontPenalty=function()return 0 end
    local start,dt,mode,side,threat,velocity
    local function legal(v)
        if mode==1 then return true end
        if mode==2 then return v.X<=2.4 and (math.abs(v.Z)<1 or v.X>=-1.7 and v.Z*side>=-8.5) end
        return v.X<=9 and (v.Z*side<0.5 or v.X>=-1 and v.X<4)
            and v.Z*side>=-1.5
    end
    local function clear(rp,pt)
        local d=pt-rp
        for i=1,20 do if not legal(rp+d*(i/20)) then return false end end
        return true
    end
    AH.LaneClear=clear
    FH.ForwardLane=function(_,_,r,pt)return clear(r.Position,pt)end
    FH.Profile=function(x,z,dir,y,t)
        local pos=vec(x,y,z)
        if not clear(pos,pos+dir*t) then return "wall" end
    end
    AH.Scan=function(rp,d)
        for n=4,20,4 do if not clear(rp,rp+d*n) then return n-4,0,nil,0 end end
        return 20,0,nil,0
    end
    AH.OpenAt=function(pt,dir)
        local n=0
        for i=-3,3 do
            local angle=math.atan2(dir.Z,dir.X)+i*math.pi/4
            if clear(pt,pt+vec(math.cos(angle),0,math.sin(angle))*8) then n+=1 end
        end
        return n
    end
    Workspace.Raycast=function(_,pt,d)
        if d.Y<0 then return {Normal=vec(0,1,0),Position=vec(pt.X,0,pt.Z)} end
        if not clear(pt,pt+d) then return {Normal=vec(-1,0,0),Distance=1} end
    end
    AH.Eval=function()
        local pos=threat+velocity*(now-start)
        return {danger=true,pos=pos,vel=velocity,look=velocity.Unit,dist=Flat(pos-a.Position).Magnitude}
    end
    local duration=scenario.duration or adaptive and 1.6 or extended and .8 or .62
    local tok={owner="evade",ok=function()return now-start<duration end}
    local nextTurn
    FH.MotionValid,FH.MotionAvailable=tok.ok,yes
    local wait,reverse,wall,min,heading
    AH.DeadEndExit,AH.PropHop,AH.PathEscape=none,none,none
    task.wait=function()
        pressed=nil
        FH.GroundMoveStep(dt)
        local input=pressed or vec(0,0,0)
        if input.Magnitude<.1 then wait+=1 end
        if heading and heading:Dot(input)<-.45 then reverse+=1 end
        heading=input
        local pos=a.Position+input*16*dt
        if clear(a.Position,pos) then a.Position=pos else wall+=1 end
        a.AssemblyLinearVelocity=input*16
        now+=dt
        min=math.min(min,AH.Eval().dist)
        if adaptive and now>=nextTurn then
            -- Refresh the chaser heading at discrete reaction intervals,
            -- preserving the actual displacement up to the current frame.
            local pos=AH.Eval().pos
            local delta=Flat(a.Position-pos)
            if delta.Magnitude>0.1 then velocity=delta.Unit*velocity.Magnitude end
            threat=pos-velocity*(now-start)
            nextTurn=now+(scenario.interval or .17)
        end
        assert(now-start<duration+0.15)
    end
    math.randomseed(531)
    local rates=extended and {1/60,.042,.065,.092,.125} or {.03,.05,.08,.11}
    local speeds=scenario.speeds or adaptive and {13,15,16,17} or extended and {12,15,18,21,23} or {14,17,20}
    for m=1,(adaptive and 1 or 3) do
        local good,total,worst,stops,hits,flips=0,0,100,0,0,0
        for _,sign in ipairs({1,-1})do
            for _,delta in ipairs(rates)do
                for _,speed in ipairs(speeds) do
                    dt,side,start,mode=delta,sign,now,m
                    wait,reverse,wall,min,heading=0,0,0,100,nil
                    a.Position,a.AssemblyLinearVelocity=vec(0,3,0),vec(16,0,0)
                    AH.KeepDir,AH.OpenCache,AH.Weave,AH.DeadEnds=nil,nil,nil,nil
                    threat=m==1 and vec(-4,3,-10*sign) or vec(-13,3,0)
                    velocity=m==1 and vec(speed,0,20*sign) or vec(speed,0,0)
                    if extended then threat=m==1 and vec(-5,3,-11*sign) or vec(-13,3,0) end
                    if adaptive then
                        threat,velocity=vec(scenario.x or -9,3,(scenario.z or -9)*sign),vec(1,0,0)*speed
                        -- Same first response, then vary reaction time.
                        nextTurn=now+.17
                    end
                    AH.Go(tok)
                    total+=1
                    local advanced
                    if extended then advanced=Flat(a.Position).Magnitude>=(adaptive and 15 or 7)
                    else advanced=a.Position.Z*side>=5 end
                    if min>=6.5 and wall==0 and reverse==0 and wait==0 and advanced then good+=1 end
                    worst=math.min(worst,min)
                    stops+=wait
                    hits+=wall
                    flips+=reverse
                    now+=5
                end
            end
        end
        print(adaptive and "PURSUIT" or extended and "SWEEP" or "DODGE",m,good,total,string.format("%.2f",worst),stops,hits,flips)
    end
end
if scenario53 then
    chase(true,true,scenario53)
else
    chase(false,false)
    chase(true,false)
    chase(true,true)
end
