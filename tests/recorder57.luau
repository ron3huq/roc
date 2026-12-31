local function record()
    local p=node({UserId=22,Name="Alex",Parent=Players})
    -- INSERT VECTORS
    local R=assert(DG.recorder)
    Vector3.zero=vec(0,0,0)
    local d=disk57
    assert(R.storage and R.path and R.append and R.serial==1)
    assert(R.dir=="ROC_Classic"..R.build:gsub("%.","").."_auto/")
    local map=node({Name="Test",Parent=Workspace})
    GetCurrentMap=function()return map end
    RootNow=function()return a end
    GetHumanoid=function()return hum end
    hum.RootPart,hum.Parent=a,LocalPlayer.Character
    hum.Health,hum.WalkSpeed,hum.Jump=100,16,false
    hum.MoveDirection=vec(1,0,0)
    hum.FloorMaterial={Name="Plastic"}
    hum.GetState=function()return {Name="Running"} end
    a.Parent,b.Parent=LocalPlayer.Character,p.Character
    a.CFrame,b.CFrame={LookVector=vec(1,0,0)},{LookVector=vec(-1,0,0)}
    a.AssemblyLinearVelocity,b.AssemblyLinearVelocity=vec(16,0,0),vec(-10,0,0)
    p.Character.FindFirstChildOfClass=function()return hum end
    Workspace.CurrentCamera={CFrame=a.CFrame}
    Workspace.Raycast=none
    Players.GetPlayers=function()return {LocalPlayer,p} end
    FH.InLobby,FH.ExitOpen,FH.IsWorking,FH.Prio=none,none,none,none
    FH.MatchOn,FH.InMatchPlayer,FH.ActiveSurvivor=yes,yes,yes
    FH.VentBoxes=empty
    local beast=false
    FH.Stat=function(who,names)
        if names==FH.HP then return {Value=100} end
        if names==FH.BEASTN then return {Value=(who==LocalPlayer)==beast} end
    end
    local function tick(dt)
        d.time+=dt
        R.tick(d.time)
        R.display()
        assert(R.errors==0,"recorder error "..tostring(d.rows.error and d.rows.error.d.at))
    end
    for _=1,45 do a.Position+=vec(.8,0,0) tick(.05) end
    assert(d.rows.frame and d.rows.frame.d.mode=="farm")
    for i=1,120 do
        d.time+=1/120
        hum.MoveDirection=i==27 and Vector3.zero or vec(1,0,0)
        R.sample(1/120)
    end
    tick(.05)
    local samples=d.rows.cadence.d
    assert(#samples>=23 and #samples<=34)
    local changes=0
    for i,row in ipairs(samples) do
        if row[13]==1 then changes+=1 end
    end
    assert(changes==2,"one frame interruption must be retained")
    assert(d.rows.tracks.d[1][1]=="me" and d.rows.tracks.d[2][1]=="P1" and d.rows.tracks.d[2][2]=="beast")
    assert(d.rows.landmarks and d.rows.health and d.rows.round)
    beast=true
    Cmd.chase={target=p,phase="chase",seen=true,lastPoint=b.Position}
    tick(.55)
    assert(d.rows.frame.d.mode=="beast" and d.rows.frame.d.hunt.target=="P1")
    Cmd.chase=nil
    R.mark=true tick(.05)
    assert(d.rows.marker and R.pending==0)
    local old=d.files[R.dir..R.path]
    R.request="manual" tick(.05)
    assert(R.mode=="manual" and R.dir:find("manual") and not Follow.AutoFarm and not Follow.Target
        and not CB.Active and not AH.Active and not AR.Active)
    tick(.5)
    assert(d.rows.frame.d.mode=="manual" and d.rows.frame.d.me.role=="beast")
    local manual=R.dir..R.path
    local write=writefile
    writefile=function(file,data)
        if file:find("_auto/part_") then error("interrupted switch") end
        return write(file,data)
    end
    assert(not R.switch("auto") and R.mode=="manual" and not Follow.AutoFarm and R.dir..R.path==manual)
    writefile=write
    R.pauseRequest=true tick(.1)
    assert(R.paused and R.pending==0)
    local saved=d.files[manual]
    tick(12) assert(saved==d.files[manual])
    R.pauseRequest=true tick(.1)
    assert(R.serial==2 and not R.paused)
    R.cut=true tick(.04)
    assert(R.serial==3)
    tick(305) assert(R.serial==4)
    R.log("marker",{})
    d.fail=true
    assert(not R.flush() and R.pending>0 and not R.split("full"))
    assert(not R.switch("auto") and R.mode=="manual" and not CB.Active)
    d.fail=false
    tick(5)
    assert(R.flush() and R.pending==0)
    R.request="auto" tick(.1)
    assert(R.mode=="auto" and R.serial==3 and Follow.AutoFarm and CB.Active)
    assert(d.files[R.dir.."part_001.jsonl"]==old and saved==d.files[manual])
    for _=1,96 do assert(R.split("test")) end
    assert(R.serial==99 and R.path=="part_003.jsonl")
    local read=readfile
    readfile=function(path)
        local value=read(path)
        if value=="ROC1" then error("append probe unavailable") end
        return value
    end
    assert(R.switch("manual") and not R.append and R.limit==524288)
    readfile=read
    local first=d.files[R.dir..R.path]
    assert(R.log("marker",{}) and R.flush())
    assert(#d.files[R.dir..R.path]>#first and d.files[R.dir..R.path]:sub(1,#first)==first)
    R.close()
    assert(R.closed and R.pending==0 and not R.log("marker",{}))
    print("REC",R.build,"SOURCES",2,"RING",96,"RETRY OK")
end
record()
