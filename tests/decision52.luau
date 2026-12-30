local function decisions()
    local p=node({UserId=22,Parent=Players,Name="Sam",DisplayName="Sam"})
    -- INSERT VECTORS
    local now=500
    os={clock=function()return now end}
    local map=node({Parent=Workspace})
    GetCurrentMap=function()return map end
    GetHumanoid=function()return hum end
    RootNow=function()return a end
    Players.GetPlayers=function()return {LocalPlayer,p}end
    local cap,rag=false,false
    FH.True=function(pl,k)
        return pl==p and k==FH.BEASTN or pl==LocalPlayer and ((k==FH.CAP and cap) or (k==FH.RAG and rag))
    end
    FH.MatchOn=yes
    AH.Active=true
    AH.RescueContext=none
    FH.MatchSince=200
    AH.RoundStep(now,true)
    local pass=0
    local function expect(v) if v then pass+=1 end end
    local threat={free=true,pos=vec(4,0,0)}
    AH.Eval=function()return threat end
    expect(not AH.Unsafe(a.Position))
    threat.free=nil
    expect(AH.Unsafe(a.Position))
    threat.pos=vec(0,18,1)
    expect(not AH.Unsafe(a.Position))
    AH.OnBeastChat(p,"free round")
    expect(AH.ChatFreeRound())
    rag=true
    now+=1
    expect(not AH.RoundStep(now,true) and not AH.ChatFreeRound())
    rag=false
    now+=1
    expect(not AH.RoundStep(now,true))
    FH.MatchSince=now
    expect(not AH.RoundStep(now,true))
    AH.OnBeastChat(p,"free round")
    AH.OnBeastChat(p,"not free")
    now+=250
    expect(not AH.RoundStep(now,true) and not AH.ChatFreeRound())
    expect(AH.CalmNow({danger=false,dist=21,closing=-2,lostFor=2.5}))
    expect(not AH.CalmNow({danger=true,dist=21,closing=10,lostFor=2.5}))
    -- The three best centre rays lead into narrow furniture gaps.
    -- The clear side corridor is at 90 degrees.
    local open=0
    AH.Scan=function(_,dir)return 20,0,nil,0 end
    AH.OpenAt=function()return 7 end
    AH.FrontPenalty,FH.LaneRejected,AH.ComputerAhead,FH.VentBetween=none,none,none,none
    AH.FrontPenalty=function()return 0 end
    for _,sign in ipairs({-1,1}) do
        for _,speed in ipairs({0,12,22,30}) do
            AH.Dir=vec(1,0,0)
            AH.Weave={angle=0,untilAt=math.huge}
            AH.LaneClear=function(rp,pt)return pt.Z*sign>3 and math.abs(pt.X)<.5 end
            local out=AH.Steer(a.Position,vec(-9,0,0),vec(speed,0,0),0,false)
            if out and sign*out.Z>3 then open+=1 end
        end
    end
    AH.LaneClear=none
    assert(not AH.Steer(a.Position,vec(-9,0,0),vec(0,0,0),0,false))
    local commands=0
    for _,q in ipairs({"find pc fast","find a computer quickly please","find the last pc asap","tìm máy tính nhanh đi"}) do
        if Cmd.Intent(q)=="find" then commands+=1 end
    end
    for _,q in ipairs({"don't find pc fast","i found a fast pc","is this a fast pc","how do i find pc fast"}) do
        assert(Cmd.Intent(q)~="find" or Cmd.Reported(q))
    end
    print("DECISIONS",pass,open,commands)
end
decisions()
