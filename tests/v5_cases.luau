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
    assert(Cmd.Intent("hit")=="hit")
    for _,sample in ipairs({
        {"đánh nó","hit","him"},{"đánh Alex rồi đưa nó vào pod","capture","alex"},
        {"đưa thằng bị hit đi bắt đi","capture","him"},{"take the guy you hit to a tube","capture","him"},
        {"then drag her into the pod","capture","him"},{"bring Alex to the pod","capture","alex"},
        {"tie him up","capture","him"},{"hit me","hit","me"},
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
    for _,q in ipairs({"đừng đánh nó","tôi bị đánh","what if you hit him","don't pod him","i hit him"}) do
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
        "get that survivor",
    },
    capture = {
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
for _, message in ipairs({"after school", "to be honest", "hit me up", "do not attack Alex", "catch me if you can"}) do
    assert(not Cmd.Intent(message),message)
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
    local a,b=node({Position=vec(0,0,0)}),node({Position=vec(14,0,0),AssemblyLinearVelocity=vec(0,0,0),Parent=p})
    local hum=node({Health=100,HipHeight=2})
    LocalPlayer.Character=node({FindFirstChild=function()return a end, FindFirstChildOfClass=function()return hum end})
    p.Character=node({FindFirstChild=function()return b end})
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
        CB.OnChat(p,"hit me")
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
