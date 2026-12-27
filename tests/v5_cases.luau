local function key(name)
    UserInputService.InputBegan.callback({KeyCode=Enum.KeyCode[name]},false)
end
local p=node({Name="Alex",DisplayName="Alex",UserId=2,Parent=Players})
Players.GetPlayers=function() return {LocalPlayer,p} end
key("Five")
assert(CB.Active and CB.voice=="male")
assert(CB.Ask({text="2+3",player=p})=="5")
for _,r in ipairs(CB.topics) do
    local q = r[2]:split("|")[1]
    local a=CB.Ask({text=q,player=p})
    assert(type(a)=="string" and #a>0,q)
end
assert(Cmd.Intent("tom can u catch Alex")=="hit")
assert(Cmd.Intent("don't hit Alex")==nil)
assert(Cmd.FindTarget("catch Alex",p)==p)
local tip = CB.Ask({text="how do i hack",player=p})
assert(CB.localMemory[2].topic=="hack")
assert(CB.Ask({text="why",player=p})~=tip)
CB.Ask({text="hi",player={UserId=3}})
assert(CB.localMemory[2].topic=="hack" and not CB.localMemory[3].topic)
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
assert(Cmd.Intent("tom go to the exit")=="escape")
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
local mainNames="Tilt Head,Typing,Scream,Jeff Slash,Hug"
key("Tab") assert(Hub.page.Visible and mainEmotes()==mainNames)
key("Five") assert(not CB.Active)
key("Q") assert(mainEmotes()~=mainNames)
key("Tab") key("Tab") assert(Hub.page.Visible and mainEmotes()==mainNames)
key("Q")
key("P") assert(mainEmotes()==mainNames) key("P") key("Tab")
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
    Follow.Chase=function(t,goal,stop,abort)
        assert(not abort() and goal()==b.Position and stop()<=7)
        result="chase"
        return "arrived"
    end
    Follow.WalkTo=function(t,goal,stop,abort)
        assert(not abort() and goal())
        result=down and "guard" or "route"
        return "arrived"
    end
    task.wait=coroutine.yield
    for _,case in ipairs({{false,false,false,"chase"},{true,false,false,"route"},{false,true,true,"guard"},{false,false,true,"chase"}}) do
        blocked,down,match,result=case[1],case[2],case[3],nil
        local co=coroutine.create(Follow.Main)
        local ok,err=coroutine.resume(co,Follow.Token,p)
        assert(ok,tostring(err))
        assert(result==case[4],case[4])
        coroutine.close(co)
    end
    print("follow dispatch ok")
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
    Cmd.Hit(p,"tom catch Alex",Cmd.Token)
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
key("C") assert(TR.Mode=="door")
key("N") assert(not TR.Active)
key("N") key("Zero")
assert(not TR.Active and Follow.AutoFarm)
key("Zero") key("V") key("Zero")
assert(Follow.AutoFarm and Btn.Spider.TextColor3~=GREEN)
key("Zero")
print("troll and movement transitions ok")
_G.FTFHubUnload()
print("unload ok")
