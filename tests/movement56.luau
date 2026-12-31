-- Drive the actual Follow.Main coroutine and render input at different rates.
local function movement()
    local p=node({UserId=22,Name="Alex",Parent=Players})
    -- INSERT VECTORS
    local now,input,blocked=100,nil,false
    os={clock=function() return now end}
    Vector3.zero=vec(0,0,0)
    a.Parent,a.Size=LocalPlayer.Character,vec(2,2,1)
    a.CFrame,b.CFrame={LookVector=vec(1,0,0)},{LookVector=vec(1,0,0)}
    a.AssemblyLinearVelocity=Vector3.zero
    hum.Parent,hum.RootPart,hum.WalkSpeed=LocalPlayer.Character,a,16
    hum.FloorMaterial,hum.Sit,hum.PlatformStand=Enum.Material.Plastic,false,false
    hum.GetState=function() return Enum.HumanoidStateType.Running end
    hum.Move=function(_,dir) input=dir end
    hum.MoveTo=none
    RootNow=function() return a end
    GetHumanoid=function() return hum end
    FH.Feet=function()return 0 end
    FH.True,FH.Stat,FH.IsWorking,FH.TryJump,FH.AmBeast,FH.LaneRejected=none,none,none,none,none,none
    FH.MatchOn,FH.InMatchPlayer,FH.RefreshFilter,FH.VentBetween=none,yes,none,none
    FH.ApproachClear,Follow.GoalOnFloor=yes,yes
    FH.ExitOpen=function() return false end
    FH.ForwardLane=function() return not blocked end
    FH.RecoveryAim=function(_,_,pt) return pt end
    Ctl.On,Ctl.Gate=none,none
    Follow.AutoFarm,Follow.Target,Follow.AutoBeastActive=false,p,false
    AH.BusyFlag,AR.BusyFlag,TR.BusyFlag=false,false,false
    local routes=0
    Follow.WalkTo=function(t,goal,stop,abort,opts)
        routes+=1
        assert(opts.windows and opts.paceReady and not abort())
        if blocked then assert(not opts.paceReady()) end
        return "abort"
    end
    Follow.Chase=function() error("old chase") end
    task.wait=coroutine.yield
    local frames,stalls=0,0
    for _,hz in ipairs({15,30,60,120}) do
        for _,ticks in ipairs({1,2,3}) do
            local co=coroutine.create(Follow.Main)
            local dt=1/hz
            local function poll()
                local ok,err=coroutine.resume(co,Follow.Token,p)
                assert(ok,tostring(err))
            end
            now+=5
            FH.ReleaseMotion(Follow.Token,false)
            a.Position,b.Position=vec(0,3,0),vec(6,3,0)
            for i=1,6*hz do
                local speed=i<hz and 16 or i<3*hz and 7 or i<4*hz and 11 or 15
                b.AssemblyLinearVelocity=vec(speed,0,0)
                input=nil
                if (i-1)%ticks==0 then poll() end
                FH.GroundMoveStep(dt)
                if not input or input.X<.01 then stalls+=1 end
                assert(input and input.X>0 and input.X<=1,"lost pace "..i.." hz "..hz.." ticks "..ticks)
                a.AssemblyLinearVelocity=input*16
                a.Position+=a.AssemblyLinearVelocity*dt
                b.Position+=b.AssemblyLinearVelocity*dt
                assert((b.Position-a.Position).Magnitude>3.5 and (b.Position-a.Position).Magnitude<10)
                now+=dt
                frames+=1
            end
            assert(routes==0,"unexpected path on flat floor")
            -- Busy flags must block stale render writes and then resume.
            for _,feature in ipairs({AH,AR}) do
                feature.BusyFlag=true
                input=nil
                poll()
                FH.GroundMoveStep(dt)
                assert(not input)
                feature.BusyFlag=false
                for i=1,2 do poll() end
                FH.GroundMoveStep(dt)
                assert(input and input.X>0)
            end
            blocked=true
            poll()
            assert(routes==1,"obstacle must go back to planner")
            routes,blocked=0,false
            coroutine.close(co)
        end
    end
    a.Position,b.Position=vec(0,3,0),vec(6,3,0)
    local pace={}
    b.AssemblyLinearVelocity=vec(0,0,16)
    assert(Follow.paceScale(pace,hum,a,b,6,now)>0,"perpendicular start")
    b.AssemblyLinearVelocity=Vector3.zero
    assert(Follow.paceScale(pace,hum,a,b,6,now+.06)>0,"missed velocity packet")
    assert(Follow.paceScale(pace,hum,a,b,6,now+.3)==0,"drifted past stopped leader")
    b.AssemblyLinearVelocity=vec(-16,0,0)
    assert(Follow.paceScale(pace,hum,a,b,6,now+.35)==0,"walked into leader")
    -- No pose on arrival. Only one tap when idle in lobby.
    FH.ReleaseMotion(Follow.Token,false)
    hum.MoveDirection,hum.AutoRotate=Vector3.zero,true
    b.Position=a.Position+vec(0,0,6)
    input=nil
    Follow.FaceToward(b,Follow.Token)
    assert(not input)
    Follow.Target,Follow.AutoFarm=nil,true
    local co=coroutine.create(Follow.FaceToward)
    assert(coroutine.resume(co,b,Follow.Token))
    assert(input and input.Z==1)
    assert(coroutine.resume(co) and input.Magnitude==0)
    input=nil
    Follow.FaceToward(b,Follow.Token)
    assert(not input)
    print("PACE",frames,stalls,"HANDOFF",24,"LOBBY",1)
end
movement()
