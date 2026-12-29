
local function checkRecorder()
    local R=assert(DG.recorder)
    local clock=10
    os={clock=function()return clock end,time=function()return 12345 end}
    game.PlaceId,game.JobId=10,"current-id"
    local disk,encoded,serial={}, {}, 0
    HttpService.JSONEncode=function(_,row)
        serial+=1
        local key=tostring(serial)
        encoded[key]=table.clone(row)
        return key
    end
    HttpService.JSONDecode=function(_,key)return assert(encoded[key])end
    local denied=false
    writefile=function(path,data)if denied then error("disk full") end disk[path]=data end
    appendfile=function(path,data)if denied then error("disk full") end disk[path]=(disk[path] or "")..data end
    readfile=function(path)return assert(disk[path])end
    R.storage,R.append,R.session=true,true,"test"
    assert(R.split("start") and R.flush())
    local path="ROC_Logs/"..R.path
    assert(encoded[disk[path]:match("%d+")].k=="header")
    assert(R.log("marker",{}))
    denied=true
    assert(not R.flush() and not R.split("busy") and R.pending>0)
    for i=1,30000 do R.log("stress",{i=i}) end
    assert(R.pending<=131072 and R.dropped>0)
    denied=false
    assert(R.flush() and R.pending==0 and not R.diskError)
    local line=string.rep("a",1024)
    local json=HttpService.JSONEncode
    local total=0
    for i=1,260 do
        clock+=301
        assert(R.split("rotate"))
        HttpService.JSONEncode=function()return line end
        for _=1,60 do R.log("part",{}) end
        HttpService.JSONEncode=json
        assert(R.flush() and R.bytes<=R.limit)
        assert(#disk["ROC_Logs/"..R.path]==R.bytes)
        total+=R.bytes
    end
    local slots=0
    for k in pairs(disk) do if k:match("part_") then slots+=1 end end
    assert(slots==R.slots and total>15000000)
    local old=R.serial
    R.serial=0 R.restore() assert(R.serial==old)
    R.append=false
    assert(R.split("replace") and R.flush())
    R.log("test",{})
    assert(R.flush() and #disk["ROC_Logs/"..R.path]==R.bytes)
    R.append=true
    print("recording disk failure, bounded buffer, 260 rotations, restore, write-only fallback ok")

    local mate=node({Parent=Players,Name="Other",UserId=25})
    local mate2=node({Parent=Players,Name="Other2",UserId=26})
    local current=mate
    local list={LocalPlayer,mate}
    Players.GetPlayers=function()return list end
    R.safe=yes R.pick=function() return current end
    FH.ExitOpen=none
    Follow.Refresh=function()Follow.List={mate,mate2}end
    Cmd.beastEligible=function(p)return p==current end
    local function round(role,expect,offset)
        clock+=10
        local map=node({Name="Map",Parent=Workspace})
        for i=1,14 do
            clock+=1
            R.update(clock,map,true,role=="beast",role=="survivor")
            assert(R.mode==expect)
            if role=="survivor" and expect=="follow" then
                assert(Follow.Target==current and not Follow.AutoFarm)
                if i==4 then
                    mate.Parent=nil current=mate2
                    clock+=1
                    R.update(clock,map,true,false,true)
                    assert(Follow.Target==mate2)
                end
            elseif role=="beast" then assert(not Follow.Target and Follow.AutoFarm) end
        end
        R.update(clock+1,nil,false,false,false)
        R.update(clock+3,map,true,role=="beast",role=="survivor")
        assert(R.live)
        R.update(clock+4,nil,false,false,false)
        R.update(clock+10,nil,false,false,false)
        assert(R.step==offset and not R.live and Follow.AutoFarm and not Follow.Target,role..expect..R.step)
        clock+=10
    end
    for _=1,3 do
        round("survivor","farm",1)
        round("survivor","farm",2)
        round("beast","beast",2)
        round("observer","follow",2)
        round("survivor","follow",3)
        round("beast","beast",3)
        round("survivor","follow",0)
    end
    print("2+2 rotation, missing map, target leave, Beast, observer, repeat ok")
    local servers={{id="current-id",maxPlayers=5,playing=3},{id="server-last",maxPlayers=5,playing=4},
        {id="server-full",maxPlayers=5,playing=5},{id="server-poor",maxPlayers=5,playing=2},
        {id="server-good",maxPlayers=5,playing=3}}
    assert(R.choose(servers,"current-id",{"server-last"})=="server-good")
    R.recent={"server-last"}
    assert(not R.sparse(clock,2) and not R.sparse(clock+74,2) and R.sparse(clock+76,2))
    assert(not R.sparse(clock+77,3) and not R.sparse(clock+78,2))
    R.live=true assert(not R.sparse(clock+200,2)) R.live=false
    clock+=200
    FH.ActiveSurvivor,FH.AmBeast,FH.MatchOn=none,none,none
    CB.PlayerRepValue=none
    local count,sent=0,0
    queue_on_teleport=function(src)assert(src:find("game.PlaceId",1,true)) count+=1 end
    local tele=game:GetService("TeleportService")
    tele.TeleportToPlaceInstance=function(_,place,id,p)
        assert(place==10 and p==LocalPlayer and id=="server-good" and R.pending==0)
        sent+=1
    end
    disk["v5_record.lua"]="-- ROC local record v2\n-- ROC recording end"
    local joining=true
    request=function()
        if joining then list={LocalPlayer,mate,mate2} end
        return {StatusCode=200,Body=json(nil,{data=servers})}
    end
    R.hopping=clock
    R.hopAttempt(clock)
    assert(count==0 and sent==0 and not R.hopping)
    disk["v5recorderautohop.txt"]="\239\187\191-- ROC local record v2\r\n-- ROC recording end"
    disk["v5_record.lua"]="wrong file"
    joining=false list={LocalPlayer,mate}
    R.sparse(clock,2)
    clock+=310
    R.hopping=clock
    R.hopAttempt(clock)
    assert(sent==1 and count==1 and R.departing,R.hopState)
    R.hopFail("timeout")
    assert(R.nextHop>clock and not R.departing)
    print("AutoHop full, sparse, active match, join mid-lookup, flush-before-teleport, failure cooldown ok")
    local function vec(x,y,z)
        local mag=math.sqrt(x*x+y*y+z*z)
        return setmetatable({X=x,Y=y,Z=z,Magnitude=mag},{
            __index=function(_,k)
                if k=="Unit" then return vec(x/mag,y/mag,z/mag) end
                if k=="Dot" then return function(a,b)return a.X*b.X+a.Y*b.Y+a.Z*b.Z end end
            end,
            __sub=function(a,b)return vec(a.X-b.X,a.Y-b.Y,a.Z-b.Z)end,
        })
    end
    Vector3.new=vec
    local root=node({Position=vec(1,3,5),AssemblyLinearVelocity=vec(0,0,0),CFrame={LookVector=vec(1,0,0)}})
    local human=node({GetState=function()return {Name="Running"}end,FloorMaterial=Enum.Material.Wood})
    local char=node({FindFirstChild=function()return root end,FindFirstChildOfClass=function()return human end})
    mate.Character=char
    LocalPlayer.Character=char
    FH.True=function(p,k)return p==mate and k==FH.BEASTN end
    FH.Stat=function(_,k)if k==FH.HP then return {Value=100} end end
    local function step(x,y,why)
        clock+=0.2
        root.Position=vec(x,y,5)
        local row=R.trace(mate,clock)
        assert(row[1]=="P1" and row[2]=="beast" and row[15]==why,why..row[15])
    end
    step(1,3,"start") step(4,3,"move") step(7,3,"") step(4,3,"reverse")
    human.FloorMaterial=Enum.Material.Air root.AssemblyLinearVelocity=vec(0,14,0)
    step(1,5,"takeoff") human.FloorMaterial=Enum.Material.Wood
    step(-2,3,"land") step(-2,3,"stop") step(150,3,"discontinuity")
    assert(R.trace(LocalPlayer,clock)[2]=="survivor")
    mate.Character=nil
    R.traceAll(clock+0.2)
    assert(not R.tracks.P1)
    DG.Snapshot=function()return nil end
    R.frame(clock)
    assert(R.lastSeen.me.role=="survivor")
    FH.True=function(p,k)return p==LocalPlayer and k==FH.BEASTN end
    R.live=true FH.InLobby=none
    Cmd.chase={target=mate,phase="rope",capture=true}
    R.frame(clock)
    local snapshot=encoded[tostring(serial)].d
    assert(snapshot.hunt.phase=="rope" and snapshot.hunt.target=="P1")
    local map=node({Name="Mall",Parent=Workspace})
    local active,beast,escaped,seconds=false,false,false,200
    local otherRoot=node({Position=vec(0,0,0)})
    mate.Character=node({FindFirstChild=function()return otherRoot end})
    GetCurrentMap=function()return map end
    FH.InLobby=function(pos)return pos==root.Position end
    FH.MatchOn=yes
    FH.AmBeast=function()return beast end
    FH.ActiveSurvivor=function(p)return p==mate or active end
    FH.True=function(p,k)return p==LocalPlayer and (k==FH.BEASTN and beast or k==FH.ESC and escaped) end
    FH.Stat=function(p,k)
        if k==FH.HP then return {Value=(p==mate or active) and 100 or 0} end
        if k==FH.BEASTN then return {Value=beast} end
    end
    CB.PlayerRepValue=function(names)
        if names[1]=="GameActive" then return true end
        if names[1]=="GameTimer" then return seconds end
        if names[1]=="ComputersLeft" then return 3 end
    end
    clock+=400
    R.beast,R.live,R.map,R.phase,R.played,R.escaped,R.missing=false,true,map,"waiting",false,false,nil
    R.waitReason,R.waitSince,R.waitMap="waiting",clock-11,map
    assert(not R.canLeave("waiting"))
    clock+=1
    assert(R.canLeave("waiting") and R.trace(LocalPlayer,clock)[16]=="lobby" and R.trace(mate,clock)[16]=="map")
    seconds=40 assert(not R.canLeave("waiting"))
    seconds=200 R.chain=2 assert(not R.canLeave("waiting"))
    R.chain=0 active=true assert(not R.canLeave("waiting"))
    active=false beast=true assert(not R.canLeave("waiting"))
    beast=false R.beast=true assert(not R.canLeave("waiting"))
    R.beast=false R.played=true R.phase="eliminated"
    assert(R.midRoundReason(clock)=="eliminated")
    R.escaped=true R.phase="escaped" R.still={}
    for i=1,60 do clock+=1 assert(not R.midRoundReason(clock)) end
    clock+=1 assert(R.midRoundReason(clock)=="idle-after-escape")
    otherRoot.Position=vec(10,0,0)
    assert(not R.midRoundReason(clock))
    R.played,R.escaped,R.phase=false,false,"waiting"
    R.hopping=clock R.recent={}
    request=function() beast=true return {StatusCode=200,Body=json(nil,{data=servers})} end
    R.hopAttempt(clock,"waiting")
    assert(not R.hopping and sent==1)
    print("mid-round lobby, separate tracks, near end, hop limit, eliminated, escape idle and late Beast cancellation ok")
    R.close()
    assert(R.closed and R.pending==0)
    print("per-player paths, velocity, reversal, takeoff, landing, discontinuity, streaming gap and Beast frame ok")
end
checkRecorder()
