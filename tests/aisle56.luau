-- A complete out-and-back must be legal. Going back INTO the same
-- blocked aisle the second time should choose the available side exit.
local function run()
    local p=node({UserId=22,Parent=Players})
    -- INSERT VECTORS
    local now=100
    os={clock=function()return now end}
    hum.WalkSpeed,hum.RootPart,hum.FloorMaterial,hum.Sit,hum.PlatformStand=16,a,Enum.Material.Plastic,false,false
    hum.Parent,a.Parent,a.Size=LocalPlayer.Character,LocalPlayer.Character,vec(2,2,1)
    a.CFrame={LookVector=vec(1,0,0)}
    GetHumanoid=function()return hum end
    RootNow=function()return a end
    FH.Feet=function()return 0 end
    FH.MotionValid,FH.MotionAvailable=yes,yes
    FH.AmBeast,FH.TryJump,FH.IsWorking,FH.IsHacking,FH.True=none,none,none,none,none
    FH.VentBetween,Ctl.On,Fly.Active=none,none,false
    local bad,found,total,worst=0,0,0,0
    for _,tok in ipairs({Follow.Token,{owner="command",hunt=true,ok=yes},{owner="rescue",ok=yes},{owner="evade",ok=yes}}) do
        for _,side in ipairs({1,-1}) do
            for _,length in ipairs({7,11,16}) do
                for _,dt in ipairs({1/60,.042,.075,.125}) do
                    now+=6
                    local origin=now
                    FH.Motion.token,FH.Motion.hum=tok,hum
                    FH.LiveLanes=nil
                    local state={}
                    local goal=vec(40,3,0)
                    FH.ForwardLane=function(_,_,_,pt)return pt.Z*side>2 end
                    local recovered=false
                    for k=0,math.ceil((2*length+7)/(16*dt)) do
                        local d=k*16*dt
                        local x=length-math.abs(length-d%(length*2))
                        a.Position=vec(x,3,0)
                        a.AssemblyLinearVelocity=vec(d%(length*2)<length and 16 or -16,0,0)
                        FH.Motion.aim=a.Position+a.AssemblyLinearVelocity
                        local aim,changed=Follow.recoveryTick(tok,hum,a,goal,0,now,state,false)
                        if aim or changed then
                            if d<length*2 or not aim or aim.Z*side<2 or math.abs(aim.X-x)>.1 then bad+=1
                            else
                                recovered=true
                                worst=math.max(worst,now-origin-length/8)
                            end
                            break
                        end
                        now+=dt
                    end
                    if recovered then found+=1 end
                    total+=1
                end
            end
        end
    end
    print("AISLE",found,total,bad,string.format("%.3f",worst))
    -- Revisit after following a real change of goal, climbing a floor,
    -- changing character generation, opening a door or handling input.
    local controls=0
    if Follow.RepeatedLeg then
        for _,why in ipairs({"manual","door","work","epoch","goal","floor","typing","ragdoll","air","new-token"}) do
            local state={}
            local goal=vec(40,3,0)

            FH.LiveLanes=nil
            FH.ForwardLane=yes
            local tok=Follow.Token
            for k=0,15 do
                local x=10-math.abs(10-k*2%20)
                a.Position=vec(x,3,0)
                if k==10 then
                    if why=="epoch" then FH.Flow.epoch+=1 end
                    if why=="goal" then goal=vec(-15,3,0) end
                    if why=="new-token" then tok={owner="command",hunt=true,ok=yes} end
                end
                local pause=k==10
                Ctl.On=pause and why=="manual" and yes or none
                FH.IsHacking=pause and why=="typing" and yes or none
                FH.True=pause and why=="ragdoll" and yes or none
                hum.FloorMaterial=pause and why=="air" and Enum.Material.Air or Enum.Material.Plastic
                Follow.DoorTraversal=pause and why=="door" and {token=tok} or nil
                FH.IsWorking=pause and why=="work" and yes or none
                local pt,changed=Follow.recoveryTick(tok,hum,a,goal,why=="floor" and k>=10 and 7 or 0,now,state,false)
                assert(not pt and not changed,why)
                now+=.125
            end
            controls+=1
        end
    end
    print("CONTROLS",controls)
end
run()
