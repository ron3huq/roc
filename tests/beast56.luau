-- Geometry, timing and cancellation. All actions are local spies.
local function hunt()
    local p=node({UserId=22,Name="Alex",Parent=Players})
    -- INSERT VECTORS
    local now=100
    os={clock=function()return now end}
    local map=node({Parent=Workspace})
    GetCurrentMap=function()return map end
    RootNow=function()return a end
    GetHumanoid=function()return hum end
    a.Position,a.Size,a.Parent=vec(0,3,0),vec(2,2,1),LocalPlayer.Character
    a.AssemblyLinearVelocity=vec(16,0,0)
    hum.Sit,hum.RootPart,hum.WalkSpeed,hum.MoveDirection=false,a,16,vec(1,0,0)
    hum.FloorMaterial,hum.UseJumpPower,hum.JumpPower=Enum.Material.Plastic,true,50
    FH.Feet=function()return 0 end
    FH.True,FH.VentBetween,FH.RefreshFilter,FH.TraversalStairs=none,none,none,none
    Follow.RescueSurfaceLane,Follow.RescueFailedPart,FH.CanDoubleInput=none,none,none
    FH.CollisionBody=function()return .8,4,.1 end
    FH.ApproachClear,FH.AmBeast=yes,yes
    local tok={hunt=true,owner="command",ok=yes}
    local prop=node()
    local count=0
    for _,case in ipairs({"sill","rail","threshold","wall","roof","shaft","vent","edge","flat","runner","carry","stairs","wrongway"}) do
        now+=3
        local height=case=="flat" and 0 or case=="wall" and 12 or 2.55
        local lo=case=="rail" and 1.8 or 0
        local hit={Normal=vec(-1,0,0),Distance=2,Instance=prop}
        FH.VentBetween=case=="vent" and yes or none
        FH.DoorOf=case=="threshold" and yes or none
        FH.TraversalStairs=case=="stairs" and function()return 2 end or none
        Workspace.Raycast=function(_,pos,d)
            if d.Y<0 then
                if case=="shaft" or case=="edge" and pos.Z>0.4 then return end
                return {Position=vec(pos.X,0,pos.Z),Normal=vec(0,1,0)}
            end
            if pos.Y>=lo and pos.Y<=height and d.X>=2 then return hit end
        end
        FH.TraversalSweep=function(_,origin,dir,reach,h,r,depth,up)
            if up then return true,case=="roof" and hit or nil end
            if origin.Y<height and origin.Y+h>lo and reach>2 then return true,hit end
            return true,nil
        end
        tok.runnerUntil=case=="runner" and now+2 or nil
        tok.carrying=case=="carry"
        hum.MoveDirection=vec(case=="wrongway" and -1 or 1,0,0)
        local ok,landing=FH.BeastVault(hum,a,b.Position,tok,now)
        local expected=case=="sill" or case=="rail" or case=="threshold"
        assert(ok==expected,case)
        if expected then assert(landing.X>3.5 and landing.X<=6) end
        count+=1
    end
    assert(Cmd.HitRange==6.5)
    for _,d in ipairs({2,3.25,6.49,6.5,6.51,12}) do
        b.Position=vec(d,3,0)
        assert(Cmd.swingReady(a,b)==(d<=6.5))
    end
    b.Position=vec(5,3,0)
    FH.ApproachClear=none
    assert(not Cmd.swingReady(a,b))
    FH.ApproachClear=yes
    FH.VentBetween=yes
    assert(not Cmd.swingReady(a,b))
    FH.VentBetween=none
    local instant=0
    for i=0,999 do
        local delay=Cmd.ropeDelay(i/1000,i/999)
        if delay==0 then instant+=1 else assert(delay>=.28 and delay<=.66) end
    end
    assert(instant==400)
    local oldRand=math
    local choice=0.75
    math=setmetatable({random=function()return choice end},{__index=math})
    local valid,rag,linked=true,true,false
    local waits,clicks=0,0
    VIM={}
    tok.ok=function()return valid end
    Cmd.linked=function()return linked end
    Cmd.Face=none
    Cmd.bindClick=function()clicks+=1 return false end
    b.Position=vec(2,3,0)
    FH.True=function(pl,k)return pl==p and k==FH.RAG and rag end
    local function down()return {character=p.Character,target=p,id=2,map=map}end
    task.wait=function(dt)assert(dt>=.28 and dt<=.66) waits+=1 end
    local c=down()
    Cmd.capture(c,tok)
    Cmd.capture(c,tok)
    assert(waits==1 and clicks==2,"rerolled while down")
    choice=0.1
    Cmd.capture(down(),tok)
    assert(waits==1 and clicks==3)
    choice=.75
    for _,why in ipairs({"moved","stood","cancel","epoch","character"}) do
        local char=p.Character
        task.wait=function()
            if why=="moved" then b.Position=vec(8,3,0)
            elseif why=="stood" then rag=false
            elseif why=="cancel" then valid=false
            elseif why=="epoch" then FH.Flow.epoch+=1
            else p.Character=node() end
        end
        Cmd.capture(down(),tok)
        assert(clicks==3,why)
        valid,rag,b.Position,p.Character=true,true,vec(2,3,0),char
    end
    math=oldRand
    local q={readyAt=now+.22,mode="normal",cool={}}
    Cmd.beastRound=function()return q end
    Cmd.beastLive,Cmd.CanAct=yes,yes
    AH.Down,Ctl.On,Cmd.Cleanup=none,none,none
    local seen,hits=false,0
    Cmd.beastPick=function()return seen and p or nil end
    Cmd.lookout=function()error("patrol cooldown")end
    Cmd.Hit=function(target)assert(target==p) hits+=1 end
    Cmd.beastStep()
    assert(hits==0)
    seen=true
    Cmd.beastStep()
    assert(hits==1,"visible player ignored during patrol timeout")
    print("VAULT",count,"SWING",8,"ROPE",instant,1000-instant,"CANCEL",5,"SIGHT",hits)
end
hunt()
