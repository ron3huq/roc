LocalPlayer.Name="TANGO_MANGLE1360S" LocalPlayer.DisplayName="TANGO_MANGLE1360S"
local function key(name)
    UserInputService.InputBegan.callback({KeyCode=Enum.KeyCode[name]},false)
end
local p=node({Name="Alex",DisplayName="Alex",UserId=2,Parent=Players})
Players.GetPlayers=function() return {LocalPlayer,p} end
key("Five")
assert(CB.Active and CB.voice=="male")
assert(Cmd.Addressed("hello tango") and not Cmd.Addressed("hello tom"))
assert(CB.ReplyWaitDuration("hi")==3 and CB.ReplyWaitDuration(string.rep("a",100))==5)
CB.OnChat(p,"hello tango")
local first=CB.DirectReplies.queue[1]
assert(first and first.guard())
CB.OnChat(p,"u good?")
assert(not first.guard() and CB.DirectReplies.queue[2].guard())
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
    CB.Say=function(line)table.insert(spoken,line)end
    local token=Cmd.Token
    assert(Cmd.Process(p,"follow me") and Cmd.Process(p,"follow me"))
    assert(#spoken==1 and Cmd.Token==token and not Follow.Target)
    FH.MatchOn,CB.PlayerRepValue,FH.True,CB.Say=match,stat,check,say
    assert(Cmd.Intent("hit")=="hit")
    assert(not Cmd.Intent("hit Alex jk") and not Cmd.Intent("don't follow me"))
    print("offline archive, followups and Beast refusal ok")
end
key("Five") assert(CB.voice=="female")
assert(CB.Ask({text="boy or girl",player=p}):find("female"))
for _, r in ipairs(CB.topics) do
    assert(CB.Ask({text=r.words[1],player=p}))
end
key("Five") assert(not CB.Active)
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
key("Q") assert(mainEmotes()=="Cough,Oh no,Goon,Dance,Fling")
for i=3,16 do
    key("Q")
    local names=mainEmotes()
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
            __index=function(a,k) if k=="Unit" then return vec(x/m,y/m,z/m) end end,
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
    local co=coroutine.create(Follow.Main)
    for i=1,4 do
        assert(coroutine.resume(co,Follow.Token,p))
        if Hub.followTilt then break end
        now+=1
    end
    assert(Hub.followTilt==Follow.Token,"stationary tilt")
    FH.True=function(t,f)return t==p and f==FH.HACK_TYPING end
    assert(coroutine.resume(co))
    assert(not Hub.followTilt,"typing cancels tilt")
    coroutine.close(co)
    os=oldClock
    FH.True=function(t,f)return down and t==p and f==FH.RAG end
    a.Position=vec(0,0,0)
    print("follow dispatch ok")
    -- H must release both inputs without moving the root. All server calls are mocks.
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
    -- Simulate an in-range Beast command. Never issue actual mouse input.
    local swings=0
    local oldSay, oldBeast, oldClick, oldAim = CB.Say,FH.AmBeast,Cmd.Click,Cmd.AimBind
    FH.AmBeast=yes
    Cmd.AimBind=none
    CB.Say=none
    AH.Down=function()return false end
    CB.Active=true
    Cmd.ActiveId=Cmd.Token
    b.Position=vec(4,0,0)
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
