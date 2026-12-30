local function runV5Tests()
LocalPlayer.Name="TANGO_MANGLE1360S" LocalPlayer.DisplayName="TANGO_MANGLE1360S"
local function key(name)
    UserInputService.InputBegan.callback({KeyCode=Enum.KeyCode[name]},false)
end
local p=node({Name="Alex",DisplayName="Alex",UserId=2,Parent=Players})
Players.GetPlayers=function() return {LocalPlayer,p} end
assert(Follow.AutoFarm and AH.Active and AR.Active)
assert(CB.Active and CB.Mode=="normal")
key("Five") assert(not CB.Active and Follow.AutoFarm)
key("Five") assert(CB.Active)
key("Zero")
assert(not Follow.AutoFarm and CB.Active)
assert(CB.Active and CB.voice=="male")
assert(Cmd.Addressed("hello tango") and not Cmd.Addressed("hello tom"))
assert(CB.ReplyWaitDuration("hi")==3 and CB.ReplyWaitDuration(string.rep("a",100))==5)
assert(Cmd.Intent("tango can u catch Alex")=="hit")
assert(Cmd.Intent("don't hit Alex")==nil)
assert(Cmd.FindTarget("catch Alex",p)==p)
do
    local match,stat,check,say=FH.MatchOn,CB.PlayerRepValue,FH.True,CB.tryLocal
    local oldRole=FH.AmBeast
    FH.MatchOn,FH.AmBeast=yes,none
    CB.PlayerRepValue=function()return 2 end
    FH.True=function(t,f)return t==p and f==FH.BEASTN end
    local inside=FH.InMatchPlayer
    FH.InMatchPlayer=none
    local waiting=CB.liveFacts({player=p,text="u in?"})
    assert(waiting.roundLive and waiting.role=="lobby")
    FH.InMatchPlayer=yes
    local facts=CB.liveFacts({player=p,text="whos the beast?"})
    FH.InMatchPlayer=inside
    assert(facts.pcs==2 and facts.beast=="Alex" and facts.role=="survivor")
    local spoken={}
    CB.tryLocal=function(i)table.insert(spoken,i.action or i.text) return true end
    local token=Cmd.Token
    CB.OnChat(p,"follow me")
    assert(#spoken==1 and spoken[1]=="beast_refusal" and Cmd.Token==token and not Follow.Target)
    assert(Cmd.Process(p,"hit") and Cmd.Process(p,"hit me") and #spoken==1)
    CB.OnChat(p,"shut up tango")
    assert(CB.CanSpeak() and spoken[2]=="shut up tango")
    CB.OnChat(p,"tango where are you from")
    assert(spoken[3]=="tango where are you from")
    FH.MatchOn,CB.PlayerRepValue,FH.True,CB.tryLocal,FH.AmBeast=match,stat,check,say,oldRole
    assert(Cmd.Intent("hit")=="hit" and not Cmd.Intent("any pcs left?"))
    for _,sample in ipairs({
        {"come hit me","hit","me"},{"come and hit me pls","hit","me"},
        {"tango could u please come over here and smack Alex rn","hit","alex"},
        {"hey beast can you come here and hit me with your hammer","hit","me"},
        {"come and hit me then pod me","capture","me"},{"come hit and capture me","capture","me"},
        {"come over and knock Alex down then take him to the pod","capture","alex"},
        {"tango pls come bonk me real quick","hit","me"},{"come hit me tango","hit","me"},
        {"đánh nó","hit","him"},{"đánh Alex rồi đưa nó vào pod","capture","alex"},
        {"đưa thằng bị hit đi bắt đi","capture","him"},{"take the guy you hit to a tube","capture","him"},
        {"then drag her into the pod","capture","him"},{"bring Alex to the pod","capture","alex"},
        {"tie him up","capture","him"},{"hit me","hit","me"},
        {"get me then","capture","me"},{"get someone","capture","ambiguous"},
        {"catch me if you can","capture","me"},{"tango get me","capture","me"},
        {"come get Alex","capture","alex"},{"go get her","capture","him"},
        {"come get me and put me in a pod","capture","me"},
        {"could you knock Alex down then put him in a pod","capture","alex"},
        {"catch Alex and freeze him","capture","alex"},
        {"chase Alex and hit him","hit","alex"},
        {"hit Alex then capture Sam","capture","ambiguous"},
        {"hit Alex and put Sam in a pod","capture","ambiguous"},
        {"go after Alex then pod him","capture","alex"},
        {"chase Alex and capture him","capture","alex"},
    }) do
        local action,who=Cmd.gameRequest(sample[1])
        assert(action==sample[2] and who==sample[3] and Cmd.Intent(sample[1])==action,sample[1].." "..tostring(who))
    end
    for _,q in ipairs({"đừng đánh nó","tôi bị đánh","what if you hit him","don't pod him","i hit him","don't come hit me","come hit me up",
        "come hit me jk","he said come hit me","what if you come hit me","come hit me through the wall"}) do
        assert(not Cmd.Intent(q),q)
    end
    assert(CB.ChatStyle("Messi, for sure!", "who?")=="Messi for sure")
    assert(CB.ChatStyle("are you sure?!?", "WHY")=="ARE YOU SURE?")
    assert(CB.ChatStyle("you're kidding...", "yo")=="you're kidding")
    assert(not CB.ChatStyle("hey, skip") and not CB.ChatStyle("123456789"))
    assert(not CB.ChatStyle("click https://example.org") and not CB.ChatStyle("add me on discord"))
    assert(not CB.localLines({lines={"/e dance"}}))
    assert(not CB.localLines({lines={"hello","/cmd"}}))
    assert(CB.localLines({lines={"hey","you good?"}})[2]=="you good?")
    assert(#CB.localLines({skip=true})==0)
    assert(#CB.localLines({lines={"skip"}})==0)
    assert(not CB.localLines({lines={"1","2","3","4"}}))
    assert(CB.localLines({lines={"wait","what","again?"}})[3]=="again?")
    assert(math.abs(tonumber(CB.MathAnswer("tango what is 99338+8273/234?"))-(99338+8273/234))<0.00001)
    assert(CB.MathAnswer("2+3*4")=="14" and CB.MathAnswer("1/0")=="division by zero is undefined")
    assert(not CB.MathAnswer("3+run()") and not CB.MathAnswer("3+"))
    assert(CB.MathAnswer("what is (2+3)*4?")=="20" and CB.MathAnswer("2^3^2")=="512")
    assert(CB.MathAnswer("20% of 150")=="30" and CB.MathAnswer("how much is 25 percent of 40")=="10")
    assert(CB.MathAnswer("-2^2")=="-4" and CB.MathAnswer("3 times 8")=="24" and CB.MathAnswer("2^-2")=="0.25")
    assert(not CB.MathAnswer("3*(4") and not CB.MathAnswer("1..2+3") and not CB.MathAnswer("2^50000"))
    do
        local oldPlayers=Players.GetPlayers
        local blair=node({Name="Blair_thepretty",DisplayName="Blair",UserId=44,Parent=Players})
        Players.GetPlayers=function() return {LocalPlayer,p,blair} end
        assert(not CB.ShouldReply(blair,"wow"))
        assert(not CB.ShouldReply(blair,"your so selfish"))
        assert(not CB.ShouldReply(p,"who are u talking about blair"))
        assert(CB.ShouldReply(p,"who is blair?"))
        assert(CB.ShouldReply(p,"tango who are u talking about"))
        Players.GetPlayers=oldPlayers
    end
    do
        local say,acks,token=CB.tryLocal,CB.acks,Cmd.Token
        local replies={}
        CB.tryLocal=function(i)
            assert(i.guard())
            table.insert(replies,{line=i.action,guard=i.guard})
            return true
        end
        local other=node({Name="Blair",UserId=58,Parent=Players})
        for _,intent in ipairs({"follow","rescue","hit","capture"}) do
            for _,target in ipairs({p,other}) do
                CB.acks={}
                local active=true
                assert(CB.actionReply(intent,p,target,function() return active end))
                local reply=replies[#replies]
                assert(reply.line==intent..(p==target and "_self" or "_other"))
                assert(not CB.actionReply(intent,p,target))
                assert(reply.guard())
                active=false
                assert(not reply.guard())
            end
        end
        CB.acks={}
        assert(CB.actionReply("move",p))
        Cmd.Token+=1
        assert(not replies[#replies].guard(),"stale acknowledgement after stop")
        assert(not CB.actionReply("rescue",p,other,function() return false end))
        CB.tryLocal,CB.acks,Cmd.Token=say,acks,token
        print("command addressee, deduplication and cancellation ok")
    end
    do
        assert(CB.Unaddress("Tango, what's your favorite movie?")=="what's your favorite movie?")
        assert(CB.Unaddress("yo Tango I'M BACK")=="I'M BACK")
        assert(CB.Unaddress("where's Paris Tango?")=="where's Paris?")
        assert(CB.Unaddress("you're good")=="you're good")
        local roster,history,threads,thread=Players.GetPlayers,CB.History,CB.localChat.threads,CB.PlayerThread
        local blair=node({Name="Blair_thepretty",DisplayName="Blair",UserId=44,Parent=Players})
        local sam=node({Name="Sam",DisplayName="Sam",UserId=45,Parent=Players})
        Players.GetPlayers=function() return {LocalPlayer,p,blair,sam} end
        CB.History={}
        CB.localChat.threads={[p.UserId]={at=os.clock(),tok=CB.Token}}
        CB.PlayerThread={player=blair,at=os.clock(),mode=CB.Mode}
        assert(CB.ShouldReply(p,"why tho"))
        assert(not CB.ShouldReply(p,"why are u mad blair"))
        assert(not CB.ShouldReply(sam,"what a day"))
        CB.Push("Alex","too old",p).t-=40
        CB.Push("Alex","other session",p).chatSession-=1
        CB.Push("Sam","you always leak your hiding spot",sam)
        CB.Push("Blair","fr",blair)
        CB.Push("Sam","in global",sam)
        CB.Push("Alex","i do not",p)
        CB.Push("Sam","https://example.org",sam)
        CB.Push("Sam","1234567890",sam)
        CB.Push("Sam","####",sam)
        local ack=CB.Push("Tango","i'm here",nil,CB.Mode)
        ack.to=p.UserId
        local start=CB.Push("Alex","hiding behind",p)
        local inbound=CB.Push("Alex","double door",p)
        CB.Push("Blair","later",blair)
        local window=CB.Nearby({inbound=inbound,burstStart=start,at=os.clock(),tok=CB.Token,mode=CB.Mode,player=p})
        assert(#window==5 and window[1].speaker==window[3].speaker and window[1].speaker~=window[2].speaker)
        assert(window[4].speaker=="speaker" and window[5].speaker=="game")
        assert(not window[1].userId and not window[1].name)
        Players.GetPlayers,CB.History,CB.localChat.threads,CB.PlayerThread=roster,history,threads,thread
        local prior={text="my cat moved my mouse",at=0,tok=1,mode="normal",player=p}
        local function nextTurn(who,text,t)
            local item={text=text,player=who,mode="normal",tok=1}
            CB.joinPending(prior,item,t)
            return item.burst
        end
        assert(nextTurn(p,"wait i meant my dog",6)=="my cat moved my mouse / wait i meant my dog")
        assert(not nextTurn(sam,"i meant my dog",2))
        assert(not nextTurn(p,"coffee or boba",4))
        assert(not nextTurn(p,"actually my dog",11))
        prior.sentCount=1
        assert(not nextTurn(p,"i meant my dog",1))
        print("group context, session isolation, addressing and late followups ok")
    end
    do
        local delay,encode,decode,deliver,transport=task.delay,HttpService.JSONEncode,HttpService.JSONDecode,CB.DirectDeliver,request
        local oldMatch,oldBeast=FH.MatchOn,FH.AmBeast
        FH.MatchOn,FH.AmBeast=none,none
        local called,delivered=0,0
        request=function(req)
            assert(req.Url=="http://127.0.0.1:18765/chat")
            called+=1
            return {StatusCode=200,Body="test"}
        end
        local wire
        HttpService.JSONEncode=function(_,body) assert(body.role=="lobby") wire=body return "test" end
        local function response(lines)
            return {protocol=2,turn=wire.turn,target=wire.player,selfUserId=wire.selfUserId,
                sessionId=wire.sessionId,channel=wire.channel,roundId=wire.roundId,messageId=wire.messageId,lines=lines}
        end
        HttpService.JSONDecode=function() return response({"sure","what map?","airport?"}) end
        task.delay=function(t,fn) if t<1 then fn() end end
        CB.DirectDeliver=function(item,line,_,guard)
            assert(guard() and line=="sure" and item.extra=="what map?" and item.third=="airport?")
            delivered+=1
        end
        local item={text="wanna play",name="Alex",player=p,tok=CB.Token,mode=CB.Mode,at=os.clock()}
        assert(CB.tryLocal(item) and called==1 and delivered==1)
        -- A legacy endpoint must not reactivate the old canned dialogue.
        HttpService.JSONDecode=function() return {lines={"old server"}} end
        item.at=os.clock()
        CB.tryLocal(item)
        assert(called==2 and delivered==1 and CB.llmState=="UPDATE AI" and not CB.localChat.busy)
        CB.localChat.retry=0
        HttpService.JSONDecode=function() return response({"RUN"}) end
        local queue={}
        task.delay=function(t,f)if t<1 then table.insert(queue,f) end end
        for _,message in ipairs({"hey","BEHIND YOU RUN"}) do
            CB.tryLocal({text=message,player=p,tok=CB.Token,mode=CB.Mode,at=os.clock()})
        end
        CB.DirectDeliver=function(turn,line,_,guard)
            assert(guard() and turn.text=="BEHIND YOU RUN" and CB.ChatStyle(line,turn.text,turn.fromServer)=="RUN")
            delivered+=1
        end
        for _,f in ipairs(queue)do f()end
        assert(called==3 and delivered==2 and not CB.llmState)
        -- A watchdog must release a hung client. A late response must
        -- not overwrite the next speaker or keep the client in busy state.
        local watchdog,late
        task.delay=function(t,f)if t<1 then f() else watchdog=f end end
        request=function(req)
            assert(req.Timeout==20)
            watchdog()
            return {StatusCode=200,Body="late"}
        end
        local function retry()
            return CB.tryLocal({text="BEHIND YOU RUN",player=p,tok=CB.Token,mode=CB.Mode,at=os.clock()})
        end
        assert(retry() and delivered==2 and CB.llmState=="TIMEOUT" and not CB.localChat.busy)
        CB.localChat.retry=0
        request=function()return {StatusCode=200,Body="ok"}end
        assert(retry() and delivered==3 and not CB.llmState and not CB.localChat.busy)
        local worker,wait,spawn,send,previous=nil,task.wait,task.spawn,CB.DirectSend,CB.DirectReplies
        CB.DirectReplies=nil
        task.wait=coroutine.yield
        task.spawn=function(f) worker=coroutine.create(f) assert(coroutine.resume(worker)) end
        CB.DirectSend=function(_,line)late=line end
        local slow={text="question",player=p,tok=CB.Token,mode=CB.Mode,at=os.clock()-15}
        assert(deliver(slow,"after 15 seconds"))
        assert(coroutine.resume(worker) and late=="after 15 seconds")
        task.wait,task.spawn,CB.DirectSend,CB.DirectReplies=wait,spawn,send,previous
        print("watchdog, stale transport result, automatic recovery and slow delivery ok")
        request,task.delay,HttpService.JSONEncode,HttpService.JSONDecode,CB.DirectDeliver=transport,delay,encode,decode,deliver
        FH.MatchOn,FH.AmBeast=oldMatch,oldBeast
    end
    assert(not Cmd.Intent("hit Alex jk") and Cmd.Intent("don't follow me")=="stop")
    for q,intent in pairs({
        ["go around now"]="circle",["go around me"]="circle",["tango jump 2x"]="jump",
        ["can u tilthead?"]="tilt",["do a little dance for me"]="dance",["dont follow me now"]="stop",
        ["can u find me a computer"]="find",["find me a computer pls tango"]="find",
        ["hit Alex and tie them up and take them to a tube"]="capture",
        ["tie Alex up and put him in a pod"]="capture",
    }) do assert(Cmd.Intent(q)==intent,q) end
    assert(Cmd.jumpCount("jump 2x")==2 and Cmd.jumpCount("jump twice")==2)
    local q=p
    local real,wait,chat,last,out,lastSend,lastBot,thread=os,task.wait,FH.Chat,CB.LastHumanAt,CB.OutAt,CB.LastSend,CB.LastBotAt,CB.PlayerThread
    local now=real.clock()
    os={clock=function() return now end}
    task.wait=function(d) now+=math.max(d,0.001) end
    local spawn,pending=task.spawn
    task.spawn=function(fn)pending=fn end
    local sentCount=0
    FH.Chat=function()sentCount+=1 return true end
    assert(not CB.sendOnce("expired") and not CB.ChatSendBusy)
    pending()
    assert(sentCount==0)
    task.spawn=function(fn)fn()end
    assert(CB.sendOnce("test") and sentCount==1)
    for interrupt=1,3 do
        CB.LastHumanAt=now
        local sent,times={},{}
        FH.Chat=function(line)
            table.insert(sent,line)
            table.insert(times,now)
            if #sent==interrupt then CB.LastHumanAt=now end
            return true
        end
        local item={player=q,tok=CB.Token,at=now,mode=CB.Mode,turn=interrupt,
            extra="i get the goals argument",third="but who's creating those chances?"}
        assert(CB.DirectSend(item,"messi tbh",nil,nil,{queue={}}))
        assert(sent[1]=="Messi tbh" and #sent==interrupt)
        assert(CB.localChat.heard[q.UserId].count==interrupt)
        if interrupt>=2 then assert(sent[2]==item.extra) end
        if interrupt==3 then assert(sent[3]==item.third) end
        for k=2,#times do
            local gap=times[k]-times[k-1]
            assert(gap>=2 and gap<=4,"unexpected delay "..gap)
        end
    end
    task.spawn=spawn
    print("three messages, interruption and 2-4 second gaps ok")
    os,task.wait,FH.Chat,CB.LastHumanAt,CB.OutAt,CB.LastSend,CB.LastBotAt,CB.PlayerThread=real,wait,chat,last,out,lastSend,lastBot,thread
end
key("Five") assert(not CB.Active)
assert(not CB.Active)
print("chat ok")
-- FTF v7.2 command samples, mapped to v5 actions. This tests classification only.
local classified=0
for expected, examples in pairs({
    find = {
        "find me a pc", "can you look for a pc", "go find a computer",
        "look around for a pc", "help me find a computer", "search this area for a pc",
        "see if there's a computer nearby", "find us another pc", "check the next rooms for a computer",
        "can you locate a pc",
    },
    farm = {
        "hack this pc", "start hacking", "work on this computer",
        "keep hacking", "finish this pc", "go hack that computer",
        "take this computer", "can you hack it", "use the pc",
        "finish hacking this one",
    },
    rescue = {
        "go rescue them", "save our teammate", "get them off the pod",
        "free them", "go get the captured player", "help them out",
        "rescue our friend", "get them out", "can you save them",
        "go for the rescue",
    },
    follow = {
        "follow me", "come with me", "stay close",
        "keep up with me", "come here", "stick with me",
        "don't leave me", "walk with me", "run with me",
        "stay near me",
    },
    move = {
        "go to the library", "head to storage", "move to the office",
        "go to my marker", "go where i pinged", "come to me",
        "meet me at the exit", "go to that player", "head over to the marked spot",
        "move to the place i pointed at",
    },
    circle = {
        "circle around me", "go around me", "run circles around me",
        "do a lap around me", "orbit around me", "walk around me",
        "go round me", "circle me", "run around me",
        "do laps around me",
    },
    jump = {
        "jump", "hop", "jump up and down",
        "keep jumping", "jump three times", "do a jump",
        "hop a few times", "jump once", "jump five times",
        "start jumping",
    },
    crawl = {
        "crawl", "get down", "go prone",
        "stay low", "crawl over here", "crawl to me",
        "get on the ground", "lie down",
    },
    stop = {
        "stop crawling", "stand up",
    },
    hit = {
        "attack alex", "go after sam", "chase that survivor",
        "go hit jordan", "hunt down taylor", "go fight alex",
        "target the survivor", "attack the player i marked", "go chase them",
    },
    capture = {
        "get that survivor",
        "put them in a pod", "capture alex", "freeze the survivor",
        "take them to the pod", "put him in the freeze pod", "put her in a pod",
        "pod them", "go capture that player", "freeze them",
        "carry them to the pod",
    },
}) do
    for _, message in ipairs(examples) do
        assert(Cmd.Intent(message)==expected,message)
        classified+=1
    end
end
assert(classified==100)
for _, message in ipairs({"after school", "to be honest", "hit me up", "do not attack Alex", "get me a joke", "can u get me out of here", "get me a coffee", "if you can get me", "i got lost in a book", "get better", "he said get me", "get me a new pc", "where is my pc charger"}) do
    assert(not Cmd.Intent(message),message)
end
for _,msg in ipairs({"tango can u find a pc for me","find me a pc","where is the last pc","show me the nearest computer",
    "get me a pc","get us a computer","where can i hack","show me where the pc is","any pcs nearby","can u lead me to a pc","take us to a red pc","i can't find a pc","tìm giúp máy tính","pc ở đâu","đi tìm máy"}) do
    assert(Cmd.Intent(msg)=="find",msg)
end
assert(Cmd.Intent("tango go to the exit")=="escape")
print("100 command samples and negative cases ok")
local function mainEmotes()
    local names={}
    for _,obj in ipairs(instances) do
        if obj.Parent==Hub.page and obj.ClassName=="TextButton" then
            local index,name=obj.Text:match("^(%d)%. (.+)")
            if index then names[tonumber(index)]=name end
        end
    end
    return table.concat(names,",")
end
local mainNames="Tilt Head,Typing,Head Sway,Head Sorry,Head Shake"
key("Tab") assert(Hub.page.Visible and mainEmotes()==mainNames)
key("Five") assert(not CB.Active)
local selectedColor
local function selected(i)
    for _,obj in ipairs(instances) do
        if obj.Parent==Hub.page and obj.ClassName=="TextButton" and obj.Text:match("^"..i.."%. ") then
            selectedColor=selectedColor or obj.TextColor3
            return obj.TextColor3==selectedColor
        end
    end
end
key("C") key("C")
assert(selected(5))
local third=Hub.lastItem
assert(third.mult==8)
key("Four")
assert(not selected(5) and selected(4) and EM.EmoteMult()==1)
key("F") assert(Hub.multi)
key("C") key("C")
local previous=Hub.lastItem
key("Three")
assert(selected(3) and selected(4) and previous.mult==8 and Hub.lastItem.mult==1)
key("F")
assert(not Hub.multi and selected(3) and not selected(4))
Hub.clear()
for _,rate in ipairs({0.1,8,32,1}) do key("C") assert(EM.EmoteMult()==rate) end
assert(uiLocked) key("P") assert(not uiLocked) key("P") assert(uiLocked)
key("Q") assert(mainEmotes()=="Cough,Enrage,Goon,Dance,Fling")
for i=3,21 do
    key("Q")
    local names=mainEmotes()
    if i==3 then assert(names=="Manipulate,Drink,Unfold,Bomb,Painting",names) end
    if i==4 then assert(names=="Cancel,Overwhelmed,Freezing Hands,NoHead,Pray",names) end
    if i==16 then assert(names=="Walk Loop,Spinner,Fall Loop,Tool Handle,Jeff Run",names) end
    assert(#names:split(",")==5 and names~=mainNames,names)
end
key("Q") assert(mainEmotes()==mainNames)
key("Tab") assert(not Hub.page.Visible) key("Tab") key("Tab") assert(Hub.page.Visible and mainEmotes()==mainNames)
key("Q")
key("Tab") key("Tab")
key("Six") assert(Hub.page.Visible)
key("Six") assert(not Hub.page.Visible)
UserInputService.GetFocusedTextBox=yes
key("Five") assert(not CB.Active)
UserInputService.GetFocusedTextBox=none
key("V") assert(Btn.Spider.TextColor3==GREEN)
key("V") assert(Btn.Spider.TextColor3~=GREEN)
do
    assert(#Hub.groups==21 and Hub.groups[14].name=="Effects" and Hub.groups[15].name=="Music")
    local scratch=Hub.groups[8][5]
    assert(scratch.name=="Head Scratch" and scratch.layers[1].id==243592320 and scratch.layers[2].id==272761516)
    assert(Hub.groups[14][1].name=="I beg U" and Hub.groups[14][1].freezeEnd)
    local ids,heads,freezes={},{},{}
    for index,group in ipairs(Hub.groups) do
        assert(#group==5)
        for _,entry in ipairs(group) do
            if entry.id then ids[entry.id]=true end
            if entry.freezeEnd then freezes[entry.name]=true end
            if entry.head then
                assert(not heads[entry.id] and (index==1 or index>=5 and index<=8))
                heads[entry.id]=entry
                assert(entry.layers[1].id==entry.id and entry.speed==(entry.id==466761832 and 0.8 or 1))
                if entry.id==85721204 then
                    assert(#entry.layers==2 and entry.layers[2].id==126741747 and entry.layers[2].time==2.15)
                elseif entry.id==466755434 or entry.id==466761832 then
                    assert(#entry.layers==1)
                else
                    assert(#entry.layers==3 and entry.layers[2].id==289338750 and entry.layers[3].id==101862746)
                    assert(entry.layers[2].time==0 and entry.layers[3].time==0)
                end
            end
        end
    end
    for _,name in ipairs({"Head Robot 1","I beg U","NoHead"})do assert(freezes[name]) freezes[name]=nil end
    assert(not next(freezes))
    for _,id in ipairs({93693205,85721204,45036843,216937924,160934530,160934142,252557606,101004654,
        120735709,105211514,132546884,94332152,95424077,162250536,95389971,182749109,233322916,
        248263260,218504594,95415492,466761832,466755434})do
        assert(heads[id],tostring(id))
        heads[id]=nil
    end
    assert(not next(heads))
    for _,id in ipairs({398077299,398078743,78674033,79155095,79155055,94331086,128853357,
        30235165,87684948,420461070,182463144,93642075,125764500,247748354,45504977,122342062,56146409,56153856}) do
        assert(not ids[id])
    end
    for _,id in ipairs({45832220,52155014,101862746,68339848,68433924,90814669,243663079,
        299246734,45733005,96619712,170720901,1029272316,1149315807,2954124238}) do assert(ids[id]) end
    local worship=Hub.groups[12][4]
    assert(worship.name=="Worship" and worship.once and worship.sequence)
    assert(worship.layers[1].id==56146409 and worship.layers[2].id==56153856)
    local plays={}
    local function track(id)
        local stopped={}
        function stopped:Connect(cb)
            self.fire=cb
            return {Disconnect=function() self.fire=nil end}
        end
        return {Length=3,Stopped=stopped,Play=function(self,fade,w,speed)
            table.insert(plays,{id,speed})
            self.IsPlaying=true
        end}
    end
    local first,last=track(1),track(2)
    local st={tracks={first,last},preparing=true,at=os.clock()}
    last.Length=0
    Hub.beginPrepared(worship,st)
    assert(st.preparing and #plays==0)
    last.Length=3
    Hub.beginPrepared(worship,st)
    assert(#plays==1 and plays[1][1]==1)
    local endFirst=first.Stopped.fire
    worship.mult=8
    endFirst()
    endFirst()
    assert(#plays==2 and plays[2][1]==2 and plays[2][2]==8)
    last.Stopped.fire()
    assert(st.finished and not st.endConn)
    worship.mult=1
    st={tracks={first,last},preparing=true,at=os.clock()}
    Hub.beginPrepared(worship,st)
    st.disposed=true
    first.Stopped.fire()
    assert(#plays==3 and plays[3][1]==1,"late Worship after manual stop")
    local arms=track(2)
    Hub.beginPrepared(Hub.groups[6][2],{tracks={track(1),arms},preparing=true,at=os.clock()})
    assert(plays[4][1]==2 and plays[4][2]==0 and arms.TimePosition==2.15 and plays[5][1]==1)
    local tr={Length=0,TimePosition=0,Speed=1,IsPlaying=true,AdjustSpeed=function(t,n)t.Speed=n end}
    local state={}
    Hub.holdEnd(state,tr,false)
    assert(not state.frozen)
    tr.Length,tr.TimePosition=2,1.99
    Hub.holdEnd(state,tr,false)
    assert(state.frozen and tr.Speed==0 and tr.TimePosition>1.98)
    tr.TimePosition,tr.Speed=0,32
    state={}
    Hub.holdEnd(state,tr,false)
    assert(not state.frozen)
    Hub.holdEnd(state,tr,true)
    assert(state.frozen and tr.Speed==0 and tr.TimePosition>1.98)
    print("21 five-slot tabs, all 22 V17 head clips, Worship transition/cancel, Head Scratch and end poses ok")
end
print("tabs spider ok")
key("Zero") assert(Follow.AutoFarm and AH.Active and AR.Active)
key("Eight") assert(Follow.Picking and not Follow.AutoFarm)
key("One") assert(Follow.Target==p and AH.Active and AR.Active and FH.MotionValid(Follow.Token))
do
    -- BEGIN replay vectors
    local function vec(x,y,z)
        local m = math.sqrt(x*x+y*y+z*z)
        return setmetatable({X=x,Y=y,Z=z,Magnitude=m}, {
            __index=function(a,k) if k=="Unit" then return vec(x/m,y/m,z/m) elseif k=="Dot" then return function(u,v)return u.X*v.X+u.Y*v.Y+u.Z*v.Z end end end,
            __add=function(a,b) return vec(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end,
            __sub=function(a,b) return vec(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end,
            __unm=function(a) return vec(-a.X,-a.Y,-a.Z) end,
            __mul=function(a,b) return vec(a.X*b,a.Y*b,a.Z*b) end,
        })
    end
    Vector3.new=vec
    local a,b=node({Position=vec(0,0,0)}),node({Position=vec(14,0,0),AssemblyLinearVelocity=vec(0,0,0),Parent=p})
    local hum=node({Health=100,HipHeight=2})
    LocalPlayer.Character=node({FindFirstChild=function()return a end, FindFirstChildOfClass=function()return hum end})
    p.Character=node({FindFirstChild=function()return b end})
    -- END replay vectors
    do
        local oldGet,oldRole,oldStat,oldBoard=GetCurrentMap,FH.AmBeast,FH.Stat,TradeBoard.Find
        local farm,hide,rescue,target=Follow.AutoFarm,AH.Active,AR.Active,Follow.Target
        Follow.AutoFarm,AH.Active,AR.Active,Follow.Target=false,false,false,nil
        local oldSpots,oldDoors,oldC,oldIndex,oldHide=HideTP.GetSpots,ExitDoors,LocalPlayer.Character,tpIndex,hideIndex
        local map,beast=node({Parent=Workspace}),false
        GetCurrentMap=function()return map end
        FH.AmBeast=function()return beast end
        FH.Stat=function(_,key) if key==FH.BEASTN then return {Value=beast} end end
        local log={}
        LocalPlayer.Character=node({PrimaryPart=a,Parent=Workspace,PivotTo=function(_,goal)table.insert(log,goal)end})
        local function spot(name,i)
            return {Inst=node({Name=name,Parent=map,IsDescendantOf=function(self,m)return self.Parent==m end}),Pos=vec(i,0,0),Goal=name}
        end
        local list={spot("Locker_A",12),spot("Locker_B",17),spot("Locker_near",1),spot("Cabinet",16),spot("Locker_gone",20),spot("Blocker",11)}
        list[5].Inst.Parent=nil
        HideTP.GetSpots=function()return list end
        TradeBoard.Find=none
        local function exit(name)
            return node({Parent=Workspace,IsA=function(_,k)return k=="BasePart" end,GetPivot=function()
                return setmetatable({},{__mul=function()return name end})
            end})
        end
        tpIndex,ExitDoors=1,{exit("exit1"),exit("exit2")}
        local function press(expected)
            local n=#log
            key("Y")
            local goal=log[n+1]
            assert(#log==n+1 and (goal==expected or expected=="locker" and (goal=="Locker_A" or goal=="Locker_B")),
                "Y expected "..expected.." got "..tostring(goal))
        end
        press("exit1")
        beast=true
        Follow.AutoFarm=true
        key("Y")
        Follow.AutoFarm=false
        assert(#log==1 and not HideTP.yRound)
        press("locker")
        assert(hideIndex==oldHide)
        press("exit2")
        press("exit1")
        beast=false
        HideTP.resetY()
        beast=true
        press("locker")
        press("exit2")
        map=node({Parent=Workspace})
        list={spot("Locker_B",17)}
        press("locker")
        press("exit1")
        beast=false
        press("exit2")
        beast=true
        list={}
        press("exit1")
        list={spot("Locker_A",12)}
        press("exit2")
        print("Y Beast once per round, blocked input, map and role changes, no locker, preserved exit order ok")
        HideTP.yRound=nil
        Follow.AutoFarm,AH.Active,AR.Active,Follow.Target=farm,hide,rescue,target
        GetCurrentMap,FH.AmBeast,FH.Stat,TradeBoard.Find=oldGet,oldRole,oldStat,oldBoard
        HideTP.GetSpots,ExitDoors,LocalPlayer.Character,tpIndex,hideIndex=oldSpots,oldDoors,oldC,oldIndex,oldHide
        assert(CB.gestureCue("hi Tango")=="wave" and CB.gestureCue("gg")=="cheer")
        assert(not CB.gestureCue("you left me") and not CB.gestureCue("did we win?"))
        do
            local speak,match,motion,oldCtl,oldTarget=CB.CanSpeak,FH.MatchOn,FH.MotionActive,Ctl.On,Follow.Target
            local oldH,oldR,oldMath,oldTrue=GetHumanoid,RootNow,math,FH.True
            local poses={}
            CB.CanSpeak,FH.MatchOn,FH.MotionActive,Ctl.On,Follow.Target=yes,none,none,none,nil
            local actor={Health=100,MoveDirection=vec(0,0,0),PlayEmote=function(_,name)table.insert(poses,name)end}
            GetHumanoid,RootNow,FH.True=function()return actor end,function()return a end,none
            math=setmetatable({random=function(n)return n==4 and 1 or 80 end},{__index=oldMath})
            local item={player=p,text="hey",tok=CB.Token,mode="normal",at=os.clock()}
            CB.gesture(item)
            CB.gesture(item)
            assert(#poses==1 and poses[1]=="wave","one native wave")
            CB.nextGesture=nil
            item.text="gg"
            FH.MatchOn=yes
            CB.gesture(item)
            FH.MatchOn=none
            actor.MoveDirection=vec(1,0,0)
            CB.gesture(item)
            assert(#poses==1,"no emote in match or moving")
            actor.MoveDirection=vec(0,0,0)
            CB.gesture(item)
            assert(poses[2]=="cheer")
            CB.nextGesture=nil
            GetHumanoid,RootNow,math,FH.True=oldH,oldR,oldMath,oldTrue
            CB.CanSpeak,FH.MatchOn,FH.MotionActive,Ctl.On,Follow.Target=speak,match,motion,oldCtl,oldTarget
            print("native lobby emotes, cooldown and movement suppression ok")
        end
    end
    do
        local beast,oldToggle,wait,original=FH.AmBeast,toggleInvisibility,RunService.Heartbeat.Wait,a.CFrame
        local role,steps=false,{}
        FH.AmBeast=function() return role end
        toggleInvisibility=function()
            invis_on=not invis_on
            table.insert(steps,invis_on and "hide" or "show")
        end
        RunService.Heartbeat.Wait=function()
            assert(invis_on)
            table.insert(steps,"frame")
            a.CFrame=vec(27,88,13)
            Hub.lostHammer()
        end
        local start=vec(7,100,-12)
        a.CFrame=start
        key("K")
        assert(a.CFrame==start and #steps==0)
        role=true
        key("K")
        assert(a.CFrame.X==7 and a.CFrame.Y==-3750 and a.CFrame.Z==-12)
        assert(table.concat(steps,",")=="hide,frame,show" and not Hub.losingHammer and not invis_on)
        RunService.Heartbeat.Wait=function()role=false end
        a.CFrame=start
        invis_on=true
        key("K")
        assert(not invis_on and a.CFrame==start and not Hub.losingHammer)
        key("U")
        assert(#steps==4)
        FH.AmBeast,toggleInvisibility,RunService.Heartbeat.Wait,a.CFrame=beast,oldToggle,wait,original
        print("LostHammer role, origin, reentry and cleanup ok")
    end
    local result,blocked,down,match
    FH.MatchOn=function()return match end
    local actualTrue=FH.True
    FH.InMatchPlayer=yes
    FH.True=function(t,f)return down and t==p and f==FH.RAG end
    FH.Stat=function(_,flag)if flag==FH.BEASTN then return {Value=false} end end
    FH.RefreshFilter=none
    FH.ExitOpen=function()return false end
    FH.ApproachClear=function()return not blocked end
    FH.GoalOnFloor=yes
    FH.Ground=function(pt)return pt,{Normal=vec(0,1,0)}end
    AR.Pending=function()return false end
    Follow.WalkTo=function(t,goal,stop,abort)
        assert(not abort() and goal())
        result=down and "guard" or "route"
        return "arrived"
    end
    task.wait=coroutine.yield
    for _,case in ipairs({{false,false,false,"route"},{true,false,false,"route"},{false,true,true,"guard"},{false,false,true,"route"}}) do
        blocked,down,match,result=case[1],case[2],case[3],nil
        local co=coroutine.create(Follow.Main)
        local ok,err=coroutine.resume(co,Follow.Token,p)
        assert(ok,tostring(err))
        assert(result==case[4],case[4])
        coroutine.close(co)
    end
    do
        local plane,vel,orig,walk=Follow.GoalOnFloor,b.AssemblyLinearVelocity,b.Position,Follow.WalkTo
        local prevCF=b.CFrame
        b.CFrame={LookVector=vec(1,0,0)}
        Follow.GoalOnFloor=yes
        local state={}
        b.AssemblyLinearVelocity=vec(0,0,14)
        assert(Follow.lead(state,a,b,true,1)==b.Position)
        local peek=Follow.lead(state,a,b,true,1.11)
        assert(peek.Z>0 and peek.Z<=5 and peek.X==b.Position.X)
        assert(Follow.lead(state,a,b,false,1.24).Z<peek.Z)
        b.AssemblyLinearVelocity=vec(0,0,-14)
        assert(Follow.lead(state,a,b,true,1.35)==b.Position,"reversed")
        blocked=true
        assert(Follow.lead(state,a,b,true,1.46)==b.Position,"wall")
        blocked=false
        Follow.GoalOnFloor=none
        assert(Follow.lead(state,a,b,true,1.57)==b.Position,"ledge")
        Follow.GoalOnFloor=yes
        b.Position=vec(14,8,0)
        assert(Follow.lead(state,a,b,true,1.68)==b.Position,"stairs")
        b.Position=vec(4.7,0,0)
        b.AssemblyLinearVelocity=vec(13,0,0)
        local legs=0
        Follow.WalkTo=function()legs+=1 return "arrived" end
        local runner=coroutine.create(Follow.Main)
        for _,distance in ipairs({4.7,5.5,5.3,5.8,5.6,5.9,5.4,6.0}) do
            b.Position=vec(distance,0,0)
            assert(coroutine.resume(runner,Follow.Token,p))
            assert(legs==0,"twitching near leader")
        end
        b.Position=vec(8,0,0)
        for _=1,3 do if legs==0 then assert(coroutine.resume(runner)) end end
        assert(legs==1,"resume moving with leader")
        coroutine.close(runner)
        Follow.GoalOnFloor,b.AssemblyLinearVelocity,b.Position,Follow.WalkTo=plane,vel,orig,walk
        b.CFrame=prevCF
        print("lead bounds, wall, ledge, turn, stair and Follow hysteresis ok")
    end
    -- Only use reachable stair samples, never the point directly overhead.
    local landing=vec(8,3,0)
    local stamp=os.clock()
    Follow.trailRoot=b
    Follow.trail={{pos=landing,at=stamp},{pos=vec(8,12,0),at=stamp+0.01}}
    assert(Follow.trailGoal(a,b,stamp-1).pos==landing)
    assert(not Follow.trailGoal(a,b,stamp))
    local oldWalk=Follow.WalkTo
    local routed
    Follow.WalkTo=function(t,goal,stop,abort,opts)
        assert(opts.followPlayer and opts.windows and not abort())
        routed=goal()
        return "arrived"
    end
    b.Position=vec(0,12,0)
    local stairs=coroutine.create(Follow.Main)
    assert(coroutine.resume(stairs,Follow.Token,p))
    assert(routed==landing)
    coroutine.close(stairs)
    Follow.trail={}
    b.Position=vec(14,0,0)
    local captured=false
    FH.True=function(t,f)return t==p and ((not captured and f==FH.RAG) or (captured and f==FH.CAP)) end
    local cancelled
    Follow.WalkTo=function(t,goal,stop,abort)
        assert(not abort() and goal()~=b.Position)
        captured=true
        cancelled=abort()
        return "abort"
    end
    local guard=coroutine.create(Follow.Main)
    assert(coroutine.resume(guard,Follow.Token,p))
    assert(cancelled,"guard must yield to pod rescue")
    coroutine.close(guard)
    Follow.WalkTo=oldWalk
    FH.True=function()return false end
    -- Follow a stopped target from directly in front, then break pose on typing.
    local oldClock=os
    local now=oldClock.clock()
    os={clock=function()return now end}
    local forward=vec(-1,0,0)
    forward.Dot=function()return 1 end
    b.CFrame=node({LookVector=forward})
    a.Position=vec(9.4,0,0)
    a.AssemblyLinearVelocity=vec(0,0,0)
    a.CFrame=node({LookVector=vec(1,0,0)})
    local turn
    a.CFrame.Lerp=function(cf,goal,amount) turn=amount return cf end
    assert(not Follow.greetTurn(a,vec(-1,0,0),0.016))
    assert(turn>0 and turn<0.02)
    local co=coroutine.create(Follow.Main)
    for i=1,8 do
        assert(coroutine.resume(co,Follow.Token,p))
        if Hub.followTilt then break end
        now+=1
    end
    assert(Hub.followTilt==Follow.Token,"stationary tilt")
    FH.True=function(t,f)return t==p and f==FH.HACK_TYPING end
    assert(coroutine.resume(co))
    assert(not Hub.followTilt,"typing cancels tilt")
    coroutine.close(co)
    FH.True=function() return false end
    co=coroutine.create(Follow.Main)
    assert(coroutine.resume(co,Follow.Token,p))
    now+=12
    for i=1,5 do
        assert(coroutine.resume(co))
        assert(not Hub.followTilt,"no endless tilt for AFK target")
    end
    result=nil
    b.Position=vec(40,0,0)
    for i=1,4 do
        assert(coroutine.resume(co))
        if result then break end
    end
    assert(result=="route","resume after AFK")
    b.Position=vec(14,0,0)
    coroutine.close(co)
    os=oldClock
    FH.True=function(t,f)return down and t==p and f==FH.RAG end
    a.Position=vec(0,0,0)
    print("follow dispatch ok")
    -- H must release both inputs without moving the root. All server calls are mocks.
    do
    local oldMap,oldPods,oldInfo=GetCurrentMap,AR.Pods,AR.PodInfo
    local oldSpawn,oldWait,oldLookup=task.spawn,task.wait,RepStore.FindFirstChild
    local rootPos=a.Position
    local trigger=node({Name="PodTrigger",Position=vec(40,0,0)})
    local map=node({GetDescendants=function()return {trigger} end})
    local pod={trig=trigger,ev=node(),occupant=node()}
    local calls={}
    GetCurrentMap=function()return map end
    AR.Pods=function()return {} end
    AR.PodInfo=function(tr)if tr==trigger then return pod end end
    RepStore.FindFirstChild=function(self,name)
        if name=="RemoteEvent" then
            return {FireServer=function(_,_,input,value) table.insert(calls,input..tostring(value)) end}
        end
    end
    task.spawn=function(callback) callback() end
    task.wait=function() pod=nil end
    TriggerAutoHelpSilent()
    assert(not Hub.helpBusy and a.Position==rootPos)
    assert(table.concat(calls,",")=="Triggertrue,Actiontrue,Actionfalse,Triggerfalse")
    GetCurrentMap,AR.Pods,AR.PodInfo=oldMap,oldPods,oldInfo
    task.spawn,task.wait,RepStore.FindFirstChild=oldSpawn,oldWait,oldLookup
    print("nested pod and help release ok")
    end
    CB.Active=true
    do
    local speak=CB.Say
    CB.Say=none
    b.Position=vec(4,0,0)
    Cmd.watchFollow(p,p)
    local q=CB.followQuestion
    assert(Cmd.arrived(q))
    blocked=true
    assert(not Cmd.arrived(q))
    blocked=false
    assert(not Cmd.resolveFollow(p,"yes"))
    q.askedAt=os.clock()
    assert(not Cmd.resolveFollow(LocalPlayer,"yes"))
    assert(Cmd.resolveFollow(p,"no") and Follow.Target==p)
    Cmd.watchFollow(p,p)
    q=CB.followQuestion
    q.askedAt=os.clock()
    local oldStop,oldAll=Follow.Stop,Follow.AutoAll
    local stopped,resumed=false,false
    local oldStat,oldTrue=FH.Stat,FH.True
    FH.Stat=none
    FH.True=none
    assert(Cmd.followStatus(q,10)=="near")
    assert(Cmd.followStatus(q,24)=="near" and Cmd.followStatus(q,69.99)=="near")
    assert(Cmd.followStatus(q,70)=="done")
    FH.True=function(t,f)return t==p and f==FH.HACK_TYPING end
    assert(Cmd.followStatus(q,71)=="busy" and Cmd.followStatus(q,200)=="busy")
    FH.True=none
    FH.Stat=function(_,f) if f==FH.HACK_EVENT then return {Value=true} end end
    assert(Cmd.followStatus(q,270)=="busy")
    FH.Stat=none
    q.stay=true
    assert(Cmd.followStatus(q,271)=="near" and Cmd.followStatus(q,330.99)=="near")
    assert(Cmd.followStatus(q,331)=="done")
    local close=b.Position
    b.Position=vec(80,12,0)
    assert(Cmd.followStatus(q,332)=="travel")
    assert(Cmd.followStatus(q,365)=="done")
    b.Position=close
    assert(Cmd.followStatus(q,366)=="near","travel is not AFK")
    b.Position=vec(7,0,0)
    assert(Cmd.followStatus(q,425)=="near" and Cmd.followStatus(q,426)=="near")
    b.Position=close
    local token=q.token
    q.token=-1
    assert(not Follow.finishChat(q),"a stale chat must never override a manual selection")
    q.token=token
    FH.Stat,FH.True=oldStat,oldTrue
    Follow.Stop=function()stopped=true end
    Follow.AutoAll=function(on)resumed=on end
    assert(Cmd.resolveFollow(p,"yes") and stopped and resumed and not Follow.chatJob)
    Follow.Stop,Follow.AutoAll=oldStop,oldAll
    CB.Say=speak
    print("follow arrival, ownership and replies ok")
    end
    for _,phrase in ipairs({"try hit me again and put me in the pod","hit me and capture me","capture me"}) do
        local action,target=Cmd.gameRequest(phrase)
        assert(action=="capture" and target=="me",phrase)
    end
    assert(select(2,Cmd.gameRequest("hit me then"))=="me")
    assert(not Cmd.Intent("don't try to hit me"))
    do
        -- BEGIN replay keyboard
        local oldNow,oldWait,roster=os,task.wait,Players.GetPlayers
        local stat,trueFlag,done,clear,slots,move,mark=FH.Stat,FH.True,FH.Done,FH.ComputerContactClear,FH.CompTriggers,FH.Move,FH.MarkWork
        local hold,release,contact,gate=Follow.Hold,Follow.Release,FH.SetContactApproach,Ctl.Gate
        local prevA,prevB,prevV=a.Position,b.Position,b.AssemblyLinearVelocity
        local comp=node()
        local first=node({Parent=comp,Position=vec(1,0,0),FindFirstChild=function()return comp end})
        local side=node({Parent=comp,Position=vec(5,0,0),FindFirstChild=function()return comp end})
        local clock,presses,held,scenario
        a.Position,b.Position,b.AssemblyLinearVelocity=vec(0,0,0),vec(5.1,0,0),vec(0,0,0)
        FH.CompTriggers=function()return {first,side}end
        Players.GetPlayers=function()return {LocalPlayer,p}end
        FH.Stat=function(player,key)
            if key==FH.HACK_EVENT then return {Value=first} end
            if key==FH.HACK_INPUT then return {Value=player==p or held and scenario=="own"} end
            if key==FH.HACK_PROGRESS then return {Value=(clock-10)/10} end
        end
        FH.True=actualTrue
        assert(FH.ComputerSlotTaken(comp,first) and not FH.ComputerSlotTaken(comp,side))
        Players.GetPlayers=function()return {LocalPlayer}end
        FH.ComputerContactClear,FH.Move,FH.SetContactApproach,FH.MarkWork,Ctl.Gate=yes,yes,none,none,none
        os={clock=function()return clock end}
        task.wait=function(dt)clock+=dt assert(clock<18,"PC stall")end
        Follow.Hold=function()
            if not held then presses+=1 end
            held=true
            return scenario~="refused"
        end
        Follow.Release=function()held=false end
        -- END replay keyboard
        FH.Done=function()return scenario=="own" and clock>=13 end
        for _,case in ipairs({"shared","refused","own"}) do
            clock,presses,held,scenario=10,0,false,case
            local result=FH.ComputerContact(77,comp,first,none)
            assert(not held)
            if case=="own" then assert(result=="done" and presses==1)
            else assert(result=="unconfirmed" and clock<13 and presses<=2,case) end
        end
        -- A real monotonic clock changes between reads in one frame.
        os={clock=function()clock+=0.000002 return clock end}
        for _,case in ipairs({"plateau","pulse","join","dropped","flat","stop"}) do
            clock,presses,held=0,0,false
            task.wait=function(dt) clock+=dt assert(clock<62,"PC loop") end
            FH.Done=function()return clock>=60 end
            Players.GetPlayers=function()
                return case=="join" and clock>4 and {LocalPlayer,p} or {LocalPlayer}
            end
            FH.Stat=function(who,key)
                if key==FH.HACK_EVENT and not(case=="dropped" and clock>6 and clock<6.85) then
                    return {Value=who==p and side or first}
                end
                if key==FH.HACK_INPUT then
                    return {Value=who==p or held and ((case~="pulse" and case~="join") or clock<0.15)}
                end
                if key==FH.HACK_PROGRESS then
                    local meter=math.floor((clock-math.clamp(clock-2,0,4.55))*4)/250
                    return {Value=case=="flat" and 0 or meter}
                end
            end
            local result=FH.ComputerContact(77,comp,first,function()return case=="stop" and clock>5 end)
            if case=="join" or case=="flat" then
                assert(result=="unconfirmed" and clock<8 and presses==2,case)
            elseif case=="stop" then assert(result=="stopped" and clock<5.1)
            else assert(result=="done" and presses==1,case) end
            assert(not held)
        end
        clock,presses,held=0,0,false
        FH.Done=none
        task.wait=function(dt) clock+=dt assert(clock<2*Follow.HackMax+1,"stale typing") end
        FH.Stat=function(_,key)
            if key==FH.HACK_EVENT then return {Value=first} end
            if key==FH.HACK_TYPING then return {Value=held} end
        end
        assert(FH.ComputerContact(77,comp,first,none)=="timeout" and not held and presses==1)
        print("PC advancing clock, skill pause, first input pulse, teammate, signal loss and cancellation ok")
        a.Position,b.Position,b.AssemblyLinearVelocity=prevA,prevB,prevV
        FH.Stat,FH.True,FH.Done,FH.ComputerContactClear,FH.CompTriggers,FH.Move,FH.MarkWork=stat,trueFlag,done,clear,slots,move,mark
        Follow.Hold,Follow.Release,FH.SetContactApproach,Ctl.Gate=hold,release,contact,gate
        os,task.wait,Players.GetPlayers=oldNow,oldWait,roster
        print("PC selected side, shared progress, refused input and own typing ok")
    end
    do
        local facing,oldPos,other=a.CFrame,a.Position,b.Position
        local profile,cast,oldJump,beast=FH.MotionProfile,Workspace.Raycast,FH.LastJump,FH.AmBeast
        local move=hum.MoveDirection
        a.Position,a.CFrame,b.Position=vec(0,3,0),node({LookVector=vec(1,0,0)}),vec(8,3,0)
        hum.MoveDirection=vec(1,0,0)
        Workspace.Raycast=function(_,origin,dir)
            assert(origin.Y==4.25)
            if blocked then return {Distance=2} end
        end
        local chase={auto={},motion={}}
        assert(Cmd.observe(chase,a,b,10))
        blocked=true
        b.Position=vec(26,3,0)
        assert(not Cmd.observe(chase,a,b,11) and chase.lastPoint.X==8,"hidden position leaked")
        blocked=false
        assert(Cmd.observe(chase,a,b,12) and chase.lastPoint.X==26)
        FH.AmBeast=yes
        FH.LastJump=0
        local kind
        FH.MotionProfile=function()return kind,2 end
        Workspace.Raycast=function()return {Normal=vec(0,1,0),Position=vec(4,0,0)}end
        assert(not FH.BeastVault(hum,a,b.Position,{},10),"flat ground")
        for _,k in ipairs({"door","wall","stairs","jump2"}) do
            kind=k
            assert(not FH.BeastVault(hum,a,b.Position,{},10))
        end
        kind="jump"
        assert(FH.BeastVault(hum,a,b.Position,{},10))
        assert(not FH.BeastVault(hum,a,b.Position,{runnerUntil=11},10))
        assert(not FH.BeastVault(hum,a,b.Position,{carrying=true},10))
        assert(not FH.PeriodicSpaceStep() and not FH.NormalJump(hum))
        Workspace.Raycast=none
        assert(not FH.BeastVault(hum,a,b.Position,{},10),"blind jump over a void")
        FH.MotionProfile,Workspace.Raycast,FH.LastJump,FH.AmBeast=profile,cast,oldJump,beast
        a.CFrame,a.Position,b.Position,hum.MoveDirection=facing,oldPos,other,move
        print("Beast last visible point, floor, obstacles, landing, carry and Runner ok")
    end
    do
        local oldOs,oldLanes,oldMotion,oldFly=os,FH.LiveLanes,FH.Motion,FH.JumpFlight
        local prevA,prevB,prevSize=a.Position,b.Position,a.Size
        local prevRoot,prevSit,prevFloor=hum.RootPart,hum.Sit,hum.FloorMaterial
        local lane,move,runner,gate=FH.TraversalLane,FH.Move,Cmd.runnerStep,Ctl.On
        local tok,clock={owner="command",ok=yes,hunt=true},0
        os={clock=function()return clock end}
        FH.LiveLanes,FH.Motion,FH.JumpFlight=nil,{token=tok},nil
        a.Position,b.Position,a.Size=vec(0,3,0),vec(25,3,0),vec(2,2,1)
        hum.RootPart,hum.Sit,hum.FloorMaterial=a,false,Enum.Material.Grass
        Ctl.On=none
        assert(FH.RejectLane(tok,hum,b.Position,1),"hunt lost the blocked lane")
        assert(FH.LaneRejected(a.Position,b.Position,0))
        assert(not FH.LaneRejected(a.Position,b.Position,8))
        assert(not FH.LaneRejected(a.Position,vec(0,3,10),0) and not FH.LaneRejected(a.Position,vec(-5,3,0),0))
        clock=1.1
        assert(not FH.LaneRejected(a.Position,b.Position,0))
        do
            local prevSpeed,prevVelocity=hum.WalkSpeed,b.AssemblyLinearVelocity
            local mock,origin=FH.Motion,b.Position
            hum.WalkSpeed=16
            b.Position,b.AssemblyLinearVelocity=vec(4.7,3,0),vec(8,0,0)
            FH.Motion={token=tok}
            FH.TraversalLane=yes
            FH.Move=function(_,_,point) FH.Motion.aim=point return true end
            assert(Follow.matchPace(tok,hum,a,b))
            assert(math.abs(FH.Motion.pace.fraction-0.5)<0.001)
            FH.TraversalLane=none
            assert(not Follow.matchPace(tok,hum,a,b),"matched pace across a gap")
            hum.WalkSpeed,b.AssemblyLinearVelocity=prevSpeed,prevVelocity
            FH.Motion,b.Position=mock,origin
        end
        local steps,blockedAt,runnerChecks=0,nil,0
        local chase={}
        FH.TraversalLane=function(_,_,_,point) return not blockedAt or point.X<blockedAt end
        FH.Move=function(_,_,point)
            local step=point-a.Position
            assert(step.X>0 and step.Magnitude<=6.001,"unsafe or reversed step")
            steps+=1
            return true
        end
        Cmd.runnerStep=function()runnerChecks+=1 end
        for i=1,80 do
            clock+=0.05
            b.Position=vec(25+i*0.76,3,math.sin(i*0.04))
            assert(Cmd.pursue(tok,chase,a,b,b.Position,clock),"lost cadence")
            a.Position+=vec(0.8,0,0)
        end
        assert(steps==80 and runnerChecks==steps)
        blockedAt=a.Position.X+3
        assert(not Cmd.pursue(tok,chase,a,b,b.Position,clock) and steps==80)
        blockedAt=nil
        clock+=0.4
        for i=1,12 do
            clock+=0.05
            Cmd.pursue(tok,chase,a,b,b.Position,clock)
        end
        assert(steps<=88 and FH.LaneRejected(a.Position,b.Position,0),"kept pushing a hidden obstacle")
        -- The global route is still pending. Neither a direct path nor
        -- an eight-stud sidestep fits inside this narrow L-shaped hall.
        local ground,seg,route,cross,check,jump=Follow.GoalGround,FH.Seg,Follow.RouteProfile,
            Follow.CrossingPlan,Follow.OwnedLaneClear,FH.TryJump
        local vel=a.AssemblyLinearVelocity
        Follow.GoalGround,Follow.RouteProfile,Follow.CrossingPlan,FH.TryJump=none,none,none,none
        local cases,ray=0,Workspace.Raycast
        Workspace.Raycast=function()return {Normal=vec(-1,0,0)}end
        local function runHall(turn,width,dt,padding)
            clock+=8
            a.Position,a.AssemblyLinearVelocity=vec(0,3,0),vec(0,0,0)
            local state,goal,lastDir={},vec(17,3,turn*width),nil
            local function legal(_,_,_,from,to)
                for i=1,32 do
                    local x=from.X+(to.X-from.X)*(i/32)
                    local z=(from.Z+(to.Z-from.Z)*(i/32))*turn
                    if not ((math.abs(x)<=padding and z>=-0.5 and z<=width+padding)
                        or (x>=-padding and math.abs(z-width)<=padding)) then return false end
                end
                return true
            end
            Follow.OwnedLaneClear=legal
            FH.Seg=function(x,z,dir,y,length)
                local pt=vec(x,y,z)
                if legal(nil,nil,nil,pt,pt+dir*length) then return y end
            end
            FH.Move=function(_,_,point)
                assert(legal(nil,nil,nil,a.Position,point),"corner cut")
                local unit=(point-a.Position).Unit
                assert(not lastDir or unit:Dot(lastDir)>-0.7,"corner reversal")
                lastDir=unit
                a.Position+=unit*math.min(16*dt,(point-a.Position).Magnitude)
                a.AssemblyLinearVelocity=unit*16
                return true
            end
            for step=1,90 do
                if (goal-a.Position).Magnitude<=1.5 then break end
                clock+=dt
                assert(Follow.PlanStep(tok,hum,a,goal,0,state),"no step "..width.." at "..step.." z "..a.Position.Z)
            end
            assert((goal-a.Position).Magnitude<=1.5,"end of hall")
            cases+=1
        end
        for _,padding in ipairs({0.62,0.9}) do
            for _,dt in ipairs({1/30,1/20,1/15,1/12,0.095}) do
                for _,turn in ipairs({-1,1}) do
                    for n=16,65 do runHall(turn,n/5,dt,padding) end
                end
            end
        end
        Workspace.Raycast=ray
        assert(cases==1000)
        print("Beast 1000 narrow L turns without reversing, cutting through walls or stalling ok")
        a.AssemblyLinearVelocity=vel
        Follow.GoalGround,FH.Seg,Follow.RouteProfile,Follow.CrossingPlan,Follow.OwnedLaneClear,FH.TryJump=
            ground,seg,route,cross,check,jump
        do
            local oldA,oldB,oldReal,oldSlots,oldDone,oldDesk=Computers,ExitDoors,IsRealComputer,FH.CompTriggers,FH.Done,FH.KeyboardLane
            local map,back,front,here=node(),node(),node(),node()
            local q={map=map,visited={}}
            local function chair(comp,x)
                return {Parent=comp,Position=vec(x,3,0)}
            end
            local chairs={[back]={chair(back,-17)},[front]={chair(front,19)},[here]={chair(here,2),chair(here,7)}}
            Computers,ExitDoors,IsRealComputer,FH.Done,FH.KeyboardLane={here,back,front},{},yes,none,yes
            FH.CompTriggers=function(comp)return chairs[comp] end
            a.Position,a.AssemblyLinearVelocity=vec(0,3,0),vec(16,0,0)
            assert(Cmd.patrolGoal(q,a,clock)==front and q.visited[here],"turning around a desk")
            assert(FH.RejectLane(tok,hum,vec(8,3,0)))
            assert(Cmd.patrolGoal(q,a,clock)==back,"blocked patrol")
            q.visited[back]=clock
            assert(Cmd.patrolGoal(q,a,clock)==front,"patrol revisited previous machine")
            a.AssemblyLinearVelocity=vel
            Computers,ExitDoors,IsRealComputer,FH.CompTriggers,FH.Done,FH.KeyboardLane=oldA,oldB,oldReal,oldSlots,oldDone,oldDesk
            print("patrol momentum, blocked hall and alternate side of visited PC ok")
        end
        os,FH.LiveLanes,FH.Motion,FH.JumpFlight=oldOs,oldLanes,oldMotion,oldFly
        a.Position,b.Position,a.Size=prevA,prevB,prevSize
        hum.RootPart,hum.Sit,hum.FloorMaterial=prevRoot,prevSit,prevFloor
        FH.TraversalLane,FH.Move,Cmd.runnerStep,Ctl.On=lane,move,runner,gate
        print("Beast 80 continuous pursuit ticks, obstacle, invisible stop, alternate lane and expiry ok")
    end
    do
        -- Integrate leader and follower at irregular frame intervals.
        local gap,low,high=4.7,10,0
        for i=1,250 do
            local speed=i<80 and 16 or i<150 and 6 or 13
            local dt=i%3==0 and 0.09 or 0.05
            local pace=Follow.paceFraction(gap,speed,16)
            assert(pace and pace>0 and pace<=1,"pace stopped or sped up")
            gap+=(speed-16*pace)*dt
            low,high=math.min(low,gap),math.max(high,gap)
        end
        assert(low>=4.6 and high<=4.8 and not Follow.paceFraction(3,-5,16))
        assert(not Follow.paceFraction(4.7,0,16) and not Follow.paceFraction(11,16,16))
        assert(Follow.paceFraction(7,9,16)>Follow.paceFraction(4,9,16))
        local old=Workspace.Raycast
        local params=FH.SupportRays
        FH.SupportRays={}
        local comp=node()
        local desk=node({Name="Desk",CanCollide=true,IsDescendantOf=function(_,x)return x==comp end})
        local trig=node({Position=vec(3,0,0),Size=vec(1,2,3),CFrame={
            PointToObjectSpace=function(_,v)return vec(v.Z,0,3-v.X)end,
            PointToWorldSpace=function(_,v)return vec(3-v.Z,0,v.X)end}})
        local pos=vec(0,3,3)
        local point=FH.KeyboardPoint(trig,pos)
        assert(math.abs(point.X-2.45)<0.01 and math.abs(point.Z-0.08)<0.01 and point.Y==3)
        Workspace.Raycast=function()return {Instance=desk}end
        assert(not FH.KeyboardLane(comp,trig,pos,point),"path through desk")
        Workspace.Raycast=none
        assert(FH.KeyboardLane(comp,trig,pos,point))
        Workspace.Raycast,FH.SupportRays=old,params
        print("moving leader pace, approach speed, rotated keyboard inset and solid desk ok")
    end
    -- Simulate an in-range Beast command. Never issue actual mouse input.
    local swings=0
    local oldSay, oldBeast, oldClick, oldAim = CB.Say,FH.AmBeast,Cmd.Click,Cmd.AimBind
    FH.AmBeast=yes
    Cmd.AimBind=none
    CB.Say=none
    AH.Down=function()return false end
    CB.Active=true
    Cmd.ActiveId=Cmd.Token
    b.Position=vec(2.5,0,0)
    Cmd.Click=function()
        swings+=1
        if swings==3 then down=true end
    end
    task.wait=none
    local cam=Workspace.CurrentCamera
    local view=cam.CFrame
    Cmd.Face(b.Position,0.05)
    assert(cam.CFrame==view and CB.BeastClick==nil)
    Cmd.Hit(p,"hit",Cmd.Token)
    assert(swings==3 and not Cmd.ActiveId)
    do
        local oldMap,map=GetCurrentMap,node()
        local oldVIM,oldLinked,oldBind,oldFree=VIM,Cmd.linked,Cmd.bindClick,Cmd.freePod
        local oldContact,oldTriggers,oldTrue=FH.PodContactReady,AR.PodTriggers,FH.True
        local oldGoal,oldRoute=FH.PodRouteGoal,Follow.WalkTo
        local oldMove,steps,presses,releases=FH.Move,0,0,0
        local bound,near,locked,released=false,false,false,false
        local busy=node({Position=vec(5,0,0)})
        local empty=node({Position=vec(18,0,0)})
        GetCurrentMap=function()return map end
        AR.PodTriggers={busy,empty}
        Cmd.freePod=function(trig)return trig==empty and not locked end
        Cmd.linked=function(t)return t==p and bound end
        Cmd.bindClick=function(part) assert(part==b and down) bound=true return true end
        FH.PodContactReady=function(trig,_,r,margin)
            return near and trig==empty and (margin==3 or (margin<=0.12 and steps>0))
        end
        FH.Move=function(tok,h,goal)
            assert(tok.ok() and bound and goal==empty.Position)
            steps+=1
            a.Position=vec(16,0,0)
            return true
        end
        FH.PodRouteGoal=function(trig)return trig.Position end
        Follow.WalkTo=function(_,goal) assert(bound and goal()==empty.Position) a.Position=vec(13,0,0) near=true end
        FH.True=function(t,f)return t==p and ((f==FH.RAG and down) or (f==FH.CAP and locked)) end
        VIM={SendKeyEvent=function(_,pressed,key)
            assert(key==Enum.KeyCode.E and near and bound)
            if pressed then
                assert(steps>0 and Cmd.chase.phase=="pod")
                presses+=1
                locked=presses==2
            else
                releases+=1
                released=true
            end
        end}
        Cmd.ActiveId=Cmd.Token
        down=false
        Cmd.Click=function()
            assert(Cmd.chase and not Cmd.chase.capture)
            assert(Cmd.Process(p,"đưa thằng bị hit đi bắt đi"))
            assert(Cmd.chase.capture)
            assert(Cmd.Process(p,"capture me") and Cmd.chase.id==Cmd.Token)
            swings+=1
            down=true
        end
        Cmd.Hit(p,"hit Alex",Cmd.Token,nil,false)
        assert(locked and released and swings==4 and not Cmd.ActiveId)
        assert(presses==2 and releases==2 and steps>=2)
        FH.Move=oldMove
        assert(not Cmd.recentVictim(p))
        locked=false
        assert(Cmd.recentVictim(p)==p and not Cmd.recentVictim({}))
        down=false
        assert(Cmd.referenceTarget(p)==p and not Cmd.referenceTarget({}))
        down=true
        Cmd.lastHit.at-=26
        assert(not Cmd.recentVictim(p))
        local oldExec,oldSpawn=Cmd.Exec,task.spawn
        local resumed=0
        task.spawn=function(f,...)return f(...) end
        Cmd.Exec=function(player,action)
            assert(player==p and action=="capture")
            resumed+=1
        end
        Cmd.retry={id=Cmd.Token,speaker=p,target=p,character=p.Character,map=map,failedAt=os.clock(),capture=true}
        assert(Cmd.Process({},"try again?") and resumed==0)
        Cmd.retry.failedAt-=21
        assert(Cmd.Process(p,"try again?") and resumed==0)
        Cmd.retry.failedAt=os.clock()
        assert(Cmd.Process(p,"try again?") and resumed==1 and not Cmd.retry)
        Cmd.Exec,task.spawn=oldExec,oldSpawn
        -- Simulate a long chase, target recovery, a missed tether, a lost
        -- rope and a pod occupied on arrival. No wall-clock sleeps or input.
        do
            local prevClock,prevWait,prevClick=os,task.wait,Cmd.Click
            local clock,legs,swings,binds,trips=10,0,0,0,0
            os={clock=function()return clock end}
            task.wait=function(d)
                clock+=d or 0.05
                assert(clock<500,"pursuit failed to make progress")
            end
            local owner=node({Name="Casey",DisplayName="Casey",UserId=77,Parent=Players})
            a.Position,b.Position=vec(0,0,0),vec(60,0,0)
            bound,down,locked,near=false,false,false,false
            local full=false
            Cmd.freePod=function(trig) return trig==empty and not full and not locked end
            Cmd.Click=function()
                swings+=1
                down=true
                assert(Cmd.Process(owner,"capture Alex"))
                assert(Cmd.chase.capture)
                assert(Cmd.Process(p,"jump") and Cmd.chase.speaker==owner)
            end
            Cmd.bindClick=function()
                binds+=1
                if binds==1 then
                    down=false
                    b.Position=vec(100,0,0)
                    return false
                end
                bound=true
                return true
            end
            Follow.WalkTo=function(tok,goal,dist,abort,options)
                assert(tok.ok())
                if not bound then
                    legs+=1
                    clock+=38
                    a.Position=b.Position-vec(2,0,0)
                    assert(tok.ok() and abort())
                else
                    trips+=1
                    clock+=42
                    assert(tok.ok())
                    if trips==1 then
                        bound=false
                        assert(not abort(),"single missed rope read")
                        clock+=0.26
                        assert(abort(),"rope stayed missing")
                    elseif trips==2 then
                        bound=false
                        assert(not abort())
                        clock+=0.15
                        bound=true
                        assert(not abort(),"reconnected rope")
                        full=true
                        assert(abort())
                        full=false
                    else
                        near=true
                        a.Position=vec(16,0,0)
                    end
                end
            end
            VIM={SendKeyEvent=function(_,pressed)
                if pressed then assert(near and bound) locked=true else released=true end
            end}
            Cmd.ActiveId=Cmd.Token
            Cmd.Hit(owner,"hit Alex and put him in a pod",Cmd.Token,nil,true)
            assert(locked and swings==2 and trips==3 and legs==2 and binds==3)
            assert(not Cmd.ActiveId and not Cmd.chase and clock>180)
            bound,locked,down=false,false,false
            Cmd.ActiveId=Cmd.Token
            b.Position=vec(90,0,0)
            Follow.WalkTo=function(tok)
                p.Parent=nil
                assert(not tok.ok())
            end
            Cmd.Hit(owner,"hit Alex",Cmd.Token)
            p.Parent=Players
            assert(not Cmd.chase and not Cmd.ActiveId)
            os,task.wait,Cmd.Click=prevClock,prevWait,prevClick
            print("long pursuit, lost rope, recovery, occupied pod and target departure ok")
        end
        do
            -- Ragdoll torso is low enough to break the previous 3-D range
            -- check. Slot replication arrives before the Captured flag.
            local oldTorso,oldPos,otherPos=b.GetChildren,a.Position,b.Position
            local oldSelect,oldWalk2,oldRelease=FH.SelectedTrigger,Follow.WalkTo,FH.ReleaseMotion
            local oldStim,oldWait2=FH.True,task.wait
            local hJump=hum.AutoJumpEnabled
            hum.AutoJumpEnabled=true
            local id=Cmd.Token
            Cmd.ActiveId=id
            local token=Cmd.MotionFor(id,yes)
            assert(hum.AutoJumpEnabled==false)
            token.ok=yes
            local clickCount,releasedE,pressCount=0,false,0
            local occupant=node({IsA=function(_,kind)return kind=="ObjectValue"end,Value=false})
            local pod=node({Parent=map,Position=vec(9,0,0),FindFirstAncestor=function()return map end,
                FindFirstChild=function(_,name) if name=="CapturedTorso" then return occupant end return map end})
            local rope=node({Enabled=false,IsA=function(_,kind)return kind=="RopeConstraint"end})
            rope.Attachment0=node({IsDescendantOf=function(_,model)return model==LocalPlayer.Character end})
            rope.Attachment1=node({IsA=function(_,kind)return kind=="Attachment"end,
                IsDescendantOf=function(_,model)return model==p.Character end,GetConstraints=function()return {rope}end})
            b.GetChildren=function()return {rope.Attachment1}end
            a.Position,b.Position=vec(0,3,0),vec(2.7,0.5,0)
            b.IsDescendantOf=function(_,model)return model==p.Character end
            Cmd.linked,Cmd.freePod=oldLinked,oldFree
            FH.PodContactReady=none
            FH.SelectedTrigger=function(t)return t==pod and a.Position.X>5 end
            AR.PodTriggers={pod}
            FH.True=function(t,f)return t==p and f==FH.RAG end
            Cmd.bindClick=function(body)assert(body==b) clickCount+=1 rope.Enabled=true return true end
            Follow.WalkTo=function(_,goal)
                assert(Cmd.linked(p) and goal()==pod.Position)
                a.Position=vec(6,3,0)
            end
            VIM={SendKeyEvent=function(_,down)
                if down then
                    pressCount+=1
                    occupant.Value=b
                    rope.Enabled=false
                else releasedE=true end
            end}
            FH.ReleaseMotion=none
            task.wait=none
            assert(Cmd.capture({id=id,target=p,character=p.Character,map=map},token))
            assert(releasedE and pressCount==1 and clickCount==1 and Cmd.inPod(pod,p))
            occupant.Value=node({IsDescendantOf=none})
            assert(not Cmd.inPod(pod,p))
            Cmd.Cleanup(id)
            assert(hum.AutoJumpEnabled==true)
            hum.AutoJumpEnabled=hJump
            b.IsDescendantOf=nil
            b.GetChildren,a.Position,b.Position=oldTorso,oldPos,otherPos
            FH.SelectedTrigger,Follow.WalkTo,FH.ReleaseMotion=oldSelect,oldWalk2,oldRelease
            FH.True,task.wait=oldStim,oldWait2
            print("low torso, external rope, pod selection, early slot sync, E up and mobile jump restore ok")
        end
        VIM,Cmd.linked,Cmd.bindClick,Cmd.freePod=oldVIM,oldLinked,oldBind,oldFree
        FH.PodContactReady,AR.PodTriggers,FH.True=oldContact,oldTriggers,oldTrue
        FH.PodRouteGoal,Follow.WalkTo=oldGoal,oldRoute
        GetCurrentMap=oldMap
        print("confirmed rope, empty pod selection and interaction release ok")
    end
    do
        local walk,spawn,face=Follow.WalkTo,task.spawn,Cmd.Face
        local routes,clicks=0,0
        task.spawn=function(f,...) return f(...) end
        Cmd.Face=none
        a.Position=vec(0,0,0)
        b.Position=vec(60,12,0)
        down=false
        Follow.WalkTo=function(tok,goal,dist,abort,opts)
            assert(tok.ok() and FH.TraversalOwned(tok) and not abort() and opts.followPlayer)
            assert(dist<3 and opts.nearOk<3)
            routes+=1
            assert(goal()==b.Position)
            b.Position=vec(68,12,0)
            assert(goal()==b.Position)
            a.Position=vec(65,12,0)
            assert(abort())
            return "arrived"
        end
        Cmd.Click=function()
            assert((a.Position-b.Position).Magnitude<=3.25)
            clicks+=1
            down=true
        end
        CB.Active=true
        CB.Mode="normal"
        CB.Seen={}
        CB.OnChat(p,"come hit me")
        assert(routes==1 and clicks==1 and not Cmd.ActiveId,"far chat hit me failed "..routes.." "..clicks)
        assert(not Cmd.Intent("hit me through the wall") and not Cmd.Intent("he hit me"))
        -- Miss, then re-acquire while the hammer is still cooling down.
        down=false
        local before=0
        Cmd.Click=function()
            before+=1
            b.Position=vec(85,12,0)
        end
        Follow.WalkTo=function(tok,goal)
            assert(before==1 and goal()==b.Position and tok.ok())
            down=true
        end
        Cmd.ActiveId=Cmd.Token
        Cmd.Hit(p,"hit me",Cmd.Token)
        assert(before==1 and down and not Cmd.ActiveId)
        Follow.WalkTo,task.spawn,Cmd.Face=walk,spawn,face
        print("chat -> moving target on another floor -> swing -> release ok")
    end
    do
        -- Exercise the same hold function used by both movement modes, with
        -- physical input and gate telemetry replaced by a deterministic clock.
        local prevClock,prevWait,oldMap=os,task.wait,GetCurrentMap
        local open,hold,release,move,stat,mark=FH.ExitDoorOpen,Follow.Hold,Follow.Release,FH.Move,FH.Stat,FH.MarkWork
        local oldCFrame,oldPos=a.CFrame,a.Position
        local clock,map,door=10,node(),node()
        local function lever(x,event)
            local pos=vec(x,0,0)
            local frame={
                RightVector=vec(1,0,0),UpVector=vec(0,1,0),LookVector=vec(0,0,-1),
                PointToObjectSpace=function(_,p)return p-pos end,
                PointToWorldSpace=function(_,p)return p+pos end,
            }
            return node({Parent=door,Position=pos,CFrame=frame,Size=vec(1,5,1),FindFirstChild=function()return event end})
        end
        local tr,second,decor=lever(1,node()),lever(3,node()),lever(0,nil)
        local state={map=map,door=door,character=LocalPlayer.Character,stand=tr,triggers={decor,tr,second},center=vec(4,0,0)}
        assert(FH.ExitLever(state,vec(0,0,0),clock)==tr)
        state.missed={[tr]=clock+6}
        assert(FH.ExitLever(state,vec(0,0,0),clock)==second)
        assert(FH.ExitLever(state,vec(0,0,0),clock+8)==tr)
        state.triggers={decor,tr,lever(5,node())}
        assert(FH.ExitLever(state,vec(0,0,0),clock)==tr,"miss sent us behind the door")
        state.triggers={decor,tr,second}
        do
            -- Raycasts beginning inside a solid panel miss that panel.
            local ray,solid=Workspace.Raycast,true
            Workspace.Raycast=function(_,origin,direction)
                if solid and origin.X<0.75 and origin.X+direction.X>1.25 then
                    return {Instance={CanCollide=true},Normal=vec(-1,0,0)}
                end
            end
            assert(not FH.ExitLane(tr,state.center,nil,{}),"walked through a closed panel")
            solid=false
            assert(FH.ExitLane(tr,state.center,nil,{})==0)
            Workspace.Raycast=ray
        end
        local prevOwner=Follow.InputOwner
        local gates,any,live=FH.ExitOpen,FH.AnyExitOpen,FH.MatchOn
        FH.MatchOn,FH.ExitOpen,FH.AnyExitOpen=yes,yes,none
        assert(CB.liveFacts({player=p,text="is the exit open"}).gate=="powered")
        FH.AnyExitOpen=yes
        assert(CB.liveFacts({player=p,text="is the exit open"}).gate=="open")
        FH.ExitOpen,FH.AnyExitOpen,FH.MatchOn=gates,any,live
        os={clock=function()return clock end}
        GetCurrentMap=function()return map end
        local pressed,presses,releases,opened,begin,scenario
        local function raw()
            if not pressed then return 1 end
            if scenario=="timeout" then return 0.99 end
            if scenario=="blind" then return nil end
            if scenario=="stale" and presses==1 then return 1 end
            return math.min(0.99,(clock-pressed)/9)
        end
        FH.Stat=function(pl,key)
            if key==FH.HACK_PROGRESS then return {Value=raw()} end
            if key==FH.HACK_EVENT and scenario=="wrong" and presses==1 then return {Value=node({Parent=second,IsDescendantOf=function()return false end})} end
        end
        FH.Move=function(tok,h,pos) if pos==tr.Position then a.Position=tr.Position end end
        FH.MarkWork=none
        FH.ExitDoorOpen=function()return opened end
        Follow.Hold=function(event,_,_,_,tok)
            assert(tok==55)
            if not pressed then
                presses+=1
                pressed=clock
            end
            Follow.InputOwner=tok
            return true
        end
        Follow.Release=function(tok)
            if pressed then releases+=1 assert(tok==55) end
            pressed,Follow.InputOwner=nil,nil
        end
        task.wait=function(dt)
            clock+=dt
            assert(clock-begin<41,"exit hold stuck")
            if pressed and scenario~="timeout" then
                if scenario=="blind" and clock-pressed>=11 then opened=true end
                if scenario~="blind" and raw()==0.99 and clock-pressed>=9.5 then opened=true end
            end
        end
        for _,case in ipairs({"stale","wrong","blind","timeout","normal","interrupt","lost","error"}) do
            scenario=case
            a.Position=vec(0.55,0,0)
            tr.Parent=door
            presses,releases,opened,begin=0,0,false,clock
            local ok=pcall(FH.PullExit,55,state,function()
                if case=="lost" and clock-begin>0.6 then tr.Parent=nil end
                if case=="error" and clock-begin>0.6 then error("simulated despawn") end
                return case=="interrupt" and clock-begin>0.6
            end)
            assert(ok==(case~="error"),case)
            assert(not FH.ExitHolding and not state.opening and not pressed and presses==releases,case)
            if case=="timeout" then assert(not opened and state.lastBest==0 and presses==2)
            elseif case=="interrupt" or case=="lost" or case=="error" then assert(not opened and presses==1)
            else assert(opened and presses==(case=="normal" and 1 or 2),case.." "..presses) end
        end
        local h={at=0}
        assert(not FH.ExitSample(h,0,0.93) and not h.best)
        assert(not FH.ExitSample(h,1,0.93) and not h.best)
        assert(FH.ExitSample(h,2.5,0.93)=="realign")
        h={at=0}
        for i=0,99 do assert(not FH.ExitSample(h,i/10,i/100)) end
        assert(FH.ExitSample(h,10,0)=="verify")
        -- Exercise the outer route, not just key handling. A stalled near-full
        -- stat must never trigger a crossing. Switch to the other physical
        -- lever on the next pass, then cross only when it really opens.
        do
            local hooks={True=actualTrue,InLobby=none,Prio=none,MotionValid=yes,MotionAvailable=yes,AmBeast=none,
                ExitThreat=none,ExitDanger=none,ExitOpen=yes,ExitTeamSignal=none,ExitBeastClosing=none,
                ExitPolicy=function()return true,2 end,Triggers=function()return {tr,second} end}
            local crossed=false
            hooks.ExitTraverse=function(_,s)
                assert(opened and not pressed and s.stand==second and not s.opening)
                crossed=true
                return true
            end
            local saved={}
            for k,v in pairs(hooks) do saved[k]=FH[k] FH[k]=v end
            local on=AH.Active
            AH.Active=false
            door.Parent=map
            tr.Parent=door
            state.fail,state.missed,state.otherCheckAt={},nil,math.huge
            state.waitPos=vec(-4,0,0)
            scenario,opened,begin="timeout",false,clock
            a.Position=vec(0.5,0,0)
            assert(FH.ExitRoute(55,state)=="retry" and not crossed and not state.stand)
            assert(state.missed[tr]>clock and not state.fail[door])
            a.Position=vec(2.6,0,0)
            scenario,begin="normal",clock
            assert(FH.ExitRoute(55,state)=="escaped" and crossed)
            assert(not Follow.InputOwner and not FH.ExitHolding)
            -- WalkTo hands off while the avatar is still running. Simulate
            -- the final steps instead of teleporting to the lever on Move.
            local walk,wait,push,read=Follow.WalkTo,task.wait,Follow.Hold,FH.Stat
            local velocity,rotate,walkSpeed=a.AssemblyLinearVelocity,hum.AutoRotate,hum.WalkSpeed
            hum.WalkSpeed=16
            local function approach(name,frame,wall,drift,mode,speedLimit)
                speedLimit=speedLimit or 16
                local plan={map=map,character=LocalPlayer.Character,door=door,stand=tr,
                    center=state.center,triggers={tr},fail={},otherCheckAt=math.huge,waitPos=state.waitPos}
                local target,firstPress,braked,pushed,passes,walks,success=nil,nil,false,false,0,0,false
                local edge=tr.Position.X-tr.Size.X/2
                local function at(x,speed)
                    a.Position=vec(x,0,0)
                    a.AssemblyLinearVelocity=vec(speed,0,0)
                end
                at(-12,speedLimit)
                hum.AutoRotate=true
                scenario,opened,begin,presses,releases=mode or "normal",false,clock,0,0
                Follow.WalkTo=function(tok,goal,_,abort)
                    walks+=1
                    assert(tok==55 and goal()==tr.Position and not abort())
                    at(edge-2.4,speedLimit)
                    target=goal().X
                    assert(abort())
                    return "abort"
                end
                FH.Move=function(tok,h,pos)
                    assert(tok==55 and h==hum)
                    if math.abs(pos.X-a.Position.X)<0.001 then
                        target,braked=nil,true
                    else
                        assert(not pressed,"walking off an active lever")
                        target=pos.X
                    end
                    return true
                end
                task.wait=function(dt)
                    local step=math.max(dt,frame)
                    local x=a.Position.X
                    local speed=target and math.clamp((target-x)/step,-speedLimit,speedLimit) or 0
                    -- Carry a short part of the previous frame's velocity.
                    local lag=math.min(step*0.4,0.035)
                    local nextX=x+a.AssemblyLinearVelocity.X*lag+speed*(step-lag)
                    if wall then nextX=math.min(nextX,edge-wall) end
                    if drift and pressed and not pushed and clock-pressed>1 then
                        pushed=true
                        nextX=edge-2.05
                    end
                    if x<tr.Position.X and nextX>=tr.Position.X then passes+=1 end
                    at(nextX,(nextX-x)/step)
                    wait(step)
                end
                Follow.Hold=function(event,mini,key,fast,tok)
                    assert(event==tr:FindFirstChild("Event") and key and not mini)
                    assert(braked and not target,"pressed while still steering through the door")
                    if scenario=="stale" and not pressed and presses==1 then
                        assert(edge-a.Position.X<=0.6,"retry failed to step closer")
                    end
                    firstPress=firstPress or clock-begin
                    return push(event,mini,key,fast,tok)
                end
                FH.Stat=function(pl,key)
                    if scenario=="stale" and presses==1 then return read(pl,key) end
                    if pressed and key==FH.HACK_EVENT then return {Value=tr} end
                    if pressed and key==FH.HACK_INPUT then return {Value=true} end
                    return read(pl,key)
                end
                FH.ExitTraverse=function(_,s)
                    assert(opened and not pressed and not target and s.stand==tr)
                    success=true
                    return true
                end
                local result=FH.ExitRoute(55,plan)
                local detail=name.." result="..tostring(result).." presses="..presses.." passes="..passes
                assert(result=="escaped" and success and walks==1,detail)
                assert(firstPress and firstPress<1.5 and passes==0,detail)
                assert(presses==(mode=="stale" and 2 or 1) and releases==presses and (not drift or pushed),detail)
                assert(hum.AutoRotate and not Follow.InputOwner and not FH.ExitHolding)
            end
            approach("frame blocks centre",0.065,1.45)
            approach("wide frame",0.07,2.15)
            approach("fast arrival",0.14)
            approach("bumped while opening",0.075,nil,true)
            approach("confirmed hold without progress bar",0.05,nil,false,"blind")
            approach("unconfirmed press then short step",0.05,nil,false,"stale")
            local samples,originalSize=0,tr.Size
            for _,speed in ipairs({8,12,16,20,24,32}) do
                for _,frame in ipairs({0.016,0.033,0.05,0.083,0.12,0.18,0.24}) do
                    for _,wall in ipairs({false,0.4,0.9,1.2,1.65,1.8,2.3}) do
                        for _,width in ipairs({0.2,1,3,8}) do
                            tr.Size=vec(width,5,1)
                            samples+=1
                            local name="speed "..speed.." step "..frame.." frame gap "..tostring(wall).." width "..width
                            approach(name,frame,wall,samples%3==0,samples%4==0 and "blind" or "normal",speed)
                        end
                    end
                end
            end
            tr.Size=originalSize
            print(samples.." exit approach combinations ok")
            Follow.WalkTo,task.wait,Follow.Hold,FH.Stat=walk,wait,push,read
            do
                -- Use the production motion lease, work lock and key ownership
                -- together. Drop the first key-down at the device boundary.
                local oldVim,oldHold,oldRelease,oldMove,oldMark=VIM,Follow.Hold,Follow.Release,FH.Move,FH.MarkWork
                local oldRoot,oldParent,oldTo=hum.RootPart,hum.Parent,hum.MoveTo
                Follow.Hold,Follow.Release,FH.Move,FH.MarkWork=hold,release,move,mark
                hum.RootPart,hum.Parent=a,LocalPlayer.Character
                hum.AutoRotate=false
                hum.MoveTo=function(_,point)assert(point==a.Position)end
                scenario,opened,begin,presses,releases="normal",false,clock,0,0
                a.Position,a.AssemblyLinearVelocity=state.stand.Position-vec(1,0,0),vec(0,0,0)
                VIM={SendKeyEvent=function(_,isDown,key)
                    assert(key==Enum.KeyCode.E)
                    if isDown then
                        presses+=1
                        if presses==1 then return false end
                        pressed=clock
                    else
                        releases+=1
                        pressed=nil
                    end
                    return true
                end}
                FH.PullExit(55,state,function()
                    if pressed then
                        assert(FH.Motion.aim==a.Position and FH.IsWorking(55) and not hum.AutoRotate)
                    end
                    return false
                end)
                assert(opened and presses==2 and releases==1 and hum.AutoRotate==false)
                assert(not Follow.InputOwner and not Follow.KeyDown and not FH.Work and not FH.Motion.token)
                VIM,Follow.Hold,Follow.Release,FH.Move,FH.MarkWork=oldVim,oldHold,oldRelease,oldMove,oldMark
                hum.RootPart,hum.Parent,hum.MoveTo=oldRoot,oldParent,oldTo
                print("real movement lease and input ownership with dropped key-down ok")
            end
            a.AssemblyLinearVelocity,hum.AutoRotate,hum.WalkSpeed=velocity,rotate,walkSpeed
            do
                local panel=FH.ExitPanelAhead
                FH.ExitPanelAhead=none
                opened,begin,a.Position=true,clock,vec(2,0,0)
                local inward=false
                FH.Move=function(_,_,point)
                    assert(point.X>=a.Position.X,"blocked crossing sent us out to run back in")
                    if point.X>state.center.X then inward=true end
                    return true
                end
                assert(not saved.ExitTraverse(55,{door=door,stand=tr,center=state.center,triggers={tr}},none))
                assert(inward and clock-begin<2 and not FH.ExitTraversal)
                local truth,lobby,release=FH.True,FH.InLobby,FH.ReleaseMotion
                local count=0
                FH.True=function(_,flag)return flag==FH.ESC end
                FH.InLobby=yes -- the loose lobby box overlaps the door
                FH.ReleaseMotion=none
                a.Position=vec(2,0,0)
                FH.Move=function(_,_,point)
                    assert(point.X>a.Position.X,"paused or turned around in the exit")
                    count+=1
                    a.Position=vec(count==15 and 650 or a.Position.X+0.4,0,0)
                    return true
                end
                assert(saved.ExitTraverse(55,{door=door,stand=tr,center=state.center,triggers={tr}},function()
                    return FH.EscapedLocal()
                end))
                assert(count==15 and not FH.ExitTraversal)
                FH.True,FH.InLobby,FH.ReleaseMotion=truth,lobby,release
                print("early Escaped flag ignored, continued through open gate to physical teleport ok")
                FH.ExitPanelAhead=panel
            end
            do
                -- A real progress reset gives the same lever one more
                -- attempt. Do not penalize it for the player typing either.
                local plan={map=map,character=LocalPlayer.Character,door=door,stand=tr,
                    center=state.center,triggers={tr,second},fail={},otherCheckAt=math.huge,waitPos=state.waitPos}
                local focus=UserInputService.GetFocusedTextBox
                a.Position=vec(0,0,0)
                scenario,opened,begin,presses,releases="normal",false,clock,0,0
                FH.Move=function(_,_,point) assert(point==a.Position) return true end
                UserInputService.GetFocusedTextBox=yes
                assert(FH.ExitRoute(55,plan)=="waiting" and not plan.attempts and presses==0)
                UserInputService.GetFocusedTextBox=focus
                FH.Stat=function(pl,key)
                    if key==FH.HACK_PROGRESS and pressed and clock-pressed>3 then return {Value=0} end
                    return read(pl,key)
                end
                assert(FH.ExitRoute(55,plan)=="retry" and plan.stand==tr and not plan.missed)
                FH.Stat=read
                assert(FH.ExitRoute(55,plan)=="escaped" and presses==2 and releases==2)
            end
            do
                -- Drive the actual AutoFollow loop. An intervening trip
                -- towards the player would steal the next lever attempt.
                local area,route,pods,doors=FH.ExitArea,FH.ExitRoute,AH.PodsPending,ExitDoors
                local originalPos,wasMatch=b.Position,match
                local calls,away=0,0
                ExitDoors,door.IsA,match,opened={door},yes,true,false
                FH.Stat=function(_,flag) if flag==FH.BEASTN then return {Value=false} end end
                b.Position=vec(14,0,0)
                AH.PodsPending=none
                FH.ExitArea=function()return state.center end
                FH.ExitRoute=function(_,s,abort)
                    assert(s.door==door and not abort())
                    calls+=1
                    return calls==1 and "retry" or "waiting"
                end
                Follow.WalkTo=function() away+=1 return "arrived" end
                task.wait=coroutine.yield
                local loop=coroutine.create(Follow.Main)
                for i=1,8 do
                    local ok,dt=coroutine.resume(loop,Follow.Token,p)
                    assert(ok,tostring(dt))
                    clock+=dt
                    if calls>=3 then break end
                end
                coroutine.close(loop)
                assert(calls==3 and away==0,"follow left gate "..calls.." "..away)
                -- A fresh follow session beside an already open gate, then
                -- the teammate goes back to the lobby mid-crossing.
                opened=true
                local truth=FH.True
                local escaped=false
                FH.True=function(who,flag)
                    if who==p and flag==FH.ESC then return escaped end
                    return truth(who,flag)
                end
                FH.ExitRoute=function(_,s,abort)
                    assert(not abort())
                    if not escaped then
                        assert(s.door==door)
                        escaped=true
                        b.Position=vec(600,0,0)
                        assert(not abort(),"leader's escape interrupted crossing")
                    end
                    calls+=1
                    return "retry"
                end
                loop=coroutine.create(Follow.Main)
                for i=1,8 do
                    local ok,dt=coroutine.resume(loop,Follow.Token,p)
                    assert(ok,tostring(dt))
                    clock+=dt
                    if calls>=5 then break end
                end
                assert(calls>=5 and away==0 and escaped,"open gate handoff")
                coroutine.close(loop)
                FH.True=truth
                FH.ExitArea,FH.ExitRoute,AH.PodsPending,ExitDoors=area,route,pods,doors
                Follow.WalkTo,task.wait,b.Position,match=walk,wait,originalPos,wasMatch
                print("overlapping gate panel, blocked crossing, reset, focus and AutoFollow handoff ok")
            end
            for k in pairs(hooks) do FH[k]=saved[k] end
            AH.Active=on
            print("moving exit approach, blocked edge, drift and confirmed time-only hold ok")
            print("closed gate -> second lever -> verified crossing ok")
        end
        Follow.InputOwner=prevOwner
        FH.ExitDoorOpen,Follow.Hold,Follow.Release,FH.Move,FH.Stat,FH.MarkWork=open,hold,release,move,stat,mark
        os,task.wait,GetCurrentMap,a.CFrame,a.Position=prevClock,prevWait,oldMap,oldCFrame,oldPos
        print("exit stale, wrong lever, time-only, 99%, retry, interruption, despawn and cleanup ok")
    end
    do
        local getMap,oldMatch,oldTarget,oldFarm,oldNear=GetCurrentMap,FH.MatchOn,Follow.Target,Follow.AutoFarm,FH.ActiveSurvivor
        local oldPlayers,oldHit,oldWalk,oldSay,oldFace=Players.GetPlayers,Cmd.Hit,Follow.WalkTo,CB.Say,Cmd.Face
        local oldPos,oldB,oldParent,oldMode=a.Position,b.Position,b.Parent,CB.Mode
        local map=node()
        local root=node({Position=vec(11,0,0)})
        local other=node({Name="Blair",DisplayName="Blair",UserId=35,Parent=Players,
            Character=node({FindFirstChild=function()return root end})})
        local spoken,watched,hits={},0,{}
        Players.GetPlayers=function()return {LocalPlayer,p,other} end
        GetCurrentMap=function()return map end
        FH.MatchOn,FH.ActiveSurvivor=yes,yes
        a.Position,b.Position,b.Parent=vec(0,0,0),vec(27,0,0),p.Character
        CB.Mode="normal"
        Follow.Target,Follow.AutoFarm=nil,true
        CB.Say=function(text,_,_,_,guard)
            assert(guard())
            table.insert(spoken,{text,guard})
            return true
        end
        Cmd.Face=none
        Follow.WalkTo=function(tok,goal,r,stop,opts)
            assert(tok.ok() and goal()==b.Position and not stop() and r>=4 and opts.followPlayer)
            watched+=1
            a.Position=vec(22,0,0)
            assert(stop())
        end
        Cmd.Hit=function(target,_,id,_,capture,silent,q)
            assert(Cmd.CanAct(id) and capture and silent and q.mode=="normal")
            table.insert(hits,target)
            q.cool[target]=os.clock()+6
        end
        do
            local saveClock,say,can,beast,truth,stat,mates,health=os,CB.Say,CB.CanSpeak,FH.AmBeast,FH.True,FH.Stat,FH.Teammates,FH.HealthFraction
            local out,last,cp,hp,now,queue,finishing=CB.Out,CB.LastBotAt,true,1,100,{},false
            local function step(n)
                now+=n
                CB.podStep()
            end
            os={clock=function()return now end}
            CB.Out,CB.LastBotAt,CB.CanSpeak={},0,yes
            FH.AmBeast=none
            FH.True=function(pl,key)return key==FH.CAP and pl==LocalPlayer and cp end
            FH.Stat=function(pl,key)
                if key==FH.HP then return {Value=100} end
                if key==FH.HACK_PROGRESS and finishing then return {Value=.96} end
            end
            FH.HealthFraction=function()return hp end
            local request,truthNow=CB.RequestHelp,FH.True
            local rescued={}
            FH.True=function(pl,k) return pl==p and k==FH.CAP end
            CB.RequestHelp=function(pl)table.insert(rescued,pl) return true end
            CB.SpecialChat(p,"can u come get me pls")
            CB.SpecialChat(p,"don't save me")
            assert(#rescued==1 and rescued[1]==p)
            CB.RequestHelp,FH.True=request,truthNow
            local hack={Name="Event",Parent={Name="ComputerTrigger1"}}
            local alex,blair={player=p,root=b,target=hack},{player=other,root=root}
            local team={alex,blair}
            FH.Teammates=function()return team end
            CB.Say=function(line,_,sent,_,valid,kind)
                assert(kind=="pod" and valid())
                table.insert(queue,{line=line,sent=sent,valid=valid})
                return true
            end
            step(0) step(8)
            assert(#queue==0,"nearby rescuer")
            root.Position=vec(52,0,0)
            CB.podPromise(other,"omw")
            step(2)
            assert(#queue==0,"already offered")
            step(8)
            assert(#queue==1 and CB.podTarget(CB.pod,now)==p and not queue[1].line:find("Blair"))
            step(1)
            assert(#queue==1,"already typing")
            root.Position=vec(41,0,0)
            assert(not queue[1].valid(),"someone is running over")
            queue[1].sent(false)
            step(1)
            assert(#queue==1)
            step(4)
            assert(#queue==2)
            alex.target=nil
            assert(not queue[2].valid(),"stopped hacking")
            queue[2].sent(false)
            step(6)
            assert(#queue==2,"healthy and nobody hacking")
            alex.target=hack
            finishing=true
            step(3)
            assert(#queue==2,"let them finish")
            hp=0.25
            step(1)
            assert(#queue==3 and CB.podTarget(CB.pod,now)==other)
            cp=false
            assert(not queue[3].valid(),"freed mid message")
            queue[3].sent(false)
            step(1)
            cp,finishing,hp=true,false,1
            step(0)
            step(1)
            assert(#queue==3,"grace period")
            step(5)
            assert(#queue==4)
            queue[4].sent(true)
            step(40)
            assert(#queue==4,"one per capture")
            cp=false step(1)
            cp=true step(1)
            step(6)
            assert(#queue==5 and queue[4].line~=queue[5].line)
            team={}
            assert(not queue[5].valid(),"player left")
            queue[5].sent(false)
            step(10)
            assert(#queue==5)
            team={alex}
            step(1)
            queue[6].sent(true)
            cp=false step(1)
            cp=true step(1)
            step(6)
            assert(#queue==6,"no spam on recapture")
            CB.pod,CB.nextPodCall,CB.lastPodLine=nil,nil,nil
            root.Position=vec(11,0,0)
            os,CB.Say,CB.CanSpeak,FH.AmBeast,FH.True,FH.Stat,FH.Teammates,FH.HealthFraction=saveClock,say,can,beast,truth,stat,mates,health
            CB.Out,CB.LastBotAt=out,last
            print("pod calls, distance, promises, closing in, PC progress, low hp, send guards and cooldown ok")
        end
        for _,question in ipairs({"free round?","is this a free round?","beast free?","can we have a free round pls?",
            "tango is this free round","free round or nah?","free round beast?"}) do
            assert(Cmd.roundQuestion(Cmd.roundWords(question)),question)
        end
        for _,s in ipairs({"he said free round","we got a free round last game","free robux?","did u get a free round"}) do
            assert(not Cmd.roundQuestion(Cmd.roundWords(s)),s)
        end
        CB.OnChat(p,"is this a free round?")
        local q=Cmd.round
        assert(q and q.asker==p and spoken[1][1]=="want a free round?")
        CB.OnChat(other,"yes")
        assert(q.asker==p and q.mode=="normal")
        Cmd.beastStep()
        assert(not hits[1])
        CB.OnChat(p,"yes pls")
        assert(q.mode=="free" and q.friend==p and not spoken[1][2]())
        Cmd.beastStep()
        assert(watched==1 and not hits[1] and not Cmd.ActiveId)
        do
            local oldSay,walk,spawn,wait=CB.Say,Follow.WalkTo,task.spawn,task.wait
            local original,real,done,slots,occupied=Computers,IsRealComputer,FH.Done,FH.CompTriggers,FH.ComputerSlotTaken
            local oldClock,oldGuide=os,Cmd.lastGuide
            down=false
            local time=oldClock.clock()+10
            os={clock=function() return time end}
            local log,steps={},0
            local which
            task.spawn=function(f,...) return f(...) end
            task.wait=function(dt)
                time+=dt
                assert(time<oldClock.clock()+125,"guide never finished")
            end
            CB.Say=function(line,_,_,_,guard)
                if guard then assert(guard(),line) end
                if line=="which one?" then which=guard end
                table.insert(log,line)
                return true
            end
            local function pc(x,finished)
                local c=node({Parent=map,done=finished})
                c.tr=node({Parent=c,Position=vec(x,0,0),FindFirstChild=yes})
                return c
            end
            local first,nextOne=pc(52,false),pc(68,false)
            Computers={pc(27,true),first,nextOne}
            IsRealComputer,FH.Done,FH.CompTriggers,FH.ComputerSlotTaken=yes,function(c)return c.done end,
                function(c)return {c.tr} end,none
            a.Position=vec(0,0,0)
            Follow.WalkTo=function(tok,goal,_,abort,opts)
                steps+=1
                assert(tok.ok() and not abort() and not opts.windows and opts.stopAtEnd)
                if steps==1 then
                    assert(goal()==b.Position and opts.followPlayer)
                    a.Position=vec(24,0,0)
                elseif steps==2 then
                    assert(goal()==first.tr.Position)
                    CB.OnChat(p,"u lead")
                    assert(tok.ok() and not abort())
                    a.Position=vec(36,0,0)
                    CB.OnChat(p,"i'm lost")
                    assert(abort() and Cmd.guide.phase=="meet")
                elseif steps==3 then
                    assert(goal()==b.Position and opts.followPlayer)
                    a.Position=vec(27,0,0)
                    first.done=true
                    assert(abort())
                elseif steps==4 then
                    assert(goal()==nextOne.tr.Position)
                    a.Position=vec(44,0,0)
                    assert(abort(),"failed to wait for player")
                    b.Position=vec(42,0,0)
                elseif steps==5 then
                    assert(goal()==nextOne.tr.Position)
                    a.Position,b.Position=vec(65,0,0),vec(63,0,0)
                    assert(abort())
                else error("unexpected walk") end
            end
            CB.OnChat(p,"tango can u find a pc for me")
            assert(steps==5 and not Cmd.ActiveId and not Cmd.guide and Cmd.lastGuide and log[#log]=="this one",
                "guide legs "..steps.." "..table.concat(log," / "))
            assert(q.mode=="free" and not hits[1])
            assert(Cmd.guideChat(p,"lost you")=="find")
            assert(not Cmd.guideChat(other,"what did he say"))
            local execute=Cmd.Exec
            local requests={}
            Cmd.Exec=function(pl,intent,_,text) table.insert(requests,{pl,intent,text}) end
            q.mode="normal"
            Cmd.Process(p,"where's the nearest PC?")
            assert(q.asker==p and #requests==0)
            Cmd.Process(other,"yes")
            assert(q.asker==p and #requests==0)
            Cmd.Process(p,"yes")
            assert(q.mode=="free" and requests[1][2]=="find")
            Cmd.Process(p,"get someone")
            assert(#requests==1 and Cmd.question(p).intent=="capture")
            Cmd.Process(other,"im lost")
            assert(Cmd.question(other).intent=="find" and which())
            assert(Cmd.guideChat(other,"yes")=="find" and not Cmd.question(other))
            Cmd.Process(other,"me")
            assert(#requests==1)
            Cmd.Process(p,"me")
            assert(requests[2][2]=="capture" and requests[2][3]=="capture me")
            assert(not which(),"no stale question after answer")
            Cmd.Process(p,"get me then")
            assert(#requests==3 and requests[3][2]=="capture")
            Cmd.Process(p,"get Blair")
            assert(#requests==3,"free round protects other players")
            q.mode="normal"
            Cmd.Process(p,"get someone")
            CB.OnChat(p,"Blair come here")
            assert(#requests==3 and Cmd.question(p))
            CB.OnChat(p,"Blair")
            assert(#requests==4 and requests[4][2]=="capture" and requests[4][3]=="capture blair","named answer")
            q.mode="free"
            Cmd.Exec=execute
            Computers,IsRealComputer,FH.Done,FH.CompTriggers,FH.ComputerSlotTaken=original,real,done,slots,occupied
            CB.Say,Follow.WalkTo,task.spawn,task.wait=oldSay,walk,spawn,wait
            os,Cmd.lastGuide=oldClock,oldGuide
            a.Position,b.Position=vec(22,0,0),vec(27,0,0)
            print("free Beast -> meet -> lead -> lost -> regroup -> switch completed PC -> wait -> arrival ok")
        end
        do
            local oldQ,oldVim,oldPower,oldDelay=Cmd.round,VIM,currentPowerValue,task.delay
            local oldPlan,oldLine,oldFeet=Follow.PlanClear,FH.Line,FH.Feet
            local oldVelocity,oldTargetVelocity=a.AssemblyLinearVelocity,b.AssemblyLinearVelocity
            local oldSit,oldJump,oldFloor,oldStand=hum.Sit,hum.Jump,hum.FloorMaterial,hum.PlatformStand
            local oldRunner,oldMap,oldActor,oldGuard=Cmd.runnerAt,Cmd.runnerMap,Cmd.runnerActor,Ctl.runnerKeyUntil
            local oldChase=Cmd.chase
            local tok={ok=yes,hunt=true}
            local chase={phase="chase",target=p,map=map}
            local count,jumps=0,1
            task.delay=function(_,f)f()end
            Cmd.chase=chase
            Cmd.runnerAt=0
            VIM={SendKeyEvent=function(_,isDown,k)
                assert(k==Enum.KeyCode.Q and Ctl.IsSelf(k))
                count+=1
                assert(isDown==(count%2==1))
                key("Q")
            end}
            hum.Sit,hum.Jump,hum.FloorMaterial,hum.PlatformStand=false,false,Enum.Material.Plastic,false
            Follow.PlanClear,FH.Line,FH.Feet=yes,function()return true,jumps,0 end,function()return -3 end
            a.Position,b.Position=vec(0,0,0),vec(30,0,0)
            a.AssemblyLinearVelocity,b.AssemblyLinearVelocity=vec(14,0,0),vec(12,0,0)
            local function check()
                chase.checkRunner=0
                Cmd.runnerStep(tok,chase,a,b)
            end
            currentPowerValue="Runner"
            check()
            assert(count==0,"free round")
            q.mode="normal"
            check()
            assert(count==0,"jump ahead")
            jumps=0
            currentPowerValue="Seer"
            check()
            assert(count==0,"wrong perk")
            currentPowerValue="Runner"
            b.AssemblyLinearVelocity=vec(0,0,12)
            check()
            assert(count==0,"sideways target")
            b.AssemblyLinearVelocity=vec(12,0,0)
            hum.FloorMaterial=Enum.Material.Air
            check()
            assert(count==0,"airborne")
            hum.FloorMaterial=Enum.Material.Plastic
            Follow.PlanClear=none
            check()
            assert(count==0,"blocked lane")
            Follow.PlanClear=yes
            b.Position=vec(6,0,0)
            check()
            assert(count==0,"too close")
            b.Position=vec(13,0,0)
            b.AssemblyLinearVelocity=vec(0,0,0)
            check()
            assert(count==0,"closing without Runner")
            b.AssemblyLinearVelocity=vec(12,0,0)
            assert(Cmd.runnerLane(a,b,hum),"use Runner when target matches pace")
            b.AssemblyLinearVelocity=vec(12,12,0)
            assert(not Cmd.runnerLane(a,b,hum),"do not follow a jump with Runner")
            b.AssemblyLinearVelocity=vec(12,0,0)
            b.Position=vec(30,0,0)
            local oldKey=Hub.key
            Hub.key=function()error("Q reached shortcut dispatcher as Beast")end
            key("Q")
            check()
            assert(count==0 and Cmd.runnerAt>os.clock(),"respect manual Q")
            Cmd.runnerAt=0
            check()
            check()
            assert(count==2 and tok.runnerUntil>os.clock() and not FH.Jump(hum,true,tok),"Runner cooldown")
            Hub.key=oldKey
            q.mode="free"
            Cmd.round,VIM,currentPowerValue,task.delay=oldQ,oldVim,oldPower,oldDelay
            Follow.PlanClear,FH.Line,FH.Feet=oldPlan,oldLine,oldFeet
            a.AssemblyLinearVelocity,b.AssemblyLinearVelocity=oldVelocity,oldTargetVelocity
            hum.Sit,hum.Jump,hum.FloorMaterial,hum.PlatformStand=oldSit,oldJump,oldFloor,oldStand
            Cmd.runnerAt,Cmd.runnerMap,Cmd.runnerActor,Ctl.runnerKeyUntil=oldRunner,oldMap,oldActor,oldGuard
            Cmd.chase=oldChase
            a.Position,b.Position=vec(22,0,0),vec(27,0,0)
            print("Q routing, Runner straight pursuit, manual input, jumps and cooldown ok")
        end
        do
            assert(not HideState.ventName("Event") and not HideState.ventName("Inventory"))
            local pos=vec(0,0,0)
            local vent=node({Name="AirVent_2",Parent=map,Size=vec(5,3,0.5),
                IsA=function(_,k)return k=="BasePart" end,
                CFrame={Position=pos,PointToObjectSpace=function(_,p)return vec(p.Z,p.Y,-p.X)end}})
            OnWorkspaceAdded(vent)
            local from,to=vec(-6,1,0),vec(6,1,0)
            assert(FH.VentBetween(from,to)==vent and not FH.VentBetween(from,to,3))
            assert(FH.Profile(-6,0,vec(1,0,0),-1,12)=="wall")
            assert(FH.VentPath({{Position=from},{Position=to}}))
            assert(not FH.VentBetween(vec(-2,0,-5),vec(-2,0,6)),"parallel lane")
            assert(not FH.VentBetween(vec(-6,10,0),vec(6,10,0)),"upstairs")
            assert(not FH.VentBetween(vec(-0.3,1,0),from),"retreat")
            OnWorkspaceRemoving(vent)
            assert(not FH.VentBetween(from,to))
            local cast,door=Workspace.Raycast,FH.DoorOf
            FH.DoorOf=none
            local top=3.25
            Workspace.Raycast=function(_,pt)
                if pt.Y>=top then return {Normal=vec(1,0,0),Instance=map} end
            end
            assert(FH.Profile(-6,0,vec(1,0,0),0,12)=="wall","low unlabelled crawlspace")
            top=4.5
            assert(not FH.Profile(-6,0,vec(1,0,0),0,12),"headroom")
            Workspace.Raycast,FH.DoorOf=cast,door
            print("rotated vent is a wall, adjacent hall, other floor, retreat and despawn ok")
        end
        local live=FH.InMatchPlayer
        FH.InMatchPlayer=none
        Cmd.beastStep()
        assert(Cmd.round==q and q.mode=="free")
        FH.InMatchPlayer=live
        p.Parent=nil
        Cmd.beastStep()
        assert(not hits[1] and q.mode=="free")
        p.Parent=Players
        CB.OnChat(p,"play normally now")
        q.readyAt=0
        local facing,oldSight=a.CFrame,Workspace.Raycast
        Workspace.Raycast=none
        a.CFrame=node({LookVector=vec(1,0,0)})
        Cmd.beastStep()
        assert(not Cmd.beastPick(q,a,os.clock()),"do not see the player behind us")
        a.CFrame=node({LookVector=vec(-1,0,0)})
        Cmd.beastStep()
        a.CFrame,Workspace.Raycast=facing,oldSight
        assert(hits[1]==p and hits[2]==other and not Cmd.ActiveId)
        CB.OnChat(p,"free round?")
        assert(q.asker==p)
        q.untilAt=0
        assert(not Cmd.roundChat(p,"yeah") and q.mode=="normal")
        Cmd.roundChat(p,"can we do a free round?")
        assert(Cmd.roundChat(p,"nah play normal") and not q.asker and q.mode=="normal")
        map=node()
        assert(Cmd.beastRound()~=q and not Cmd.beastLive(q,"normal"))
        FH.MatchOn=none
        assert(not Cmd.beastRound() and not Cmd.round)
        print("free round, speaker ownership, spectator follow, nearest survivor, next target and reset ok")
        -- Two claims from the same person don't make an argument.
        local oldDelay,hist,oldTime=task.delay,CB.History,CB.lastDisputeAt
        local pending={}
        task.delay=function(_,f)table.insert(pending,f)end
        CB.History={}
        local llm=CB.tryLocal
        CB.tryLocal=function(item)
            assert(item.dispute and item.guard())
            table.insert(spoken,{item.text,item.guard})
            item.onSent(true)
            return true
        end
        local function chat(who,line)
            CB.Push(who.Name,line,who)
            return CB.groupTurn(who,line)
        end
        chat(p,"you left me in a pod")
        chat(p,"you sold")
        assert(#pending==0)
        chat(other,"i was hacking the last pc")
        assert(#pending==0 and CB.dispute)
        chat(p,"all good")
        local before=#spoken
        assert(#spoken==before and not CB.dispute)
        chat(p,"you left me")
        chat(other,"i was on the last pc")
        assert(#spoken==before and CB.dispute and not CB.dispute.spoke)
        chat(p,"ur selfish")
        assert(#pending==0)
        chat(p,"tango who's right?")
        assert(spoken[#spoken][1]:find("right"))
        chat(other,"my bad")
        assert(not CB.dispute and not spoken[#spoken][2]())
        CB.History={}
        chat(p,"my friend called me trash")
        chat(other,"i tried")
        assert(not CB.dispute)
        print("two-speaker argument, invitation only, apology, one reaction, no quoted insults ok")
        CB.tryLocal=llm
        task.delay,CB.History,CB.lastDisputeAt=oldDelay,hist,oldTime
        GetCurrentMap,FH.MatchOn,Follow.Target,Follow.AutoFarm,FH.ActiveSurvivor=getMap,oldMatch,oldTarget,oldFarm,oldNear
        Players.GetPlayers,Cmd.Hit,Follow.WalkTo,CB.Say,Cmd.Face=oldPlayers,oldHit,oldWalk,oldSay,oldFace
        a.Position,b.Position,b.Parent,CB.Mode=oldPos,oldB,oldParent,oldMode
    end
    CB.Say,FH.AmBeast,Cmd.Click,Cmd.AimBind=oldSay,oldBeast,oldClick,oldAim
    CB.Active=false
    print("hammer stops on ragdoll ok")
    LocalPlayer.Character=nil
    task.wait=error
end
key("Zero") assert(Follow.AutoFarm and not Follow.Target)
key("Zero") assert(not Follow.AutoFarm and not AH.Active and not AR.Active)
print("follow farm ok")
FH.True=function(player,flags) return player==p and flags==FH.BEASTN end
key("N") assert(TR.Mode=="front" and TR.Target==p and not TR.Frame.Visible)
key("C") assert(TR.Mode=="front")
key("N") assert(not TR.Active)
key("N") key("Zero")
assert(not TR.Active and Follow.AutoFarm)
key("Zero") key("V") key("Zero")
assert(Follow.AutoFarm and Btn.Spider.TextColor3~=GREEN)
key("Zero")
print("troll and movement transitions ok")
_G.FTFHubUnload()
print("unload ok")

end
runV5Tests()
