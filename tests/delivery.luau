-- Scheduled end-to-end delivery, including the real queue worker and adapter.
-- The public event and SendAsync acknowledgement are synthetic. No live chat.
local function room()
    local p=node({Name="Alex",DisplayName="Alex",UserId=22,Parent=Players})
    -- INSERT VECTORS
    LocalPlayer.Name,LocalPlayer.DisplayName,LocalPlayer.UserId="Nova_77","Nova",77
    local q=node({Name="Kai",DisplayName="Kai",UserId=23,Parent=Players})
    Players.GetPlayers=function()return {LocalPlayer,p,q}end
    Players.GetPlayerByUserId=function(_,id)return id==22 and p or q end
    local now,jobs=100,{}
    os={clock=function()return now end}
    local function schedule(t,f) table.insert(jobs,{at=now+t,f=f}) end
    local function start(f,...)
        local co=coroutine.create(f)
        local function run(...)
            local ok,dt=coroutine.resume(co,...)
            assert(ok,tostring(dt))
            if coroutine.status(co)~="dead" then schedule(math.max(dt or 0,0.01),run) end
        end
        run(...)
        return co
    end
    task.spawn,task.defer,task.wait=start,start,coroutine.yield
    task.delay=function(t,f)schedule(t,function()start(f)end)end
    local function advance(t)
        local target=now+t
        while #jobs>0 do
            table.sort(jobs,function(a,b)return a.at<b.at end)
            if jobs[1].at>target then break end
            local j=table.remove(jobs,1)
            now=j.at
            j.f()
        end
        now=target
    end
    local map=node({Parent=Workspace})
    GetCurrentMap=function()return map end
    FH.MatchOn,FH.InMatchPlayer,FH.True,FH.AmBeast=none,none,none,none
    CB.Active=true
    CB.Token+=1
    CB.localChat.session="delivery"
    local mode,wire,count,outs,ids="ok",nil,0,{},0
    HttpService.JSONEncode=function(_,data)wire=data return "fixture"end
    HttpService.JSONDecode=function(_,data)
        if mode=="old" then return {protocol=2,lines={"old"}} end
        return {protocol=2,turn=wire.turn,target=wire.player,selfUserId=wire.selfUserId,
            sessionId=wire.sessionId,channel=wire.channel,roundId=wire.roundId,messageId=wire.messageId,lines={"hey","you good?"}}
    end
    request=function(req)
        count+=1
        task.wait(1.44)
        if mode=="offline" then return {StatusCode=504} end
        return {StatusCode=200,Body="fixture"}
    end
    local public=node({Name="RBXGeneral"})
    local service=game:GetService("TextChatService")
    service.ChatVersion=Enum.ChatVersion.TextChatService
    service.FindFirstChild=function()return {FindFirstChild=function()return public end}end
    public.SendAsync=function(_,text)
        table.insert(outs,text)
        task.wait(0.08)
        return {Status=Enum.TextChatMessageStatus.Success,TextChannel=public,Text=mode=="filter" and "####" or text}
    end
    local function hear(text,actor)
        ids+=1
        CB.ReceivePublic({TextChannel=public,MessageId="event-"..ids,Text=text,
            Status=Enum.TextChatMessageStatus.Success,TextSource={UserId=actor or p.UserId}},public)
    end
    hear("hi Nova hi Kai")
    advance(9)
    print("greeting",count,#outs,CB.llmState,CB.delivery and CB.delivery.code)
    hear("hey")
    advance(5.2)
    hear("can u see my message?")
    advance(9)
    print("followups",count,#outs,CB.llmState,CB.delivery and CB.delivery.code)
    hear("Nova what's up?")
    advance(2.2)
    hear("lol")
    advance(7)
    print("ack",count,#outs,CB.llmState,CB.delivery and CB.delivery.code)
    hear("Nova you there?")
    advance(2.1)
    Follow.Target=p
    advance(7)
    print("social",count,#outs,CB.llmState,CB.delivery and CB.delivery.code)
    Follow.Target=nil
    mode="filter"
    hear("Nova where are you?")
    advance(8)
    print("filter",count,#outs,CB.llmState,CB.delivery and CB.delivery.code)
    mode="old"
    hear("Nova who are you?")
    advance(7)
    print("legacy",count,#outs,CB.llmState,CB.delivery and CB.delivery.code)
    mode="offline"
    hear("Nova where are you?")
    advance(8)
    print("offline",count,#outs,CB.llmState,CB.delivery and CB.delivery.code)
    mode="ok"
    hear("Nova how are you?")
    advance(9)
    print("recover",count,#outs,CB.llmState,CB.delivery and CB.delivery.code)
    -- New participant, failed initial greeting, intervening hey, then
    -- the question in the clip. No stale thread or other addressee.
    if CB.receiptQuestion then
        mode="filter"
        hear("hi Nova hi Alex",23)
        advance(9)
        assert(not CB.localChat.heard[23])
        hear("hey",23)
        advance(6)
        mode="ok"
        local prior=count
        hear("can u see my message?",23)
        advance(9)
        assert(count==prior+1 and CB.localChat.heard[23].count==2)
        assert(wire.player=="23" and wire.text=="can u see my message?")
        advance(36)
        prior=count
        hear("Alex can you see this chat?",23)
        hear("can u see my message?",23)
        advance(9)
        assert(count==prior)
    end
end
room()
