-- INSERT PLAYBACK
    local runs=0
    for _,tok in ipairs({Follow.Token,{owner="command",hunt=true,ok=yes}}) do
        for _,period in ipairs({.03,.05,.08,.12}) do
            dt=period
            local start=now
            a.Position,a.AssemblyLinearVelocity=vec(0,3,0),vec(16,0,0)
            FH.BanDirect,FH.GridBan,FH.NoProgressSpot,FH.Arrival=0,0,nil,nil
            FH.Motion.aim,FH.Motion.token=nil,nil
            local function goal()return vec(19+16*(now-start),3,0)end
            local function cancel()return now-start>=22 end
            local result=Follow.WalkTo(tok,goal,6,cancel,{windows=true,followPlayer=true,stopAtEnd=false,maxTime=7})
            assert(result=="abort" and now-start>=22,result)
            assert(waited==0 and reversed==0 and contact==0 and a.Position.X>=350)
            runs+=1
        end
    end
    -- A stationary goal still has a deadline.
    local start=now
    local result=Follow.WalkTo(Follow.Token,function()return vec(500,3,0)end,6,none,
        {followPlayer=true,stopAtEnd=false,maxTime=.6})
    assert(result=="timeout" and now-start<1)
    print("LONG",runs,"STOPS",waited,"TIMEOUT",1)
end
playback()
