
local function testNight()
    local R=DG.recorder
    assert(R.storage and R.append and R.path and not R.diskError)
    local a,b=node({Parent=Players,UserId=42}),node({Parent=Players,UserId=63})
    local participants={LocalPlayer,a,b}
    local function vec(x,y,z)
        local m=math.sqrt(x*x+y*y+z*z)
        return setmetatable({X=x,Y=y,Z=z,Magnitude=m},{
            __index=function(_,k)
                if k=="Unit" then return vec(x/m,y/m,z/m) end
                if k=="Dot" then return function(v,w)return v.X*w.X+v.Y*w.Y+v.Z*w.Z end end
            end,
            __sub=function(v,w)return vec(v.X-w.X,v.Y-w.Y,v.Z-w.Z)end,
        })
    end
    Vector3.new=vec
    local root=node({AssemblyLinearVelocity=vec(0,0,9),CFrame={LookVector=vec(0,0,1)}})
    local human=node({GetState=function()return {Name="Running"}end,FloorMaterial=Enum.Material.Wood})
    for _,p in ipairs(participants) do
        p.Character=node({FindFirstChild=function()return root end,FindFirstChildOfClass=function()return human end})
    end
    Players.GetPlayers=function()return participants end
    local map=node({Name="Test",Parent=Workspace})
    local active,beast=false,false
    Follow.Refresh=function()Follow.List={a,b}end
    FH.True=function(p,k)return k==FH.BEASTN and active and p==(beast and LocalPlayer or b) end
    FH.Stat=function(_,k)if k==FH.HP then return {Value=active and 100 or 0} end end
    FH.ActiveSurvivor=function(p)return active and not FH.True(p,FH.BEASTN)end
    FH.MatchOn=function()return active end
    CB.PlayerRepValue=FH.MatchOn
    GetCurrentMap=function()return active and map or nil end
    FH.ExitOpen,FH.Prio,FH.IsHacking,Ctl.On=none,none,none,none
    DG.Snapshot=function()return nil end
    local expected=0
    for round=1,144 do
        beast=round%5==0
        for tick=1,600 do
            active=tick<=540
            night.time+=0.5
            root.Position=vec(0,3,tick*4.5)
            R.tick(night.time)
            assert(R.errors==0 and R.dropped==0 and R.pending<=131072)
        end
        if not beast then expected=(expected+1)%4 end
        assert(R.step==expected and not R.live and R.rounds==round)
    end
    local count=0
    for _,size in pairs(night.length) do assert(size<=R.limit) count+=1 end
    assert(count==R.slots and night.count>230000 and R.serial>R.slots)
    R.pauseRequest=true R.tick(night.time)
    assert(R.paused and R.pending==0)
    R.pauseRequest=true R.tick(night.time+1)
    R.mark=true R.tick(night.time+2)
    assert(R.marked and R.pending==0)
    R.close()
    local serial=R.serial
    R.step,R.serial=0,0
    R.restore()
    assert(R.serial==serial and R.step==expected)
    print("12 simulated hours, 144 matches, "..night.count.." individual observations, ring wrap, pause and reload ok")
end
testNight()
