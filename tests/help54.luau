-- Exercise H, while manual movement and unrelated features are active.
local function exercise()
    local p=node({UserId=12,Parent=Players})
    -- INSERT VECTORS
    local now=100
    os={clock=function()return now end}
    local char=LocalPlayer.Character
    hum.Parent=char
    local origin=a.Position
    local map=node()
    local near,other=node({Position=vec(6,0,0)}),node({Position=vec(24,0,0)})
    local info={trig=near,owner=p,occupant=node(),ev=node()}
    local second={trig=other,owner=node({Parent=Players}),occupant=node(),ev=node()}
    GetCurrentMap=function()return map end
    local live,offered,beast,blocked,manual,focus,endpoint
    local action=node()
    local keys={}
    local function key()
        UserInputService.InputBegan.callback({KeyCode=Enum.KeyCode.H},false)
    end
    local function bad() error("manual Help tried to acquire motion or chat") end
    hum.Move,hum.MoveTo,FH.Move,CB.Say,AR.Rescue,Follow.WalkTo=bad,bad,bad,bad,bad,bad
    RepStore.FindFirstChild=function(_,n)
        if n=="ROC_SilentHelp" then return endpoint end
        if n=="RemoteEvent" then return action end
    end
    function action:FireServer(channel,kind,on,...)
        assert(channel=="Input" and kind=="Action" and select("#",...)==0)
        if on then assert(offered and not manual) end
        table.insert(keys,tostring(on))
    end
    UserInputService.IsKeyDown=function(_,k)return k==Enum.KeyCode.W or k==Enum.KeyCode.E and manual end
    UserInputService.GetFocusedTextBox=function()return focus end
    Ctl.Down[Enum.KeyCode.W]=true
    FH.SelectedTrigger=function(trig)return trig==offered end
    FH.True=function(pl,stat)return pl==LocalPlayer and stat==FH.RAG and blocked end
    FH.AmBeast=function()return beast end
    FH.InMatchPlayer=yes
    AR.Pods=function()return {live[near],live[other]} end
    AR.PodInfo=function(trig)return live[trig] end
    AR.BusyFlag,remoteHackActive=true,true
    task.spawn=function(f)f()end
    local runs=0
    local function check(status,events,tick,start)
        runs+=1
        beast,blocked,manual,focus,endpoint=nil,nil,nil,nil,nil
        LocalPlayer.Character=char
        map=node()
        live={[near]=info,[other]=second}
        offered,keys,Follow.Held,AR.Held,AH.TapDown=near,{},nil,nil,nil
        if start then start() end
        local steps=0
        task.wait=function(dt)
            now+=dt
            steps+=1
            assert(a.Position==origin and steps<205)
            if tick then tick(steps) end
        end
        key()
        assert(not Hub.helpBusy and a.Position==origin and Ctl.Down[Enum.KeyCode.W])
        assert(table.concat(keys,",")==events,"case "..runs.." events "..table.concat(keys,","))
        assert(Hub.helpStatus==status,"case "..runs.." status "..tostring(Hub.helpStatus))
    end
    check("FREE","true,false",function()live[near]=nil end)
    check("FREE","true,false",function(n)
        if n==4 then offered=other end
        if n==6 then live[other]=nil end
    end,function()offered=nil end)
    check("FREE","true,false",function(n)
        if n==4 then Follow.Held=nil end
        if n==6 then live[near]=nil end
    end,function()Follow.Held={}end)
    check("NO ACTION","",nil,function()offered=nil end)
    check("NO ACTION","",nil,function()manual=true end)
    check("NO ACTION","",nil,function()AR.Held=info.ev end)
    check("TIMEOUT","true,false")
    check("STOP","true,false",function()live[near]={owner=p,occupant={},ev=info.ev}end)
    check("STOP","true,false",function()beast=true end)
    check("STOP","true,false",function()map=node()end)
    check("STOP","true,false",function()LocalPlayer.Character=nil end)
    check("STOP","true,false",function()blocked=true end)
    check("STOP","true",function()manual=true end)
    check("STOP","true,false",function()focus={}end)
    check("STOP","true,false",function()offered=nil end)
    check("UNAVAILABLE","",nil,function()beast=true end)
    check("NO POD","",nil,function()live={}end)
    check(nil,"true,false",function(n)if n==7 then key()end end)
    local function remote(result)
        return function()
            local listener
            endpoint={IsA=yes,GetAttribute=function()return 1 end,OnClientEvent={}}
            function endpoint.OnClientEvent:Connect(f)
                listener=f
                return {Disconnect=function()listener=nil end}
            end
            function endpoint:FireServer(nonce,...)
                assert(type(nonce)=="number" and select("#",...)==0)
                listener(nonce-1,"OK")
                if result then listener(nonce,result) end
            end
        end
    end
    check("OK","",nil,remote("OK"))
    check("DENIED","",nil,remote("DENIED"))
    check("NO POD","",nil,remote("EMPTY"))
    check("TIMEOUT","",nil,remote(nil))
    print("HELP",runs)
end
exercise()
