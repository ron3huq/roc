local function loadModule()
-- INSERT SERVER
end
local function exercise()
    local p=node({UserId=45,Parent=Players})
    -- INSERT VECTORS
    local install=loadModule()
    local now=1
    os={clock=function()return now end}
    LocalPlayer.Parent=Players
    local other=node({UserId=32,Parent=Players})
    local body=node({Position=vec(84,0,0)})
    other.Character=node({FindFirstChild=function()return body end,FindFirstChildOfClass=function()return hum end})
    p.Character.FindFirstChildOfClass=function()return hum end
    local held,round,forbidden,releases,reply,who,role
    Players.GetPlayers=function()return {other,LocalPlayer,p}end
    local adapter={
        round=function(person)return round[person] end,
        survivor=function(person)return person~=role end,
        capture=function(person)return held[person] end,
        allow=function(_,person)return person~=forbidden end,
        release=function(_,person,tok)
            assert(tok==held[person])
            releases+=1
            who=person
            held[person]=nil
            return true
        end,
    }
    local stop=install(adapter)
    local event=instances[#instances]
    assert(event.Parent==RepStore)
    function event:FireClient(player,n,result)assert(player==LocalPlayer and n==4) reply=result end
    local send=event.OnServerEvent.callback
    local function reset()
        now+=2
        held,round={[p]={},[other]={}},{[p]=1,[LocalPlayer]=1,[other]=1}
        forbidden,role,reply,who,releases=nil,nil,nil,nil,0
    end
    reset()
    send(LocalPlayer,4)
    assert(who==p and reply=="OK")
    send(LocalPlayer,4)
    assert(releases==1) -- no second release during cooldown
    reset() forbidden=p send(LocalPlayer,4) assert(who==other and reply=="OK")
    reset() round[p]=2 round[other]=2 send(LocalPlayer,4) assert(not who and reply=="EMPTY")
    reset() held[LocalPlayer]={} send(LocalPlayer,4) assert(not who and reply=="DENIED")
    reset() role=LocalPlayer send(LocalPlayer,4) assert(not who and reply=="DENIED")
    reset() send(LocalPlayer,4,p) send(LocalPlayer,-1) send(LocalPlayer,"4") send(LocalPlayer,0/0)
    assert(not who and not reply)
    reset() adapter.allow=function(helper,person,token)
        held[person]={}
        return true
    end
    send(LocalPlayer,4)
    assert(not who and reply=="DENIED")
    stop()
    print("SERVER OK")
end
exercise()
