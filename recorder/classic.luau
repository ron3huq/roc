-- Appended inside the client scope by build_classic.py. Local files only.
;(function()
local R={
    build="__BUILD__",limit=2*1024*1024,slots=96,period=300,serial=0,rounds=0,
    buf={},pending=0,bytes=0,errors=0,dropped=0,paused=false,seq=0,saveAt=0,
    ids=setmetatable({},{__mode="k"}),nextId=0,phase="intermission",
    status="starting",mode="auto",tracks={},lastSeen={},
}
DG.recorder=R
local function round(x) return DG.Round(x,2) end
local function vec(x) return DG.Vec(x) end
local function time() return os.clock() end
local function weak() return setmetatable({},{__mode="k"}) end
local function encode(x) return HttpService:JSONEncode(x) end
local function put(path,data,append)
    local ok,result=pcall(append and appendfile or writefile,R.dir..path,data)
    return ok and result~=false
end
-- Two tiny alternating index files recover rotation after a partial write.
function R.restore()
    R.serial=0
    for _,file in ipairs({"index0.json","index1.json"}) do
        local ok,entry=pcall(function() return HttpService:JSONDecode(readfile(R.dir..file)) end)
        if ok and type(entry)=="table" and entry.build==R.build and type(entry.serial)=="number"
            and entry.serial>R.serial and entry.serial%1==0 then R.serial=entry.serial end
    end
end
function R.save()
    local bytes=encode({serial=R.serial,build=R.build,session=R.session,source=R.mode})
    R.saveError=not put("index"..(R.serial%2)..".json",bytes)
    return not R.saveError
end
function R.flush()
    if R.pending==0 then return true end
    if not R.storage or not R.path or R.writing then return false end
    R.writing=true
    local n,size=#R.buf,R.pending
    local block=table.concat(R.buf)
    local append=R.bytes>0 and R.append
    local payload=R.append and block or (R.copy or "")..block
    local ok=put(R.path,payload,append)
    R.writing=false
    if not ok then
        R.diskError=true
        R.retry=time()+4
        return false
    end
    R.diskError=nil
    if not R.append then R.copy=payload end
    R.bytes+=size
    local tail={}
    for i=n+1,#R.buf do tail[#tail+1]=R.buf[i] end
    R.buf,R.pending,R.saveAt=tail,R.pending-size,time()
    return true
end
function R.raw(row)
    local success,line=pcall(encode,row)
    if not success or #line>65536 or R.pending+#line+1>131072 or R.pending+R.bytes+#line+1>R.limit then
        R.dropped+=1
        return false
    end
    R.buf[#R.buf+1]=line.."\n"
    R.pending+=#line+1
    return true
end
function R.split(reason)
    if R.writing or not R.storage or not R.flush() then return false end
    R.serial+=1
    if not R.save() then R.serial-=1 R.cut=true return false end
    R.path=("part_%03d.jsonl"):format((R.serial-1)%R.slots+1)
    R.bytes,R.copy,R.opened,R.shapes,R.landmarks=0,"",time(),weak(),nil
    R.surveyAt,R.landmarkAt,R.shapeCount,R.voteAt,R.voteKey=0,0,0,0,nil
    return R.raw({k="header",schema=1,build=R.build,t=round(R.opened),utc=os.time(),serial=R.serial,
        session=R.session,reason=reason,map=R.map and R.map.Name,source=R.mode,round=R.rounds,
        mode=R.mode,dropped=R.dropped,errors=R.errors,units="stud",axes="xyz"})
end
function R.log(k,data)
    if not R.storage or not R.path or R.paused or R.closed or R.switching then return false end
    R.seq+=1
    return R.raw({k=k,n=R.seq,t=round(time()),d=data})
end
function R.id(player)
    if not player then return nil end
    if player==LocalPlayer then return "me" end
    if not R.ids[player] then R.nextId+=1 R.ids[player]="P"..R.nextId end
    return R.ids[player]
end
local function stat(p,names)
    local v=FH.Stat(p,names)
    return v and v.Value
end
-- The server can have a running round while any subset of its players are
-- at the voting board. A player's role and physical zone are independent.
function R.zone(root)
    if not root then return "unknown" end
    if not R.live then return "lobby" end
    return FH.InLobby(root.Position) and "lobby" or "map"
end
function R.phaseFor(beast,active)
    if R.beast or beast then return "beast" end
    if not R.live then return "intermission" end
    if R.missing then return "transition" end
    if active then return "playing" end
    local root=RootNow()
    if R.zone(root)~="lobby" then return "transition" end
    if R.escaped then return "escaped" end
    local hp=stat(LocalPlayer,FH.HP)
    if type(hp)~="number" then return "transition" end
    if R.played then return hp<=0 and "eliminated" or "transition" end
    return "waiting"
end
function R.setPhase(phase)
    if R.phase==phase then return end
    R.phase=phase
    R.waitReason,R.waitSince,R.waitNote,R.stuckAt=nil,nil,nil,nil
    R.still=weak()
    R.frameAt,R.traceAt,R.peersAt,R.surveyAt=0,0,0,0
    R.log("phase",{phase=phase,mode=R.mode,round=R.rounds})
end
function R.lobbyMotion(now,s)
    local state=Follow.Lobby
    local current=state and state.token==Follow.Token
    local root=RootNow()
    local moving=(s.v or 0)>1.35
    local activity=moving and "walk" or "idle"
    local target
    if current and state.buddy and state.buddy.root and state.buddy.root.Parent then
        local pos=state.buddy.root.Position
        if root and (pos-root.Position).Magnitude<12 then target=vec(pos) end
    end
    local pads=Follow.LobbyPadCache
    if pads and now-pads.at<3 and root then
        for _,pad in ipairs(pads.pads) do
            if pad.part.Parent and (root.Position-pad.part.Position).Magnitude<5 then
                activity="at-vote-pad"
                break
            end
        end
    end
    if s.manual then activity="manual"
    elseif s.jumpFlight then activity="jump"
    elseif current and state.waitPoint and not state.backedOff and moving then activity="backing-off" end
    return {activity=activity,voted=current and state.voted~=nil or nil,nearBuddy=target,
        waitPoint=current and vec(state.waitPoint) or nil}
end

-- Sample replicated motion separately from the heavier stats and navigation
-- snapshots. Neither MoveDirection nor key presses replicate reliably.
function R.trace(p,now)
    local id=R.id(p)
    local ch=p.Character
    local r=ch and ch:FindFirstChild("HumanoidRootPart")
    local h=ch and ch:FindFirstChildOfClass("Humanoid")
    local old=R.tracks[id]
    if not r or not h then
        if old then R.log("gap",{who=id,reason="unstreamed"}) R.tracks[id]=nil end
        return
    end
    local pos,v,face=r.Position,r.AssemblyLinearVelocity,r.CFrame.LookVector
    local state=h:GetState().Name
    local air=state=="Jumping" or state=="Freefall" or h.FloorMaterial==Enum.Material.Air
    local role=FH.True(p,FH.BEASTN) and "beast" or FH.True(p,FH.ESC) and "escaped" or
        ((tonumber(stat(p,FH.HP)) or 0)>0 and "survivor" or "inactive")
    local zone=R.zone(r)
    if old and old.zone~=zone then
        R.log("zone",{who=id,zone=zone,from=old.zone})
        old=nil
    end
    local dt=old and now-old.t or 0
    local delta=old and pos-old.p
    local kind
    if not old or ch~=old.ch or dt>0.8 or dt<=0 or delta.Magnitude>math.max(14,dt*75) then
        kind=old and "discontinuity" or "start"
        old=nil
    end
    local dir=old and Flat(delta) or Flat(v)
    local speed=dir.Magnitude/(old and dt or 1)
    local moving=speed>(old and old.moving and 1.35 or 2.8)
    local heading=moving and dir.Unit or nil
    local turn=old and heading and old.heading and math.deg(math.acos(math.clamp(heading:Dot(old.heading),-1,1)))
    if old then
        if old.air~=air then kind=air and (v.Y>3 and "takeoff" or "drop") or "land"
        elseif moving~=old.moving then kind=moving and "move" or "stop"
        elseif turn and turn>=53 and now-old.angled>0.24 then kind=turn>135 and "reverse" or "turn"
        elseif role~=old.role then kind="role" end
    end
    if kind then
        if p==LocalPlayer and (kind=="reverse" or kind=="stop" or kind=="takeoff") then
            R.frameAt=0
            if kind=="reverse" then R.surveyAt=0 end
        end
        R.log("motion",{who=id,act=kind,role=role,zone=zone,p=vec(pos),speed=round(speed),angle=turn and round(turn),
            state=state,dt=round(dt),v=vec(v)})
    end
    if air or kind or speed>20 then R.fastUntil=now+0.45 end
    R.tracks[id]={zone=zone,t=now,p=pos,ch=ch,air=air,heading=heading,moving=moving,role=role,
        angled=turn and turn>=53 and kind and now or old and old.angled or 0}
    -- position, velocity and facing are three independent world-space vectors.
    return {id,role,round(pos.X),round(pos.Y),round(pos.Z),round(v.X),round(v.Y),round(v.Z),
        round(face.X),round(face.Y),round(face.Z),state,round(speed),air and 1 or 0,kind or "",zone}
end
function R.traceAll(now)
    local rows,present={},{}
    for _,p in ipairs(Players:GetPlayers()) do
        present[R.id(p)]=true
        local ok,row=pcall(R.trace,p,now)
        if ok and row then rows[#rows+1]=row elseif not ok then R.errors+=1 end
    end
    for id in pairs(R.tracks) do if not present[id] then R.tracks[id]=nil end end
    if #rows>0 then R.log("tracks",rows) end
end
local function playerState(p)
    local ch=p.Character
    local root=ch and ch:FindFirstChild("HumanoidRootPart")
    local h=ch and ch:FindFirstChildOfClass("Humanoid")
    local hp=stat(p,FH.HP)
    local role=FH.True(p,FH.BEASTN) and "beast" or (FH.True(p,FH.ESC) and "escaped"
        or (type(hp)=="number" and hp>0 and "survivor" or "inactive"))
    local s={id=R.id(p),zone=R.zone(root),role=role,hp=round(hp),pod=FH.True(p,FH.CAP) or nil,
        down=FH.True(p,FH.RAG) or nil,typing=FH.True(p,FH.HACK_TYPING) or nil,
        e=FH.True(p,FH.HACK_INPUT) or nil}
    local target=stat(p,FH.HACK_EVENT)
    if typeof(target)=="Instance" then
        local part=target:IsA("BasePart") and target or target.Parent
        if part and part:IsA("BasePart") then s.contact=vec(part.Position) end
    end
    if s.e or s.typing or s.contact then s.bar=DG.Round(stat(p,FH.HACK_PROGRESS),4) end
    if root then s.p,s.v,s.look=vec(root.Position),vec(root.AssemblyLinearVelocity),vec(root.CFrame.LookVector) end
    if h then
        s.state,s.jump,s.move=h:GetState().Name,h.Jump or nil,p==LocalPlayer and vec(h.MoveDirection) or nil
        s.floor,s.speed=h.FloorMaterial.Name,round(h.WalkSpeed)
    end
    local prev=R.lastSeen[s.id]
    if prev then
        for _,key in ipairs({"role","pod","down","typing","e","jump"}) do
            if prev[key]~=s[key] then R.log("change",{who=s.id,field=key,value=s[key] or false}) end
        end
    end
    R.lastSeen[s.id]=s
    return s
end
function R.frame(now)
    local s=DG.Snapshot(now) or {}
    s.reason=s.p and DG.Classify(s) or "no-character"
    local ch,q=Cmd.chase,Cmd.round
    local me=playerState(LocalPlayer)
    local m=FH.Motion and FH.Motion.token
    local c=FH.ContactApproach
    if c and c.untilAt>=now then
        s.contact={kind=c.kind,goal=vec(c.goal),at=vec(c.trig.Position),selected=FH.SelectedTrigger(c.trig)}
        if c.kind=="computer" and c.model and c.model.Parent then
            local taken={}
            for _,seat in ipairs(FH.CompTriggers(c.model)) do
                if FH.ComputerSlotTaken(c.model,seat) then taken[#taken+1]=vec(seat.Position) end
            end
            s.contact.occupied=#taken>0 and taken or nil
            s.contact.confirmed=s.working==true
        end
    end
    local mode=R.mode=="manual" and "manual" or me.role=="beast" and "beast" or (Follow.Target and "follow" or Follow.AutoFarm and "farm" or "manual")
    if R.mode=="auto" and Follow.Target and Follow.Farming then mode="temporary-farm" end
    if me.zone=="lobby" then mode="lobby" end
    s.source=R.mode
    s.direction=me.move
    local probe=FH.TraversalProbe
    if probe and now-probe.at<.2 then
        s.lane={safe=probe.safe,kind=probe.kind,lift=round(probe.sill),dir=vec(probe.dir),reach=round(probe.reach)}
    end
    local portal=Follow.lastPass
    if portal and now-portal.at<4 and portal.epoch==FH.Flow.epoch then
        s.afterDoor=round(now-portal.at)
    end
    local motion=FH.Motion
    local jump=FH.JumpFlight
    s.airAim=jump and vec(jump.vaultAim)
    s.airDir=jump and vec(jump.commitDir)
    s.replan=motion and motion.replanToken~=nil or nil
    s.pace=motion and motion.pace and round(motion.pace.scale)
    s.door=Follow.DoorTraversal and vec(Follow.DoorTraversal.aim)
    local camera=Workspace.CurrentCamera
    s.camera=camera and vec(camera.CFrame.LookVector)
    local h=GetHumanoid()
    s.manualJump=h and h.Jump or nil
    s.controllerOn=(Follow.AutoFarm or Follow.Target~=nil or Cmd.ActiveId~=nil or AR.BusyFlag or AH.BusyFlag) and true or false
    local hunt
    if me.role=="beast" then
        local target=ch and ch.target or (q and q.mode=="free" and q.friend)
        local root=target and target.Character and target.Character:FindFirstChild("HumanoidRootPart")
        hunt={patrol=q and vec(q.patrolPoint),seen=ch and ch.seen,last=ch and vec(ch.lastPoint),corner=ch and vec(ch.corner),phase=R.mode=="manual" and "manual" or ch and ch.phase or (q and q.asker and "asking" or q and q.mode=="free" and "watch" or "search"),
            target=R.id(target),auto=ch and ch.auto~=nil,goal=ch and ch.capture and "pod" or nil,
            dist=root and RootNow() and round((root.Position-RootNow().Position).Magnitude),
            perk=tostring(currentPowerValue),runnerLeft=type(m)=="table" and m.runnerUntil and round(math.max(0,m.runnerUntil-now)),
            cooldown=round(math.max(0,(Cmd.runnerAt or 0)-now)),pod=ch and ch.pod and vec(ch.pod.Position)}
    end
    local people={}
    if now>=(R.peersAt or 0) then
        R.peersAt=now+(R.live and 0.68 or 3)
        local present={me=true}
        for _,p in ipairs(Players:GetPlayers()) do
            if p~=LocalPlayer then
                present[R.id(p)]=true
                local ok,other=pcall(playerState,p)
                if ok then people[#people+1]=other else R.errors+=1 end
            end
        end
        for id in pairs(R.lastSeen) do
            if not present[id] then R.lastSeen[id]=nil R.log("left",{id=id}) end
        end
    end
    if (s.motionActive and (s.aimDist or 0)>1.5 or (s.moveDir or 0)>.3) and (s.v or 0)<0.65 and not s.working then
        R.stuckAt=R.stuckAt or now
        if now-R.stuckAt>0.42 and now>=(R.stallAt or 0) then
            R.stallAt=now+2
            local rays
            local root,h=RootNow(),GetHumanoid()
            if root and h then
                local probe=DG.Probe(h,root,FH.Motion.aim)
                for _,row in ipairs(probe.rays) do
                    for _,ray in pairs(row) do if type(ray)=="table" then ray.part=nil end end
                end
                for _,k in ipairs({"ground","ceiling","toAim"}) do if probe[k] then probe[k].part=nil end end
                rays=probe
            end
            R.log("stall",{duration=round(now-R.stuckAt),reason=s.reason,p=s.p,goal=s.aim,mode=mode,rays=rays})
            R.surveyAt=0
        end
    else R.stuckAt=nil end
    R.log("frame",{mode=mode,phase=R.phase,lobby=me.zone=="lobby" and R.lobbyMotion(now,s) or nil,
        planned=R.mode,me=me,nav=s,hunt=hunt,
        following=R.id(Follow.Target),others=#people>0 and people or nil})
end
function R.survey(now)
    local root,map=RootNow(),R.map
    if not root then return end
    if now>=(R.voteAt or 0) then
        R.voteAt=now+3
        local objects=Workspace:FindFirstChild("LobbyInteractiveObjects")
        local board=objects and objects:FindFirstChild("MapVotingBoard")
        local pads={}
        if board then
            for _,box in ipairs(board:GetChildren()) do
                if box:IsA("BasePart") and box.Name:match("^VoteBox") then
                    pads[#pads+1]={kind="vote",p=vec(box.Position)}
                end
            end
        end
        local key=encode(pads)
        if key~=R.voteKey and R.log("lobbyPads",pads) then R.voteKey=key end
    end
    if R.live and map and map.Parent and now>=R.landmarkAt then
        R.landmarkAt=now+3
        local landmarks={}
        for _,comp in ipairs(Computers) do
            if comp.Parent and comp:IsDescendantOf(map) then
                local slots={}
                for _,tr in ipairs(FH.CompTriggers(comp)) do slots[#slots+1]=vec(tr.Position) end
                landmarks[#landmarks+1]={kind="pc",slots=slots,done=FH.Done(comp)}
            end
        end
        for _,tr in ipairs(AR.PodTriggers) do
            if tr.Parent and tr:IsDescendantOf(map) then
                landmarks[#landmarks+1]={kind="pod",p=vec(tr.Position),free=Cmd.freePod(tr,map)}
            end
        end
        for _,door in ipairs(ExitDoors) do
            if door.Parent and door:IsDescendantOf(map) then
                local pos=FH.ExitArea(door)
                local levers={}
                for _,tr in ipairs(FH.Triggers(door)) do levers[#levers+1]=vec(tr.Position) end
                landmarks[#landmarks+1]={kind="exit",p=vec(pos),open=FH.ExitOpened and FH.ExitOpened[door]==map or nil,levers=levers}
            end
        end
        for _,b in ipairs(FH.VentBoxes()) do
            landmarks[#landmarks+1]={kind="vent",p=vec(b.pos),sz=vec(b.half*2),look=vec(b.cf.LookVector)}
        end
        for _,door in ipairs(Doors) do
            if door.Parent and door:IsDescendantOf(map) then
                local center,size=FH.DoorBounds(door)
                if center then landmarks[#landmarks+1]={kind="door",p=vec(center),sz=vec(size)} end
            end
        end
        local key=encode(landmarks)
        if key~=R.landmarks and R.log("landmarks",landmarks) then R.landmarks=key end
    end
    if now<R.surveyAt or not OverlapParams then return end
    -- Stagger spatial queries between all visible characters. A remote
    -- runner gets the same geometry pass as the local controller.
    R.surveyAt=now+(R.live and 0.55 or 1.2)
    local list=Players:GetPlayers()
    -- Alternate the local route with each other streamed character.
    R.localPass=not R.localPass
    if not R.localPass then R.spatial=((R.spatial or 0)%math.max(1,#list))+1 end
    local who=R.localPass and LocalPlayer or list[R.spatial]
    local focus=who and who.Character and who.Character:FindFirstChild("HumanoidRootPart") or root
    local params=OverlapParams.new()
    params.FilterType=Enum.RaycastFilterType.Include
    local zone=R.zone(focus)
    if zone=="lobby" then
        local objects={}
        for _,name in ipairs({"Lobby","LobbyInteractiveObjects"}) do
            local group=Workspace:FindFirstChild(name)
            if group then objects[#objects+1]=group end
        end
        if #objects==0 then return end
        params.FilterDescendantsInstances=objects
    elseif map and map.Parent then params.FilterDescendantsInstances={map}
    else return end
    params.MaxParts=128
    local batch={}
    for _,p in ipairs(Workspace:GetPartBoundsInRadius(focus.Position,19,params)) do
        local prev=R.shapes[p]
        if not p.CanCollide or p.Size.Magnitude<1.4 then
            if prev then
                batch[#batch+1]={id=prev.id,removed=true}
                R.shapes[p]=nil
            end
            continue
        end
        if prev and prev.cf==p.CFrame and prev.sz==p.Size then continue end
        if R.shapeCount>=2200 and not prev then continue end
        if not prev then R.shapeCount+=1 end
        local id=prev and prev.id or R.shapeCount
        R.shapes[p]={cf=p.CFrame,sz=p.Size,id=id}
        batch[#batch+1]={id=id,zone=zone,p=vec(p.Position),sz=vec(p.Size),look=vec(p.CFrame.LookVector),up=vec(p.CFrame.UpVector),
            kind=p.Anchored and p.AssemblyLinearVelocity.Magnitude>2 and "belt" or FH.DoorOf(p) and "door" or FH.StairLike(p) and "stair" or "solid",
            v=p.AssemblyLinearVelocity.Magnitude>0.1 and vec(p.AssemblyLinearVelocity) or nil}
        if #batch>=40 then break end
    end
    if #batch>0 then R.log("geometry",batch) end
end

-- Start a separate ring per build and source. A failed flush must never
-- move the pending tail into a different recording.
function R.open(mode)
    local folder="ROC_Classic"..R.build:gsub("%.","").."_"..mode
    if type(makefolder)=="function" then pcall(makefolder,folder) end
    local dir=folder.."/"
    local valid=pcall(function()
        writefile(dir.."check.txt","ROC")
        assert(readfile(dir.."check.txt")=="ROC")
    end)
    if not valid then R.status="cannot open "..folder return false end
    if not R.flush() then return false end
    local previous=table.clone(R)
    R.buf={}
    if R.live==nil then
        R.map,R.live=GetCurrentMap(),FH.MatchOn()
        if R.live then R.rounds=1 end
    end
    R.mode,R.dir,R.storage,R.path=mode,dir,true,nil
    local ok,probe=pcall(function()
        return type(appendfile)=="function" and put("check.txt","1",true) and readfile(dir.."check.txt")=="ROC1"
    end)
    R.append=ok and probe or false
    R.limit=R.append and 2097152 or 524288
    R.restore()
    R.lastSeen,R.tracks,R.stuckAt,R.frameAt,R.traceAt,R.peersAt={},{},nil,0,0,0
    R.retry,R.cut,R.mark,R.paused=nil,nil,nil,false
    DG.Events={}
    R.lastDir,R.nextSample,R.marked=nil,nil,nil
    R.cursor=FH.Flow.cursor
    R.session=tostring(os.time()).."-"..tostring(math.random(10000,99999))
    local success,ready=pcall(function() return R.split("start") and R.flush() end)
    if success and ready then return true end
    table.clear(R)
    for k,v in pairs(previous) do R[k]=v end
    R.status="cannot save "..folder
    return false
end
function R.switch(mode)
    if mode==R.mode and R.path and not R.failure then return true end
    if not R.open(mode) then return false end
    if mode=="manual" then
        -- Leave ordinary Roblox movement to the player. Do not re-enable
        -- any features until the separate Auto button is pressed.
        R.wasChat=CB.Active
        if CB.Active then CB.Stop() end
        if TR.Active then TR.Stop() end
        if AH.Panic then AH.PanicToggle() end
        Follow.Stop()
        Follow.AutoAll(false)
        FH.CancelMotion()
    else
        Follow.AutoAll(true)
        if R.wasChat and not CB.Active then CB.Toggle() end
    end
    return true
end
if type(writefile)~="function" or type(readfile)~="function" then
    R.status="need readfile + writefile"
elseif not pcall(R.open,"auto") then R.status="check storage" end

local gui=New("ScreenGui",nil,{Name="ROC_Recorder",ResetOnSpawn=false,DisplayOrder=500})
SafeParent(gui)
local panel=New("Frame",gui,{Size=UDim2.fromOffset(284,123),Position=UDim2.new(1,-300,0,88),
    BackgroundColor3=Color3.fromRGB(18,23,34),BorderSizePixel=0,Active=true})
local function curve(obj) New("UICorner",obj,{CornerRadius=UDim.new(0,8)}) end
curve(panel)
local function label(x,y,w,h,txt,click)
    local obj=New(click and "TextButton" or "TextLabel",panel,{Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),
        Text=txt,Font=Enum.Font.GothamMedium,TextSize=11,TextColor3=Theme.Text,BackgroundTransparency=click and 0 or 1,
        BackgroundColor3=Color3.fromRGB(39,49,70),BorderSizePixel=0,TextXAlignment=click and Enum.TextXAlignment.Center or Enum.TextXAlignment.Left})
    if click then curve(obj) TrackConnection(obj.Activated:Connect(click)) end
    return obj
end
local header=label(12,2,235,26,"ROC   /   MOTION")
header.Active=true
local info=label(12,30,264,20,"")
local detail=label(12,52,264,20,"")
local pause=label(9,84,52,29,"Pause",function() R.pauseRequest=true end)
local mark=label(65,84,45,29,"Mark",function() R.mark=true end)
local cut=label(114,84,45,29,"Split",function() R.cut=true end)
local auto=label(163,84,48,29,"Auto",function() R.request="auto" end)
local manual=label(215,84,60,29,"Manual",function() R.request="manual" end)
local fold
fold=label(249,4,26,22,"-",function()
    R.small=not R.small
    fold.Text=R.small and "+" or "-"
    panel.Size=UDim2.fromOffset(284,R.small and 30 or 123)
    for _,v in ipairs({info,detail,pause,mark,cut,auto,manual}) do v.Visible=not R.small end
end)
local drag,start,at
TrackConnection(header.InputBegan:Connect(function(i)
    if i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseButton1 then
        drag,start,at=i,i.Position,panel.AbsolutePosition
    end
end))
TrackConnection(UserInputService.InputEnded:Connect(function(i) if drag==i then drag=nil end end))
TrackConnection(UserInputService.InputChanged:Connect(function(i)
    if drag and (i==drag or drag.UserInputType==Enum.UserInputType.MouseButton1 and i.UserInputType==Enum.UserInputType.MouseMovement) then
        local p=at+(i.Position-start)
        panel.Position=UDim2.fromOffset(math.clamp(p.X,0,math.max(0,gui.AbsoluteSize.X-284)),math.clamp(p.Y,0,math.max(0,gui.AbsoluteSize.Y-123)))
    end
end))
function R.display()
    local bad=not R.storage or R.diskError or R.saveError or R.failure
    header.Text="Classic "..R.build.."   /   "..(bad and "ERR" or R.paused and "PAUSED" or "REC").."   "..R.mode
    info.Text=R.storage and ((R.path or "retry").."  "..math.floor((R.bytes+R.pending)/1024).." KB  "..R.phase) or R.status
    detail.Text=bad and (R.failure or (R.storage and "retrying write" or R.status))
        or ("lost "..R.dropped.."   errors "..R.errors.."   "..(R.marked or ""))
    pause.Text=R.paused and "Start" or "Pause"
    auto.TextColor3=R.mode=="auto" and GREEN or Theme.Text
    manual.TextColor3=R.mode=="manual" and GREEN or Theme.Text
end
-- No arbitrary key values, messages, player names or chat content.
local keys={W=true,A=true,S=true,D=true,Space=true,LeftShift=true,RightShift=true,E=true,Q=true}
local function control(input,down,handled)
    if R.paused or R.closed or UserInputService:GetFocusedTextBox() then return end
    local name=input.KeyCode.Name
    if input.UserInputType==Enum.UserInputType.MouseButton1 then name="click"
    elseif not keys[name] then return end
    if handled then return end
    R.log("control",{act=name,down=down,source=R.mode})
end
TrackConnection(UserInputService.InputBegan:Connect(function(i,used) control(i,true,used) end))
TrackConnection(UserInputService.InputEnded:Connect(function(i,used) control(i,false,used) end))
-- Local high-rate samples are buffered on Heartbeat. No JSON, file I/O
-- or spatial queries here. Preserve even one-frame zero inputs at high FPS.
R.samples={}
function R.sample(dt)
    if not R.path or R.closed or R.paused or R.switching or R.diskError or unloaded then return end
    local h,root=GetHumanoid(),RootNow()
    if not h or not root then R.lastDir=nil return end
    local now=time()
    local d=h.MoveDirection
    local prev=R.lastDir
    local zero=d.Magnitude<.05
    local change=prev and (zero~=(prev.Magnitude<.05) or prev:Dot(d)<-.2)
    R.lastDir=d
    if not change and now<(R.nextSample or 0) then return end
    R.nextSample=now+(R.live and 1/30 or .12)
    if #R.samples>=64 then R.dropped+=1 return end
    local v,face=root.AssemblyLinearVelocity,root.CFrame.LookVector
    local delta=FH.Motion.aim and Flat(FH.Motion.aim-root.Position)
    local desired=delta and delta.Magnitude>.05 and delta.Unit or Vector3.zero
    R.samples[#R.samples+1]={DG.Round(now,4),round(dt*1000),round(d.X),round(d.Z),
        round(v.X),round(v.Y),round(v.Z),round(face.X),round(face.Z),round(desired.X),round(desired.Z),
        h.FloorMaterial==Enum.Material.Air and 1 or 0,change and 1 or 0}
end
TrackConnection(RunService.Heartbeat:Connect(R.sample))
function R.drain()
    if #R.samples>0 then
        local samples=R.samples
        R.samples={}
        R.log("cadence",samples)
    end
end
function R.tick(now)
    if #R.samples>=10 or R.request or R.cut or R.mark or R.pauseRequest then R.drain() end
    if R.request then
        local nextMode=R.request
        R.switching=true
        local ok,done=pcall(R.switch,nextMode)
        R.switching=false
        if ok and done then R.request,R.failure=nil,nil
        else R.failure="switch failed  "..nextMode R.request=nil R.errors+=1 end
    end
    if not R.storage then return end
    if R.pauseRequest then
        R.pauseRequest=nil
        if R.paused then R.paused,R.cut=false,true R.tracks={} R.lastDir=nil R.cursor=FH.Flow.cursor
        else R.log("pause",{}) R.paused=true R.flush() end
    end
    if R.paused then
        DG.Events={}
        if R.pending>0 and now>=(R.retry or 0) then R.flush() end
        return
    end
    local marked=R.mark
    if marked then
        R.mark=nil
        R.marked="mark "..round(now)
        R.log("marker",{source=R.mode,p=RootNow() and vec(RootNow().Position)})
        R.frameAt,R.traceAt,R.surveyAt,R.fastUntil=0,0,0,now+3
    end
    if now>=(R.cycleAt or 0) then
        R.cycleAt=now+.25
        local map,on=GetCurrentMap(),FH.MatchOn()
        if on and not R.live then R.rounds+=1 end
        if R.map~=map or R.live~=on then
            -- First sample can run before the map has streamed. Preserve a
            -- clean header when later rounds use a different map or role.
            if R.cycled then R.drain() R.cut=true end
            R.map,R.live=map,on
            R.played,R.escaped=false,false
            R.log("round",{on=on,round=R.rounds,map=map and map.Name})
            R.surveyAt,R.landmarkAt,R.frameAt=0,0,0
        end
        R.cycled=true
        R.beast=FH.AmBeast()
        local playing=on and FH.ActiveSurvivor(LocalPlayer)
        if playing then R.played=true end
        R.escaped=FH.True(LocalPlayer,FH.ESC)
        R.setPhase(R.phaseFor(R.beast,playing))
    end
    if now<(R.retry or 0) then return end
    if R.diskError and not R.flush() then return end
    if not R.path or R.cut or now-R.opened>=R.period or R.bytes+R.pending>=R.limit-65536 then
        R.drain()
        if not R.split(R.cut and "split" or "rotate") then R.retry=now+4 return end
        R.cut=nil
    end
    local flow=FH.Flow
    if flow.cursor then
        local pos=R.cursor or 0
        for _=1,64 do
            if pos==flow.cursor then break end
            pos=pos%64+1
            local event=flow.events[pos]
            if event then R.log("flow",event) end
        end
        R.cursor=flow.cursor
    end
    local events=DG.Events
    DG.Events={}
    local dedup={}
    R.dropped+=math.max(0,#events-48)
    for i=math.max(1,#events-47),#events do
        local event=events[i]
        if type(event.v)~="string" or dedup[event.k]~=event.v then
            R.log("decision",event)
            dedup[event.k]=event.v
        end
    end
    if now>=(R.healthAt or 0) then
        R.log("health",{bytes=R.bytes,pending=R.pending,dropped=R.dropped,errors=R.errors,
            maxTickMs=round((R.maxTick or 0)*1000),maxIntervalMs=round((R.maxInterval or 0)*1000),
            players=#Players:GetPlayers(),round=R.rounds,mode=R.mode})
        R.healthAt,R.maxTick,R.maxInterval=now+10,0,0
    end
    if now>=(R.traceAt or 0) then
        local fast=now<(R.fastUntil or 0)
        R.traceAt=now+(R.live and (fast and 0.06 or 0.12) or (fast and 0.2 or 0.4))
        R.traceAll(now)
    end
    if now>=(R.frameAt or 0) then
        R.frameAt=now+(R.live and (R.beast and 0.13 or 0.18) or 0.55)
        if not pcall(R.frame,now) then R.errors+=1 R.log("error",{at="frame"}) end
        if not pcall(R.survey,now) then R.errors+=1 R.log("error",{at="geometry"}) end
    end
    if now>=(R.retry or 0) and (marked or R.pending>=32768 or now-R.saveAt>=4) then R.flush() end
end
function R.close()
    if R.closed then return end
    R.drain()
    R.log("unload",{dropped=R.dropped,errors=R.errors})
    R.closed=true
    R.flush()
    gui:Destroy()
end
task.spawn(function()
    while not unloaded and not R.closed do
        local now=time()
        if not pcall(R.tick,now) then R.errors+=1 R.log("error",{at="tick"}) end
        R.maxTick=math.max(R.maxTick or 0,time()-now)
        R.maxInterval=math.max(R.maxInterval or 0,now-(R.previous or now))
        R.previous=now
        if now>=(R.uiAt or 0) then R.uiAt=now+0.5 pcall(R.display) end
        task.wait(R.live and 0.045 or 0.1)
    end
end)
end)()
-- ROC recording end
