-- Physics clamps the avatar at the far wall. The trigger only fires on
-- entry, never while standing in it. Escaped may replicate before movement.
local function checkGate()
    local p=node({UserId=22,Parent=Players})
    -- INSERT VECTORS
    local now=100
    os={clock=function()return now end}
    local map=node({Parent=Workspace})
    local door=node({Parent=map})
    GetCurrentMap=function()return map end
    RootNow=function()return a end
    GetHumanoid=function()return hum end
    FH.AmBeast,Ctl.On,Fly.Active,FH.ExitPanelAhead=none,none,false,none
    FH.ReleaseMotion=none
    FH.ApproachClear=yes
    local done,lag,wrong,total=0,0,0,0
    local function trial(dt,wall,need,early,axis,interrupt)
        local right=vec(axis.Z,0,-axis.X)
        local tr={Position=axis*(-7)}
        local state={door=door,stand=tr,center=vec(0,0,0),area={Position=vec(0,0,0),Size=vec(8,4,8),
            CFrame={RightVector=right,LookVector=axis,UpVector=vec(0,1,0)}}}
        FH.ExitLanes={[door]={[tr]={offset=1.4,across=right}}}
        local t,x,entries,first,aim,armed,backs=now,-7,0,nil,nil,true,0
        local arrived,cut=false,false
        a.Position=axis*x+right*1.4
        FH.True=function(_,flag)return (early and flag==FH.ESC) or (cut and flag==FH.CAP) end
        FH.BackInLobby=function()return arrived end
        FH.Move=function(_,_,point)
            if arrived or cut or math.abs(point:Dot(right)-1.4)>0.01 then wrong+=1 end
            local nextAim=point:Dot(axis)
            if nextAim<x and (not aim or aim>=x) then backs+=1 end
            aim=nextAim
            return true
        end
        task.wait=function()
            now+=dt
            assert(now-t<22.5)
            x=math.min(wall,x+math.clamp((aim or x)-x,-16*dt,16*dt))
            if x<=-5 then armed=true end
            if armed and x>=-2 then
                entries+=1
                armed,first=false,now
            end
            cut=interrupt and backs>0
            arrived=entries>=need and now-first>=(need==1 and 0.90 or 0.12)
            a.Position=axis*(arrived and 130 or x)+right*1.4
        end
        local ok=FH.ExitTraverse(55,state,none)
        assert(not FH.ExitTraversal)
        if interrupt then return cut and not ok end
        if need==99 then return not ok and not state.resume and backs==2 and now-t<12 end
        return ok and backs==need-1 and entries==need
    end
    local cut,bounded=0,0
    for _,dt in ipairs({0.03,0.05,0.1,0.16}) do
        for _,axis in ipairs({vec(1,0,0),vec(0,0,-1)}) do
            for _,wall in ipairs({-0.5,3,17}) do
                if trial(dt,wall,1,true,axis) then lag+=1 end
                for _,early in ipairs({true,false}) do
                    for _,need in ipairs({2,3}) do
                        total+=1
                        if trial(dt,wall,need,early,axis) then done+=1 end
                    end
                end
            end
            if trial(dt,3,99,true,axis) then bounded+=1 end
            if trial(dt,3,99,true,axis,true) then cut+=1 end
        end
    end
    print("REARM",done,total,lag,cut,bounded,wrong)
end
checkGate()
