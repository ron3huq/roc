local function runV5Tests()
LocalPlayer.Name="TANGO_MANGLE1360S" LocalPlayer.DisplayName="TANGO_MANGLE1360S"
local function key(name)
    UserInputService.InputBegan.callback({KeyCode=Enum.KeyCode[name]},false)
end
local p=node({Name="Alex",DisplayName="Alex",UserId=2,Parent=Players})
Players.GetPlayers=function() return {LocalPlayer,p} end
assert(Follow.AutoFarm and AH.Active and AR.Active)
CB.bootInput({UserInputType=Enum.UserInputType.MouseMovement})
assert(CB.bootPending)
CB.bootInput({UserInputType=Enum.UserInputType.Keyboard,KeyCode=Enum.KeyCode.P})
CB.bootCheck()
assert(not CB.Active and not CB.bootPending)
-- Recreate a fresh launch with no keyboard input.
CB.bootPending=true
key("Zero")
assert(not Follow.AutoFarm and not CB.Active)
CB.bootCheck()
assert(CB.Active and CB.voice=="male")
assert(Cmd.Addressed("hello tango") and not Cmd.Addressed("hello tom"))
assert(CB.ReplyWaitDuration("hi")==3 and CB.ReplyWaitDuration(string.rep("a",100))==5)
do
    local other=node({Name="Jamie",DisplayName="Jamie",UserId=928,Parent=Players})
    local oldOut,prev=CB.Out,CB.DirectReplies
    CB.Out,CB.DirectReplies={},nil
    CB.speaker(other).plea=os.clock()
    CB.OnChat(other,"shut up tango")
    CB.OnChat(other,"shut up")
    assert(#CB.Out==1 and CB.Out[1].text:find("favor") and CB.CanSpeak())
    CB.OnChat(other,"tango how are u")
    CB.OnChat(other,"tango where are u from")
    local last=CB.DirectReplies.queue[#CB.DirectReplies.queue]
    assert(last and last.guard() and last.text:find("private"))
    assert(CB.Ask({player=other,text="who created u tango"}):find("account or"))
    assert(CB.Ask({player=other,text="the chat"}):find("custom chat"))
    assert(CB.Ask({text="my favorite anime is Naruto",player=other}))
    assert(CB.Ask({text="what anime do i like",player=other})=="you said Naruto")
    assert(CB.Ask({text="i meant yours",player=other}):find("Haikyuu"))
    CB.OnChat(other,"mute")
    assert(CB.speaker(other).mute and CB.CanSpeak() and not CB.speaker(p).mute)
    CB.OnChat(other,"unmute")
    assert(not CB.speaker(other).mute)
    CB.Out,CB.DirectReplies=oldOut,prev
    print("single retort, mute scoped by speaker, creator, recovery after questions ok")
end
do
    local beast,match,inside,stat=FH.AmBeast,FH.MatchOn,FH.InMatchPlayer,FH.True
    local other=node({Name="Kira",DisplayName="Kira",UserId=973,Parent=Players})
    local oldOut,prev,mode=CB.Out,CB.DirectReplies,CB.Mode
    local yes,no=function() return true end,function() return false end
    FH.AmBeast,FH.MatchOn,FH.InMatchPlayer,FH.True=no,yes,yes,no
    CB.Out,CB.DirectReplies={},nil
    CB.OnChat(other,"hey tango")
    local old=CB.DirectReplies.queue[1]
    assert(old.guard())
    local pending={tok=CB.Token,player=other}
    CB.localChat.latest[other.UserId]=pending
    for _,m in ipairs({"normal","player","funny"}) do
        CB.Mode=m
        for _,word in ipairs({"hit","HIT!!","@Tango hit","hit hit","hittt tango","bro hit","i got hit"}) do
            assert(CB.HitCall(word),word)
            CB.OnChat(other,word)
        end
    end
    CB.Mode=mode
    assert(not CB.ReplyAlive(old.item) and pending.superseded and not CB.localChat.latest[other.UserId])
    assert(#CB.DirectReplies.queue==1 and #CB.Out==0)
    for _,text in ipairs({"hit me","come hit me","hit Alex","did u get hit","hit help me","that hit hard"}) do
        assert(not CB.HitCall(text))
    end
    CB.OnChat(other,"tango where is italy?")
    assert(CB.DirectReplies.queue[2].guard() and CB.DirectReplies.queue[2].text:find("Europe"))
    FH.AmBeast=yes
    assert(not CB.HitCall("hit") and Cmd.Intent("hit")=="hit")
    FH.AmBeast,FH.InMatchPlayer=no,no
    assert(not CB.HitCall("hit"))
    FH.AmBeast,FH.MatchOn,FH.InMatchPlayer,FH.True=beast,match,inside,stat
    CB.Out,CB.DirectReplies=oldOut,prev
    print("survivor hit call silent, next question live, Beast and lobby unaffected")
end
CB.OnChat(p,"hello tango")
local first=CB.DirectReplies.queue[1]
assert(first and first.guard())
CB.OnChat(p,"u good?")
assert(first.guard() and CB.DirectReplies.queue[2].guard())
CB.OnChat(p,"umm")
assert(first.guard() and CB.DirectReplies.queue[2].guard())
CB.OnChat(p,"bro tango do you know where is italy?")
assert(CB.DirectReplies.queue[3].text:find("Europe") and CB.DirectReplies.queue[3].guard())
CB.localMemory={}
local replies={}
for _,q in ipairs({"hello tango","u good?","how old are u","whaat are u talking about","what can u do","what are u talking","are u a bot","u dont understand what i say","u good?"}) do
    local line=CB.Ask({text=q,player=p})
    assert(line and not replies[line] and not line:find("tom ") and not line:find("context"),q)
    replies[line]=true
end
assert(not CB.Ask({text="umm",player=p}))
assert(not CB.Ask({text="unknown sentence 123",player=p}))
assert(CB.Ask({text="who am i",player=p}):find("Alex"))
assert(CB.Ask({text="2+3",player=p})=="5")
for _,r in ipairs(CB.topics) do
    local q = r[2]:split("|")[1]
    local a=CB.Ask({text=q,player=p})
    assert(type(a)=="string" and #a>0,q)
end
assert(Cmd.Intent("tango can u catch Alex")=="hit")
assert(Cmd.Intent("don't hit Alex")==nil)
assert(Cmd.FindTarget("catch Alex",p)==p)
local tip = CB.Ask({text="how do i hack",player=p})
assert(CB.localMemory[2].topic=="hack")
assert(CB.Ask({text="why",player=p})~=tip)
CB.Ask({text="hi",player={UserId=3}})
assert(CB.localMemory[2].topic=="hack" and not CB.localMemory[3].topic)
do
    local function ask(text) return CB.Ask({text=text,player=p}) end
    local count,topics=0,0
    for name in pairs(CB.notes) do
        topics+=1
        local found=CB.reference("explain "..name,{},function(_,lines) return lines[1] end)
        assert(found,name)
    end
    for frame in pairs(CB.frames) do
        count+=1
        local query=frame:gsub("ztopic","black holes")
        local found,reply=CB.reference(query,{},function(_,lines) return lines[1] end)
        assert(found and reply,query)
    end
    assert(count==2000 and topics==100)
    CB.localMemory={}
    local note=ask("Tango can u explain black holes pls?")
    assert(note and note:find("light"),tostring(note))
    assert(ask("tell me more"):find("glow"))
    assert(ask("hey how r u doing rn?"))
    assert(ask("how do i juke the beest?"))
    assert(CB.localMemory[2].subject=="loop")
    assert(ask("why"))
    assert(ask("i hear the heartbaet") and CB.localMemory[2].subject=="nearby")
    assert(ask("what's ur fav color?") and CB.localMemory[2].subject=="color")
    assert(ask("hey how to hack") and CB.localMemory[2].subject=="hack")
    assert(ask("im lost"))
    assert(ask("upstairs"))
    assert(CB.localMemory[p.UserId].subject=="lostReply")
    local match,stat,check,say=FH.MatchOn,CB.PlayerRepValue,FH.True,CB.Say
    FH.MatchOn=yes
    CB.PlayerRepValue=function()return 2 end
    FH.True=function(t,f)return t==p and f==FH.BEASTN end
    assert(ask("how many comps left?"):find("2"))
    assert(ask("whos the beast?"):find("Alex"))
    local spoken={}
    CB.Say=function(line)table.insert(spoken,line) return true end
    local token=Cmd.Token
    assert(Cmd.Process(p,"follow me") and Cmd.Process(p,"follow me"))
    assert(#spoken==1 and Cmd.Token==token and not Follow.Target)
    FH.MatchOn,CB.PlayerRepValue,FH.True,CB.Say=match,stat,check,say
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
        assert(CB.Ask({text="who is blair?",player=p}):find("Blair"))
        assert(CB.ShouldReply(p,"tango who are u talking about"))
        Players.GetPlayers=oldPlayers
    end
    do
        local say,acks,token=CB.Say,CB.acks,Cmd.Token
        local replies={}
        CB.Say=function(line,_,_,_,guard,kind)
            assert(kind=="command" and guard())
            table.insert(replies,{line=line,guard=guard})
            return true
        end
        local other=node({Name="Blair",UserId=58,Parent=Players})
        for _,intent in ipairs({"follow","rescue","hit","capture"}) do
            for _,target in ipairs({p,other}) do
                CB.acks={}
                local active=true
                assert(CB.actionReply(intent,p,target,function() return active end))
                local reply=replies[#replies]
                assert(table.find(CB.actionReplies[intent..(p==target and "_self" or "_other")],reply.line))
                assert(not reply.line:find("got them out") and not reply.line:find("captured"))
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
        CB.Say,CB.acks,Cmd.Token=say,acks,token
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
        HttpService.JSONEncode=function(_,body) assert(body.role=="lobby") return "test" end
        HttpService.JSONDecode=function() return {lines={"sure","what map?","airport?"}} end
        task.delay=function(t,fn) if t<1 then fn() end end
        CB.DirectDeliver=function(item,line,_,guard)
            assert(guard() and line=="sure" and item.extra=="what map?" and item.third=="airport?")
            delivered+=1
        end
        local item={text="wanna play",name="Alex",player=p,tok=CB.Token,mode=CB.Mode,at=os.clock()}
        assert(CB.tryLocal(item) and called==1 and delivered==1)
        request,task.delay,HttpService.JSONEncode,HttpService.JSONDecode,CB.DirectDeliver=transport,delay,encode,decode,deliver
        FH.MatchOn,FH.AmBeast=oldMatch,oldBeast
    end
    assert(not Cmd.Intent("hit Alex jk") and Cmd.Intent("don't follow me")=="stop")
    CB.localMemory={}
    for _,q in ipairs({"tango?", "bro tango you so bad","what is it tango","nice","dude tango","why u go silent dude",
        "do you know that yesterday u ruined my experience?", "where is the rest people", "where is blair",
        "do you know blair?", "where is the earth","can u call to john pork", "why are u quiet"}) do
        assert(ask(q),q)
    end
    assert(ask("bro tango do you know where is italy?"):find("Europe"))
    assert(ask("what is its capital?"):find("Rome"))
    assert(ask("where is paris?"):find("France"))
    assert(ask("how are u") and ask("good"):find("?") and ask("survivor"))
    for q,intent in pairs({
        ["go around now"]="circle",["go around me"]="circle",["tango jump 2x"]="jump",
        ["can u tilthead?"]="tilt",["do a little dance for me"]="dance",["dont follow me now"]="stop",
        ["can u find me a computer"]="find",["find me a computer pls tango"]="find",
        ["hit Alex and tie them up and take them to a tube"]="capture",
        ["tie Alex up and put him in a pod"]="capture",
    }) do assert(Cmd.Intent(q)==intent,q) end
    assert(Cmd.jumpCount("jump 2x")==2 and Cmd.jumpCount("jump twice")==2)
    CB.localMemory={}
    assert(ask("camping is unfair"):find("pod"))
    assert(ask("nah it's allowed"):find("allowed"))
    assert(ask("what if there's one pc left?"):find("one pc"))
    assert(ask("why?"):find("exits"))
    local other={UserId=22,Name="Blair",DisplayName="Blair"}
    local function askOther(text) return CB.Ask({text=text,player=other}) end
    assert(askOther("dogs vs cats"):find("cats"))
    assert(ask("i disagree"):find("survivors"))
    assert(askOther("why?"):find("walks"))
    assert(ask("beast is op"):find("team"))
    assert(ask("one hit and im down"):find("rope"))
    assert(ask("but vents"):find("window"))
    assert(ask("what do u think about ai"):find("draft"))
    assert(ask("nah it makes mistakes"):find("source"))
    assert(ask("i agree"):find("trust"))
    assert(ask("actually i meant music"):find("hook"))
    assert(ask("is minecraft better than roblox"):find("minecraft"))
    assert(ask("why"):find("world"))
    assert(ask("why are you a bot") and CB.localMemory[2].subject=="identity")
    assert(not Cmd.Intent("camping is unfair") and not Cmd.Intent("jump is overrated"))
    assert(askOther("i don't think camping is fair"):find("time"))
    for name in pairs(CB.notes) do
        assert(CB.views[name] and #CB.views[name]>=4,name)
        assert(CB.findSubjects(name)==name,name)
    end
    local q=node({Name="Jay",UserId=79,Parent=Players})
    local function scene(line,point,who)
        local item={text=line,player=who or q}
        local response=CB.Ask(item)
        assert(response and item.social and CB.localMemory[item.player.UserId].scene.point==point,line)
        assert(not response:find("|",1,true))
        if point=="pick" and line:find("messi") then assert(response:find("Ronaldo")) end
        assert(point=="vote" or not Cmd.Intent(line),line.." triggered a command")
    end
    scene("ronaldo or messi?", "pick")
    scene("goals win games bro","goals")
    scene("wdym","goals")
    scene("u always forget the ucl","europe",{UserId=78})
    scene("ucl has the best teams","pressure")
    scene("ronaldo did it in 3 leagues tho","leagues")
    scene("messi had xavi and iniesta","team")
    scene("lets try that new obby","start")
    scene("i missed by a pixel","miss")
    scene("YES FINALLY MADE IT","clear")
    scene("vote homestead pls","vote")
    scene("yall are cooked","boast")
    scene("my door won't close","door")
    scene("bro he literally blocked me in","block")
    scene("hes floating","odd")
    scene("it's just for fun","excuse")
    scene("u on?","queue")
    scene("brb","away")
    scene("im back","back")
    local real,wait,chat,last,out,lastSend,lastBot,thread=os,task.wait,FH.Chat,CB.LastHumanAt,CB.OutAt,CB.LastSend,CB.LastBotAt,CB.PlayerThread
    local now=real.clock()
    os={clock=function() return now end}
    task.wait=function(d) now+=math.max(d,0.001) end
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
    print("three messages, interruption and 2-4 second gaps ok")
    os,task.wait,FH.Chat,CB.LastHumanAt,CB.OutAt,CB.LastSend,CB.LastBotAt,CB.PlayerThread=real,wait,chat,last,out,lastSend,lastBot,thread
    print("debate reasons, subject changes and speaker isolation ok")
    print("screenshot dialogue and commands ok")
    print("offline archive, followups and Beast refusal ok")
end
key("Five") assert(not CB.Active)
CB.bootCheck() assert(not CB.Active)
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
local mainNames="Tilt Head,Typing,I beg U,uh yes,Hug"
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
for i=3,16 do
    key("Q")
    local names=mainEmotes()
    if i==4 then assert(names:match("^Darken"),names) end
    if i==5 then assert(names:match("^R Slash"),names) end
    if i==6 then assert(names:match("^Guitar"),names) end
    if i==3 then assert(names=="Manipulate,Drink,Ey You,Bomb,Painting",names) end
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
print("tabs spider ok")
key("Zero") assert(Follow.AutoFarm and AH.Active and AR.Active)
key("Eight") assert(Follow.Picking and not Follow.AutoFarm)
key("One") assert(Follow.Target==p and AH.Active and AR.Active and FH.MotionValid(Follow.Token))
do
    local function vec(x,y,z)
        local m = math.sqrt(x*x+y*y+z*z)
        return setmetatable({X=x,Y=y,Z=z,Magnitude=m}, {
            __index=function(a,k) if k=="Unit" then return vec(x/m,y/m,z/m) elseif k=="Dot" then return function(u,v)return u.X*v.X+u.Y*v.Y+u.Z*v.Z end end end,
            __add=function(a,b) return vec(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end,
            __sub=function(a,b) return vec(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end,
            __mul=function(a,b) return vec(a.X*b,a.Y*b,a.Z*b) end,
        })
    end
    Vector3.new=vec
    do
        local s={}
        local goal=vec(86,37,319)
        local loops=0
        for i,x in ipairs({160,157,154,150,153,157,160,157,154,150,153,157,160}) do
            local dir=Follow.ReturnLane(s,i*0.24,vec(x,27,230),goal)
            if dir then loops+=1 assert(dir.X<0) end
        end
        assert(loops==1)
        for _,kind in ipairs({"straight","climb","moving","stop","teleport"}) do
            local state={}
            for i=1,90 do
                local x=i%6<3 and 4 or -4
                local pos=vec(kind=="straight" and i*2 or kind=="stop" and 0 or kind=="teleport" and x*10 or x,
                    kind=="climb" and i or 0,0)
                assert(not Follow.ReturnLane(state,i*0.25,pos,kind=="moving" and vec(i*2,0,0) or goal),kind)
            end
        end
        local tread={Position=vec(159.5,25.5,229.9),Action=Enum.PathWaypointAction.Walk}
        local step={Position=vec(159.5,31.1,232.8),Action=Enum.PathWaypointAction.Jump}
        local at=vec(159.3,27.3,229.9)
        assert(Follow.OnTread(at,24.3,tread,step))
        assert(not Follow.OnTread(at,17,tread,step))
        tread.Action=Enum.PathWaypointAction.Jump
        assert(not Follow.OnTread(at,24.3,tread,step))
        local ray,vent,belt,rejected,clear=Workspace.Raycast,FH.VentBetween,FH.BeltBetween,FH.LaneRejected,FH.ApproachClear
        FH.VentBetween,FH.BeltBetween,FH.ApproachClear=none,none,yes
        FH.LaneRejected=function(from,to)return to.X>4 end
        Workspace.Raycast=function(_,_,dir) if dir.Y<0 then return {Normal=vec(0,1,0)} end end
        local dir=Follow.BreakerDirection(vec(0,3,0),vec(20,3,0),0)
        assert(dir and dir.X<0.8)
        Workspace.Raycast=none
        assert(not Follow.BreakerDirection(vec(0,3,0),vec(20,3,0),0))
        Workspace.Raycast,FH.VentBetween,FH.BeltBetween,FH.LaneRejected,FH.ApproachClear=ray,vent,belt,rejected,clear
        assert(DG.Classify({motionActive=true,moveDir=1,v=16})=="moving")
        print("returning to the same floor, moving target, safe breakout, tread before jump ok")
    end
    do
        local function lane(x,dir)
            return {dir=vec(0,0,dir),side=vec(1,0,0),p=vec(x,6,0),slope=dir*0.45,length=12,width=3}
        end
        local up,down=lane(0,1),lane(8,-1)
        local old=FH.Belts
        HideState.belts[up]=true
        FH.Belts=function()return {up,down}end
        assert(FH.BeltBetween(vec(8,3,-14),vec(8,14,14))==down)
        assert(not FH.BeltBetween(vec(8,14,14),vec(8,3,-14)))
        assert(not FH.BeltBetween(vec(0,3,-14),vec(0,14,14)))
        assert(not FH.BeltBetween(vec(8,35,-14),vec(8,35,14)))
        assert(not FH.BeltBetween(vec(8,3,-26),vec(8,14,14),5))
        local entry,twin=FH.BeltEntry(down)
        assert(twin==up and entry.X==0 and entry.Z< -12)
        local floor,clear,vent=Follow.GoalOnFloor,FH.ApproachClear,FH.VentBetween
        FH.VentBetween,Follow.GoalOnFloor,FH.ApproachClear=none,none,yes
        local rider={Position=vec(8,7,0)}
        local landing=FH.BeltRedirect(888,{},rider,down)
        assert(landing and landing.Z<0 and landing.X==8)
        Follow.GoalOnFloor=yes
        rider.Position=vec(8,3,-16)
        FH.ApproachClear=function(_,goal)return goal.X>=2 end
        local parallel=FH.BeltRedirect(888,{},rider,down)
        assert(parallel and parallel.X==2 and parallel.Z==-16)
        FH.VentBetween,Follow.GoalOnFloor,FH.ApproachClear=vent,floor,clear
        HideState.belts[up]=nil FH.Belts=old
        local feet,probe,limits,clear=FH.Feet,FH.MotionProfile,FH.NativeJumpLimits,Follow.PlanClear
        FH.Feet=function()return 0 end
        FH.NativeJumpLimits=function()return 4,7 end
        Follow.PlanClear=yes
        local actor,goal={RootPart={Position=vec(0,0,0)}},vec(3,0,0)
        for _,case in ipairs({{"stairs",3,false},{"jump",0.7,false},{"jump",2,true,false},{"jump2",5,true,true},{"jump2",9,false}}) do
            FH.MotionProfile=function()return case[1],case[2] end
            local allowed,dbl=FH.BeastTakeoff(actor,goal,10)
            assert(allowed==case[3] and dbl==case[4])
            assert(not FH.BeastTakeoff(actor,goal,FH.LastJump+0.2))
        end
        FH.Feet,FH.MotionProfile,FH.NativeJumpLimits,Follow.PlanClear=feet,probe,limits,clear
        print("directional escalators, opposite lane entry, separate floor, Beast jump height and cooldown ok")
    end
    local a,b=node({Position=vec(0,0,0)}),node({Position=vec(14,0,0),AssemblyLinearVelocity=vec(0,0,0),Parent=p})
    local hum=node({Health=100,HipHeight=2})
    LocalPlayer.Character=node({FindFirstChild=function()return a end, FindFirstChildOfClass=function()return hum end})
    p.Character=node({FindFirstChild=function()return b end})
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
    FH.Stat=none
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
                        assert(abort())
                    elseif trips==2 then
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
        a.Position=vec(0,0,0)
        down=false
        CB.OnChat(p,"hit")
        assert(routes==2 and clicks==2 and not Cmd.ActiveId,"Beast bare hit")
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
        local first=function(_,options)return options[1]end
        assert(select(2,CB.roundAnswer("is the exit open",first))=="still need to open one")
        FH.AnyExitOpen=yes
        assert(select(2,CB.roundAnswer("is the exit open",first))=="yeah one's open")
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
        do
            local backups={}
            local fake={Done=none,FaceComputer=none,FaceCoHacker=none,ComputerContactClear=yes,
                ComputerSlotTaken=none,ContactApproachValid=yes,Stat=none,Move=none}
            for k,v in pairs(fake) do backups[k]=FH[k] FH[k]=v end
            local oldWait,oldGate=task.wait,Ctl.Gate
            Ctl.Gate=none
            local slot=lever(4,node())
            door.Parent=map
            slot.Size=vec(4,5,3)
            local point=FH.KeyboardPoint(slot,vec(0,0,0),0)
            assert(point.X>2 and point.X<2.5 and point.Z==0)
            local started=clock
            a.Position=vec(0,0,0)
            FH.Move=function(_,_,goal)
                assert(goal.X<=2.5)
                a.Position=goal
                return true
            end
            task.wait=function(dt)clock+=dt end
            FH.Done=function()return clock-started>3.1 end
            FH.Stat=function(_,k)
                if k==FH.HACK_EVENT and a.Position.X>=2 then return {Value=slot} end
                if k==FH.HACK_INPUT then return {Value=pressed~=nil} end
            end
            presses,releases=0,0
            assert(FH.ComputerContact(55,door,slot,none)=="done")
            assert(presses==1 and releases==1 and not Follow.InputOwner)
            a.Position=vec(0,0,0)
            FH.Move=function() a.Position=vec(0,0,math.sin(clock*70)*0.3) return true end
            started=clock
            assert(FH.ComputerContact(55,door,slot,none)=="blocked" and clock-started<1.65)
            -- Actual School and Homestead seat coordinates. A front player
            -- at a side boundary still owns exactly one slot via ActionEvent.
            local function seat(x,y,z)
                local q=lever(x,node())
                q.Position=vec(x,y,z)
                q.Size=vec(2,5,2)
                q.CFrame.PointToObjectSpace=function(_,p)return p-q.Position end
                q.CFrame.PointToWorldSpace=function(_,p)return p+q.Position end
                return q
            end
            local left,mid,right=seat(108.6,50.8,4.1),seat(112.8,50.8,-0.8),seat(108.5,50.8,-5.7)
            local seats={left,mid,right}
            local start=vec(112.3,50.8,3)
            assert(FH.KeyboardSeat(seats,start,nil,{Parent=mid},true)==mid)
            assert(FH.KeyboardSeat(seats,left.Position,nil,{Parent=mid},true)==left)
            assert(FH.KeyboardSeat(seats,mid.Position,nil,nil,false)==mid)
            assert(not FH.KeyboardSeat(seats,mid.Position+vec(0,10,0),nil,mid,true))
            local v=vec(0,0,-16)
            assert(FH.KeyboardSeat(seats,left.Position+vec(0,0,4),v,nil,false)==left)
            assert(not FH.KeyboardSeat(seats,left.Position+vec(0,0,4),v*(-1),nil,false))
            local corner=FH.KeyboardCorner(seats,left,start,false)
            assert(corner.Z>4.6 and math.abs(corner.X-start.X)<0.05)
            local home={seat(8.4,21.2,261.4),seat(5.2,21.2,256.7),seat(5.2,21.2,266.1)}
            assert(FH.KeyboardCorner(home,home[3],vec(8.2,21.7,265.2),false).Z>266.6)
            local slots,occupied,clear,floor=FH.CompTriggers,FH.OccupiedKeyboards,FH.ApproachClear,Follow.GoalOnFloor
            FH.CompTriggers=function()return seats end
            local busy={[mid]=true}
            FH.OccupiedKeyboards=function() return busy end
            FH.ComputerSlotTaken=function(_,t) return busy[t] end
            FH.ApproachClear,Follow.GoalOnFloor=yes,yes
            a.Position=start
            FH.Stat=none
            assert(FH.FreeKeyboards(door,start,{})[1]==left)
            busy[left]=true
            assert(FH.FreeKeyboards(door,start,{})[1]==right)
            busy[right]=true
            assert(#FH.FreeKeyboards(door,start,{})==0)
            busy[left],busy[right]=nil,nil
            local walked=false
            FH.Move=function(_,_,goal)
                if not walked then assert(goal.Z>4.6 and goal.X>112) walked=true end
                assert(not (goal.X<112 and goal.Z<3.7),"shortcut through desk")
                a.Position=goal
                return true
            end
            local function simulate(kind)
                presses,releases,pressed=0,0,nil
                local began=clock
                local function progress()
                    if not pressed then return 0 end
                    if kind=="zero" or kind=="retry" and presses<2 then return 0 end
                    if kind=="pause" then return 0.6+math.max(clock-pressed-1.5,0)*0.1 end
                    return math.min(1,(clock-pressed)*0.1)
                end
                FH.Stat=function(_,k)
                    if k==FH.HACK_EVENT and FH.ContactDistance(left,a.Position)<0.06 then return {Value=left} end
                    if k==FH.HACK_INPUT then return {Value=pressed~=nil} end
                    if k==FH.HACK_PROGRESS then return {Value=progress()} end
                end
                FH.Done=function()return progress()>=0.95 end
                local result=FH.ComputerContact(55,door,left,none)
                assert(presses==releases and not Follow.InputOwner)
                return result,clock-began
            end
            assert(simulate("ok")=="done" and walked and presses==1)
            assert(simulate("pause")=="done" and presses==1)
            assert(simulate("retry")=="done" and presses==2)
            local check=FH.ComputerSlotTaken
            FH.ComputerSlotTaken=function() return pressed and clock-pressed>0.14 end
            assert(simulate("zero")=="occupied" and presses==1 and releases==1)
            FH.ComputerSlotTaken=check
            local result,elapsed=simulate("zero")
            assert(result=="unconfirmed" and elapsed<5.5 and presses==3)
            assert(FH.FreeKeyboards(door,a.Position,{})[1]==right)
            FH.SlotRejected[left]=nil
            busy[left]=true
            assert(simulate("ok")=="occupied" and presses==0)
            busy[left]=nil
            FH.Stat=function(_,k) if k==FH.HACK_EVENT then return {Value=mid} end end
            busy[mid]=nil
            a.Position=start
            assert(FH.ComputerContact(55,door,left,none)=="reselect")
            FH.CompTriggers,FH.OccupiedKeyboards,FH.ApproachClear,Follow.GoalOnFloor=slots,occupied,clear,floor
            print("School / Homestead PC corners, active seats, switch, delayed and false E acknowledgments ok")
            for k,v in pairs(backups) do FH[k]=v end
            task.wait,Ctl.Gate=oldWait,oldGate
            print("PC edge, acknowledged hold, sideways jitter bounded ok")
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
                local oldTrue,oldWait,oldApproach=FH.True,task.wait,FH.ApproachClear
                local holds,moves,arrived=0,0,nil
                a.Position,begin=vec(1,0,0),clock
                FH.ApproachClear=yes
                FH.True=function(_,k)return k==FH.ESC and arrived and clock-arrived>=0.62 end
                FH.Move=function(_,_,goal)
                    if goal==a.Position then
                        holds+=1
                        assert(a.Position.X>state.center.X)
                        arrived=clock
                    else
                        assert(goal.X>=a.Position.X and goal.X>state.center.X and not arrived)
                        moves+=1
                        a.Position=vec(math.min(a.Position.X+0.45,goal.X),0,0)
                    end
                    return true
                end
                task.wait=function(dt) clock+=dt end
                assert(saved.ExitTraverse(55,{door=door,stand=tr,center=state.center,triggers={tr}},none))
                assert(holds==1 and moves>3 and not FH.ExitTraversal)
                FH.True,task.wait,FH.ApproachClear=oldTrue,oldWait,oldApproach
                print("continuous ExitDoor entry, delayed escape flag, no backward motion ok")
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
        Cmd.beastStep()
        Cmd.beastStep()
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
        CB.Say=function(line,_,sent,_,valid,kind)
            assert(kind=="group" and valid())
            table.insert(spoken,{line,valid})
            if sent then sent(true) end
        end
        local function chat(who,line)
            CB.Push(who.Name,line,who)
            return CB.groupTurn(who,line)
        end
        chat(p,"you left me in a pod")
        chat(p,"you sold")
        assert(#pending==0)
        chat(other,"i was hacking the last pc")
        assert(#pending==1)
        chat(p,"all good")
        local before=#spoken
        pending[1]()
        assert(#spoken==before and not CB.dispute)
        chat(p,"you left me")
        chat(other,"i was on the last pc")
        pending[2]()
        assert(#spoken==before+1 and CB.dispute.spoke)
        chat(p,"ur selfish")
        assert(#pending==2)
        chat(p,"tango who's right?")
        assert(spoken[#spoken][1]:find("save"))
        chat(other,"my bad")
        assert(not CB.dispute and not spoken[#spoken][2]())
        CB.History={}
        chat(p,"my friend called me trash")
        chat(other,"i tried")
        assert(not CB.dispute)
        print("two-speaker argument, callback, apology, one reaction, no quoted insults ok")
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
