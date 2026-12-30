-- Used by run_transitions.py against either revision with the same clocks,
-- positions and scripted sensor observations. No Roblox objects are written.
local function transitions()
    local p=node({UserId=22,Name="B_2",DisplayName="Sam",Parent=Players})
    -- INSERT VECTORS
    local other=node({UserId=23,Name="C_3",DisplayName="Alex",Parent=Players})
    LocalPlayer.UserId,LocalPlayer.Name,LocalPlayer.DisplayName=11,"Nova_77","Nova"
    Players.GetPlayers=function()return {LocalPlayer,p,other}end
    local real,now=os,100
    os={clock=function()return now end}
    task.wait=function(dt) now+=dt end
    local map=node({Parent=Workspace})
    local beast=false
    local door=node({Parent=map})
    GetCurrentMap=function()return map end
    RootNow=function()return a end
    GetHumanoid=function()return hum end
    FH.AmBeast=function()return beast end
    FH.Stat=function(_,flag)if flag==FH.BEASTN then return {Value=beast} end end
    FH.MatchOn,FH.InMatchPlayer,FH.IsWorking=yes,yes,none
    Ctl.On,Fly.Active=none,false
    FH.True=function(_,flag)return flag==FH.ESC end
    FH.BackInLobby=function()return a.Position.X>=100 end
    FH.ExitPanelAhead=none
    local reached,wrong,steps=0,0,0
    local oldMove=FH.Move
    for _,dt in ipairs({0.03,0.05,0.1,0.16}) do
        for _,distance in ipairs({3,8,12,14,15,16,16.5}) do
            a.Position=vec(-2,0,0)
            local begin=now
            FH.Move=function(_,_,point)
                if point.X<=a.Position.X then wrong+=1 end
                steps+=1
                local x=math.min(point.X,a.Position.X+dt)
                a.Position=vec(x>=distance and 150 or x,0,0)
                return true
            end
            if FH.ExitTraverse(55,{door=door,stand={Position=vec(-2,0,0)},center=vec(0,0,0)},none) then reached+=1 end
            assert(now-begin<=22.1)
        end
    end
    print("EXIT",reached,28,"reverse",wrong,"steps",steps)
    local directed=0
    local tests={
        {"Nova can u help",true},{"hey nova",true},{"Nova did Alex help",true},
        {"where is Sam Nova",true},{"yo NOVA",true},{"Alex did Nova help",false},
        {"did Nova save you",false},{"Sam did Nova win",false},{"who is Nova",false},
        {"where is Nova",false},{"save Nova",false},{"help Sam",false},{"tell Nova",false},
        {"Sam thanks Nova",false},{"thanks Alex",false},{"Alex follow Nova",false},
    }
    local fp=0
    for _,sample in ipairs(tests) do
        if Cmd.Addressed(Cmd.Norm(sample[1]))==sample[2] then directed+=1
        elseif not sample[2] then fp+=1 end
    end
    print("ADDRESS",directed,#tests,"falseDirect",fp)
    if not FH.Flow then return end
    assert(directed==#tests and reached==28 and wrong==0)
    other.DisplayName="Nova"
    assert(Cmd.Address("nova are you there")=="ambiguous")
    assert(Cmd.Address("Nova_77 hello")=="direct")
    other.DisplayName="Alex"
    -- A filtered, private or duplicated message never gets to intent parsing.
    local public=node({Name="RBXGeneral"})
    local m={MessageId="1",TextChannel=public,Status=Enum.TextChatMessageStatus.Success,Text="Nova hey",TextSource={UserId=p.UserId}}
    Players.GetPlayerByUserId=function()return p end
    CB.Active=true
    local calls=0
    CB.tryLocal=function()calls+=1 return true end
    CB.ReceivePublic(m,public)
    CB.ReceivePublic(m,public)
    m.MessageId="2"
    CB.ReceivePublic(m,public)
    m.TextChannel=node({Name="RBXWhisper"})
    m.MessageId="3"
    CB.ReceivePublic(m,public)
    m.TextChannel=public
    m.Text="Nova ###"
    CB.ReceivePublic(m,public)
    assert(calls==2,"event count "..calls)
    local tcs=game:GetService("TextChatService")
    tcs.ChatVersion=Enum.ChatVersion.TextChatService
    tcs.FindFirstChild=function()return {FindFirstChild=function()return public end}end
    local receipt={TextChannel=public,Text="test"}
    public.SendAsync=function()return receipt end
    assert(not FH.Chat("test"))
    receipt.Status=Enum.TextChatMessageStatus.Success
    assert(FH.Chat("test"))
    receipt.Text="####"
    assert(not FH.Chat("test"))
    -- Stale paths, character changes, rescue vs carry, AI responses in flight.
    FH.Move=oldMove
    a.Position=vec(0,0,0)
    FH.True=none
    local clock=real.clock()
    for i=1,1500 do
        now+=.13
        local epoch=FH.SampleWorld(true).epoch
        local old={owner="command",ok=yes,epoch=epoch,hunt=beast}
        local j={epoch=epoch,root=a,goal=vec(2,0,0),at=now,target=Follow.Target}
        assert(FH.RouteCurrent(j,a,j.goal,now))
        assert(not FH.RouteCurrent(j,b,j.goal,now))
        assert(not FH.RouteCurrent(j,a,vec(25,0,0),now))
        assert(not FH.RouteCurrent(j,a,j.goal,now+4))
        if i%3==0 then map=node({Parent=Workspace})
        elseif i%3==1 then beast=not beast
        else LocalPlayer.Character=node({Parent=Workspace}) end
        FH.Motion.token,FH.Motion.epoch,FH.Motion.hum=old,epoch,hum
        Follow.InputOwner,FH.Flow.inputEpoch=old,epoch
        FH.SweepMotion()
        assert(not FH.Motion.token and not Follow.InputOwner)
        assert(not FH.MotionValid(old) and not FH.RouteCurrent(j,a,j.goal,now))
        assert(FH.RoleAllows({owner="rescue"},FH.Flow.role)==not beast)
        assert(FH.RoleAllows({hunt=true},FH.Flow.role)==beast)
    end
    assert(#FH.Flow.events==64)
    print("TRANSITIONS",1500,"cpu ms",math.floor((real.clock()-clock)*10000)/10,"ring",#FH.Flow.events)
    -- The far-side leaf closing behind the avatar is no longer a veto.
    beast=false
    FH.SampleWorld(true)
    FH.MotionValid,FH.MotionAvailable,FH.DoorOnFloor,FH.ApproachClear=yes,yes,yes,yes
    FH.DoorBlocked=function() return a.Position.X>0 end
    FH.RefreshFilter,FH.Tick,FH.Feet,Ctl.Gate=none,none,none,none
    FH.Profile=function()return "flat",0 end
    hum.RootPart=a
    FH.Move=function(_,_,point)
        assert(point.X>a.Position.X)
        a.Position=a.Position+vec(.5,0,0)
        return true
    end
    for n=1,3 do
        local g={Dir=vec(1,0,0),Size=vec(1,6,5),Center=vec(n*6,0,0)}
        a.Position=g.Center-vec(2,0,0)
        FH.DoorBlocked=function()return a.Position.X>g.Center.X end
        assert(Follow.Push(55,g.Center+vec(6,0,0),3,none,1.8,g))
    end
    print("door chain ok")
    local trig=node({Parent=door,Position=vec(-3,0,0)})
    local g={Door=door,Dir=vec(1,0,0),NearPos=trig.Position,ApproachStand=trig.Position,
        ApproachTrig=trig,Size=vec(1,6,5),Center=vec(0,0,0)}
    FH.Triggers=function()return {trig}end
    Ctl.Gate=none
    Follow.WalkTo=function(_,_,_,approach)approach()end
    FH.TraversalOwned=yes
    for _,scenario in ipairs({"already","slow","lost","late","unknown","cancel","wrong-floor"}) do
        local start=now
        a.Position=trig.Position
        local active,presses,opened=nil,0,nil
        if scenario=="already" then opened=now end
        FH.DoorOnFloor=function()return scenario~="wrong-floor"end
        FH.DoorCanHold=function()return scenario~="late" or now-start>0.35 end
        Follow.Hold=function()
            if not active then
                active,presses,Follow.KeyDown=true,presses+1,true
                if presses>1 or scenario~="lost" and scenario~="unknown" then opened=now+(scenario=="slow" and 2.2 or 0.2) end
            end
            return true
        end
        Follow.Release=function()active,Follow.KeyDown=nil,false end
        Follow.DoorOpening=function()
            if scenario=="unknown" then return nil end
            return opened~=nil
        end
        FH.DoorBlocked=function()return not opened or now<opened end
        FH.Move=function(_,_,point)
            if point.X>a.Position.X then
                assert(opened and now>=opened)
                a.Position=a.Position+vec(.45,0,0)
            end
            return true
        end
        local ok=Follow.PassDoor(55,g,function()return scenario=="cancel" and now-start>0.08 end)
        assert(ok==(scenario~="cancel" and scenario~="wrong-floor"),scenario.." crossing")
        assert(not active and not Follow.KeyDown and not Follow.DoorTraversal)
        assert(presses<=2 and (scenario~="slow" or presses==1))
    end
    print("normal doors 7 modes ok")
    local one,two={Position=vec(2,0,0),Parent=map},{Position=vec(7,0,0),Parent=map}
    FH.CompTriggers=function()return {one,two}end
    FH.ComputerSlotTaken=function(_,slot)return slot==one end
    FH.KeyboardLane=yes
    assert(FH.SlotCost({},vec(0,0,0),now)==7)
    FH.ComputerSlotTaken=yes
    assert(FH.SlotCost({},vec(0,0,0),now)==nil)
    print("full computer rejected, occupied closest slot skipped")
    FH.Stat=none
    assert(FH.SampleWorld(true).role=="unknown")
    assert(not FH.RoleAllows({owner="rescue"},"unknown"))
    assert(not FH.RoleAllows({owner="evade"},"beast"))
    assert(not Cmd.Reported("catch me if u can") and Cmd.Reported("if you hit me"))
    assert(Cmd.Reported('Alex said "come hit me"'))
    print("unknown and wrong role, quoted/conditional commands ok")
    -- A long-running feature toggle survives, an old worker never does.
    FH.Stat=function(_,flag) if flag==FH.BEASTN then return {Value=beast} end end
    local world=FH.SampleWorld(true)
    local actor=world.actorId
    local hide=FH.WorkerToken("evade",80,yes)
    local help=FH.WorkerToken("rescue",50,yes)
    assert(help.ok() and hide.ok())
    FH.Observe("pc","done","contact")
    LocalPlayer.Character=node({Parent=Workspace})
    world=FH.SampleWorld(true)
    assert(world.actorId~=actor and not world.observations.pc)
    assert(not help.ok() and not hide.ok())
    assert(FH.WorkerToken("evade",80,yes).ok())
    beast=true
    FH.SampleWorld(true)
    assert(not FH.WorkerToken("rescue",50,yes).ok())
    beast=false
    FH.SampleWorld(true)
    assert(not hide.ok() and not help.ok(),"reused task after round trip")
    print("worker lifetime and stale contact ok")
    -- Exercise real route probes on parallel conveyers with reversed flow.
    local deck={Anchored=true,IsA=function(_,k) return k=="BasePart" end}
    local nav=FH.Nav
    nav.Map,nav.Params=map,{}
    nav.ParamsFor=function()return {} end
    FH.Profile=none
    Follow.PlanClear=yes
    Workspace.Raycast=function(_,origin,cast)
        if cast.Y>=0 then return end
        return {Position=vec(origin.X,0,origin.Z),Normal=vec(0,1,0),Instance=deck}
    end
    local from,to=vec(0,0,0),vec(6,0,0)
    for _,sign in ipairs({1,-1}) do
        deck.AssemblyLinearVelocity=vec(9*sign,4*sign,0)
        local ok,_,_,directed=nav.Probe(from,to,0)
        assert(ok==(sign==1) and (not ok or directed))
        assert(nav.Probe(to,from,0)==(sign==-1))
        assert(FH.Line(from,to,0,0)==(sign==1))
        assert(FH.Line(to,from,0,0)==(sign==-1))
    end
    for _,v in ipairs({vec(0,0,0),vec(0,-15,0),vec(0,0,-12),vec(0.1,0,0)}) do
        deck.AssemblyLinearVelocity=v
        local ok,_,_,directed=nav.Probe(from,to,0)
        assert(ok and not directed and nav.Probe(to,from,0))
    end
    deck.Anchored=false
    deck.AssemblyLinearVelocity=vec(-10,0,0)
    assert(nav.Probe(from,to,0))
    print("opposing belts, elevators, crossflow and moving actor ok")
    -- All movement owners must honour the same final blocked-lane veto.
    FH.Move=oldMove
    FH.Motion={priority=0,untilAt=0}
    FH.RecoveryAim=function(_,_,goal)return goal end
    FH.Feet=function()return 0 end
    FH.ContactApproachValid,FH.CommittedTraversal,Follow.ActiveDrop,Follow.RescueControlled=none,none,none,none
    FH.LaneRejected=yes
    hum.FloorMaterial=Enum.Material.Concrete
    a.Position=from
    local sent=0
    hum.MoveTo=function(_,point)
        if point.X>0 then sent+=1 end
    end
    for _,owner in ipairs({55,{owner="rescue"},{owner="command",hunt=true}}) do
        FH.Motion.token,FH.Motion.aim=owner,to
        assert(not FH.Move(owner,hum,to,true,nil,true))
        assert(FH.Motion.replanToken==owner and sent==0)
    end
    print("rejected aims never reissued by Follow, rescue or hunt")
end
transitions()
