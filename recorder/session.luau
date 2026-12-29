
-- Appended to v5 by tests/package.py. Single controller and one set of input owners.
;(function()
local R={
    dir="ROC_Logs/",limit=2*1024*1024,slots=192,period=300,serial=0,step=0,rounds=0,
    buf={},pending=0,bytes=0,errors=0,dropped=0,paused=false,seq=0,saveAt=0,
    ids=setmetatable({},{__mode="k"}),nextId=0,recent={},nextHop=0,hopDelay=75,waitDelay=12,chain=0,still=setmetatable({},{__mode="k"}),phase="intermission",
    status="starting",mode="lobby",counts={},tracks={},lastSeen={},auto=true,hop=true,
}
DG.recorder=R
local function round(x) return DG.Round(x,2) end
local function vec(x) return DG.Vec(x) end
local function time() return os.clock() end
local function weak() return setmetatable({},{__mode="k"}) end
local function encode(x) return HttpService:JSONEncode(x) end
local function decode(x) return HttpService:JSONDecode(x) end
local function put(path,data,append)
    local ok,result=pcall(append and appendfile or writefile,R.dir..path,data)
    return ok and result~=false
end
local function read(path)
    local ok,text=pcall(readfile,R.dir..path)
    if ok and type(text)=="string" then
        local good,info=pcall(decode,text)
        if good and type(info)=="table" and info.schema==1 and type(info.rev)=="number"
            and type(info.serial)=="number" and type(info.rounds)=="number" and type(info.step)=="number"
            and type(info.recent)=="table" and type(info.cooldown or 0)=="number" then return info end
    end
end
function R.restore()
    local a,b=read("state0.json"),read("state1.json")
    local s=(a and (not b or a.rev>b.rev)) and a or b
    if not s then return end
    R.serial,R.rev,R.step,R.rounds=s.serial,s.rev,s.step%4,s.rounds
    R.recent=s.recent or {}
    R.nextHop=time()+math.clamp((s.cooldown or 0)-os.time(),0,300)
    R.cooldown=s.cooldown
    local transfer=s.transfer
    if type(transfer)=="table" and transfer.target==game.JobId and (tonumber(transfer.expires) or 0)>=os.time() then
        R.step=(tonumber(transfer.step) or R.step)%4
        R.chain=math.clamp(tonumber(transfer.chain) or 0,0,2)
        R.cooldown=os.time()+150
        R.nextHop=time()+150
    elseif s.match==game.JobId then
        R.restored=s
        R.chain=math.clamp(tonumber(s.chain) or 0,0,2)
    end
end
function R.save()
    if not R.storage then return false end
    local rev=(R.rev or 0)+1
    local data={schema=1,rev=rev,serial=R.serial,rounds=R.rounds,step=R.step,
        recent=R.recent,cooldown=R.cooldown,match=game.JobId,live=R.live or false,
        role=R.role,seconds=R.seconds,beast=R.beast,chain=R.chain,transfer=R.transfer,
        played=R.played,escaped=R.escaped,map=R.map and R.map.Name}
    if not put("state"..(rev%2)..".json",encode(data)) then
        R.saveError=true
        return false
    end
    R.rev,R.saveError=rev,nil
    return true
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
    return R.raw({k="header",schema=1,build="5.1",t=round(R.opened),utc=os.time(),serial=R.serial,
        session=R.session,reason=reason,map=R.map and R.map.Name,step=R.step,round=R.rounds,
        mode=R.mode,dropped=R.dropped,errors=R.errors,units="stud",axes="xyz"})
end
function R.log(k,data)
    if not R.storage or not R.path or R.paused or R.closed then return false end
    R.seq+=1
    return R.raw({k=k,n=R.seq,t=round(time()),d=data})
end
function R.id(player)
    if not player then return nil end
    if player==LocalPlayer then return "me" end
    if not R.ids[player] then R.nextId+=1 R.ids[player]="P"..R.nextId end
    return R.ids[player]
end
function R.action(k,p,pos,detail)
    if R.paused or not R.storage then return end
    R.counts[k]=(R.counts[k] or 0)+1
    R.log("action",{act=k,who=R.id(p),p=pos and vec(pos),result=detail})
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
            local busy=FH.OccupiedKeyboards(c.model)
            local taken={}
            for _,seat in ipairs(FH.CompTriggers(c.model)) do
                if busy[seat] then taken[#taken+1]=vec(seat.Position) end
            end
            s.contact.occupied=#taken>0 and taken or nil
            s.contact.confirmed=s.working==true
        end
    end
    local mode=me.role=="beast" and "beast" or (Follow.Target and "follow" or Follow.AutoFarm and "farm" or "manual")
    if me.zone=="lobby" then mode="lobby" end
    local hunt
    if mode=="beast" then
        local target=ch and ch.target or (q and q.mode=="free" and q.friend)
        local root=target and target.Character and target.Character:FindFirstChild("HumanoidRootPart")
        hunt={phase=ch and ch.phase or (q and q.asker and "asking" or q and q.mode=="free" and "watch" or "search"),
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
    if s.motionActive and (s.v or 0)<0.65 and (s.aimDist or 0)>1.5 and not s.working then
        R.stuckAt=R.stuckAt or now
        if now-R.stuckAt>0.75 and now>=(R.stallAt or 0) then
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
        for _,b in ipairs(FH.Belts()) do
            landmarks[#landmarks+1]={kind="belt",p=vec(b.p),dir=vec(b.dir),width=round(b.width*2),
                length=round(b.length*2),slope=round(b.slope)}
        end
        local key=encode(landmarks)
        if key~=R.landmarks and R.log("landmarks",landmarks) then R.landmarks=key end
    end
    if now<R.surveyAt or not OverlapParams then return end
    -- Stagger spatial queries between all visible characters. A remote
    -- runner gets the same geometry pass as the local controller.
    R.surveyAt=now+(R.live and 0.55 or 1.2)
    local list=Players:GetPlayers()
    R.spatial=((R.spatial or 0)%math.max(1,#list))+1
    local who=list[R.spatial]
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
            kind=HideState.belts[p] and "belt" or FH.DoorOf(p) and "door" or FH.StairLike(p) and "stair" or "solid",
            v=p.AssemblyLinearVelocity.Magnitude>0.1 and vec(p.AssemblyLinearVelocity) or nil}
        if #batch>=40 then break end
    end
    if #batch>0 then R.log("geometry",batch) end
end

-- A leg is paid for only by time in the requested controller. A Beast game,
-- a spectator game or a follow with no available teammate consumes no leg.
function R.plan(step) return step%4<2 and "farm" or "follow" end
function R.safe()
    if Ctl.On() or Fly.Active or Follow.Picking or Follow.RandomActive or Follow.AutoBeastActive then return false,"manual" end
    if Cmd.ActiveId or Follow.chatJob or FH.Prio() then return false,"command" end
    if Follow.InputOwner or Follow.Held or AR.Held or Follow.Rescuing or AH.BusyFlag or AR.BusyFlag
        or FH.ExitTraversal or FH.IsHacking(FH.Motion.token) or FH.True(LocalPlayer,FH.CAP)
        or FH.True(LocalPlayer,FH.RAG) then return false,"busy" end
    return true
end
function R.pick()
    local root=RootNow()
    if not root then return end
    local best,score
    for _,p in ipairs(Players:GetPlayers()) do
        if Cmd.beastEligible(p) and not FH.True(p,FH.RAG) then
            local r=p.Character:FindFirstChild("HumanoidRootPart")
            if r then
                local d=r.Position-root.Position
                local cost=d.Magnitude+math.abs(d.Y)*2
                if not score or cost<score then best,score=p,cost end
            end
        end
    end
    return best
end
function R.control(active)
    local plan=R.mode
    if not R.auto or R.paused then return end
    if Follow.Target and Follow.Target~=R.owned then return "other target" end
    if not Follow.AutoFarm and not Follow.Target and not (R.owned and R.owned.Parent~=Players) then return "off" end
    local safe,why=R.safe()
    if not safe then return why end
    if plan=="follow" and active and not R.beast then
        if R.owned and Follow.Target==R.owned and Cmd.beastEligible(R.owned) and not FH.True(R.owned,FH.RAG) then
            R.lostAt=nil
            return
        end
        if R.owned and R.owned.Parent==Players then
            R.lostAt=R.lostAt or time()
            if time()-R.lostAt<3 then return "target recovery" end
        end
        if FH.ExitOpen() then return "exit" end
        local pick=R.pick()
        if pick then
            Follow.Refresh()
            local i=table.find(Follow.List,pick)
            if i and Follow.Select(i) then
                R.owned,R.lostAt=pick,nil
                R.log("switch",{to="follow",who=R.id(pick)})
            end
            return
        end
    elseif plan=="follow" and R.live and not active and not R.beast then return "inactive" end
    if R.owned then
        if Follow.Target==R.owned then Follow.Stop(true) end
        R.owned,R.lostAt=nil,nil
        if not Follow.AutoFarm then Follow.StartAutoFarm(true) end
        R.log("switch",{to="farm",reason=plan=="follow" and "no peer" or plan})
    end
    if plan=="follow" then return "no peer" end
end
function R.finishRound(reason)
    if not R.live then return end
    local count=not R.beast and R.seconds>=5
    R.log("end",{reason=reason,mode=R.mode,seconds=round(R.seconds),counts=R.counts,counted=count})
    if count then R.step=(R.step+1)%4 end
    R.tracks={}
    R.played,R.escaped,R.chain=false,false,0
    R.setPhase("intermission")
    R.live,R.map,R.role,R.mode,R.seconds,R.beast,R.missing=false,nil,nil,"lobby",0,false,nil
    R.save()
    R.split("lobby")
end
function R.update(now,map,on,beast,active)
    local delta=math.clamp(now-(R.tickAt or now),0,1.5)
    R.tickAt=now
    if R.live and map and on and map~=R.map then R.finishRound("map changed") end
    if not on or not map then
        R.missing=R.missing or now
        if R.live then R.setPhase("transition") end
        if now-R.missing>=5 then
            R.finishRound("round ended")
            R.restored=nil
            R.control(false)
        end
        return
    end
    R.missing=nil
    if not R.live then
        local resume=R.restored
        R.restored=nil
        R.live,R.map,R.beast,R.seconds,R.counts=true,map,false,0,{}
        R.played,R.escaped=false,false
        if resume and resume.live and (not resume.map or resume.map==map.Name) then
            R.played,R.escaped=resume.played or (resume.seconds or 0)>0,resume.escaped
            R.seconds,R.beast=resume.seconds or 0,resume.beast
        else R.rounds+=1 end
        R.mode=(beast or R.beast) and "beast" or R.plan(R.step)
        R.traceAt,R.peersAt,R.frameAt=0,0,0
        R.split("round")
        R.log("start",{map=map.Name,mode=R.mode,round=R.rounds,step=R.step})
        delta=0
    end
    if beast then R.beast,R.mode=true,"beast" end
    if active or beast then R.played,R.chain=true,0 end
    if FH.True(LocalPlayer,FH.ESC) then R.escaped=true end
    R.setPhase(R.phaseFor(beast,active))
    R.role=R.beast and "beast" or active and "survivor" or "inactive"
    if R.auto and not R.paused and (R.beast and beast or active and
        ((R.mode=="farm" and Follow.AutoFarm) or
        (R.mode=="follow" and R.owned and Follow.Target==R.owned and Cmd.beastEligible(R.owned)))) then
        R.seconds+=delta
    end
    local defer=R.control(active)
    if defer~=R.defer then
        R.defer=defer
        R.log("controller",{wait=defer or "ready"})
    end
end

-- No source downloads. Hop only when the same local recording build can
-- be queued, the reason still holds and the last checkpoint is durable.
local teleport=game:GetService("TeleportService")
function R.choose(list,current,recent)
    local best,score
    for _,s in ipairs(list) do
        local id,n,cap=s.id,s.playing,s.maxPlayers
        if type(id)=="string" and #id>=8 and id:match("^[%w%-]+$") and id~=current
            and not table.find(recent,id) and type(n)=="number" and type(cap)=="number" and n>=3 and n<cap then
            local cost=math.abs(cap-n-2)*12+math.clamp(tonumber(s.ping) or 130,0,900)/20-n
            if not score or cost<score then best,score=id,cost end
        end
    end
    return best
end
function R.sparse(now,count)
    if count>2 or count<1 or not R.hop or R.paused or R.closed then R.lowSince=nil return false end
    R.lowSince=R.lowSince or now
    return not R.live and now-R.lowSince>=R.hopDelay and now>=R.nextHop
end
function R.roundIdle()
    local on=CB.PlayerRepValue({"GameActive","GameActiveBool","RoundActive"},"boolean")
    if on~=nil then return not on end
    return not FH.MatchOn()
end
-- The public list has occupancy and ping, not the match phase. Once here,
-- verify actual survivors on the map and our own status independently.
local function remaining()
    local seconds=CB.PlayerRepValue({"GameTimer","RoundTimeLeft","TimeRemaining","TimeLeft","RoundTimer"},"number")
    if type(seconds)=="number" and seconds>0 and seconds<=3600 then return math.ceil(seconds) end
    return nil
end
function R.peerStatus(now)
    local live,still,unconfirmed=0,0,false
    local seen={}
    for _,p in ipairs(Players:GetPlayers()) do
        if p==LocalPlayer or FH.True(p,FH.BEASTN) or FH.True(p,FH.ESC) then continue end
        local hp=stat(p,FH.HP)
        local root=p.Character and p.Character:FindFirstChild("HumanoidRootPart")
        if type(hp)~="number" or (hp>0 and not root) then unconfirmed=true continue end
        if hp<=0 or not FH.ActiveSurvivor(p) then continue end
        if FH.True(p,FH.CAP) or FH.True(p,FH.RAG) then unconfirmed=true continue end
        live+=1
        seen[p]=true
        local old=R.still[p]
        if not old or old.root~=root or now-old.at>2.5 or (root.Position-old.pos).Magnitude>3
            or FH.True(p,FH.HACK_TYPING) or FH.True(p,FH.HACK_INPUT) then
            old={root=root,pos=root.Position,since=now}
            R.still[p]=old
        end
        old.at=now
        if now-old.since>=60 then still+=1 end
    end
    for p in pairs(R.still) do if not seen[p] then R.still[p]=nil end end
    return live,live>0 and live==still and not unconfirmed
end
function R.midRoundReason(now)
    if not R.live or R.beast or R.missing or R.map~=GetCurrentMap() or R.roundIdle()
        or FH.AmBeast() or FH.ActiveSurvivor(LocalPlayer) or FH.True(LocalPlayer,FH.CAP)
        or FH.True(LocalPlayer,FH.RAG) or R.zone(RootNow())~="lobby" then return nil end
    -- Missing role data or a streamed-out character cannot prove elimination.
    local hp=stat(LocalPlayer,FH.HP)
    if stat(LocalPlayer,FH.BEASTN)~=false or type(hp)~="number" then return nil,"loading stats" end
    local escaped=R.escaped or FH.True(LocalPlayer,FH.ESC)
    local phase=escaped and "escaped" or R.played and "eliminated" or "waiting"
    if phase~=R.phase then return nil end
    if not escaped and hp>0 then
        -- Some lobbies initialize Health early. For late joiners require
        -- proximity to actual lobby objects, never just the broad margin.
        local b,r=FH.LobbyCache,RootNow()
        if R.played or not b or not b.lo or not r then return nil,"checking spawn" end
        local p=r.Position
        if p.X<b.lo.X-45 or p.X>b.hi.X+45 or p.Z<b.lo.Z-45 or p.Z>b.hi.Z+45
            or p.Y<b.lo.Y-25 or p.Y>b.hi.Y+25 then return nil,"checking spawn" end
    end
    local alive,idle=R.peerStatus(now)
    if alive==0 then return nil,"waiting for round" end
    local seconds=remaining()
    local left=CB.PlayerRepValue({"ComputersLeft","CompsLeft","ComputerLeft"},"number")
    if seconds and seconds<=45 then return nil,"ending soon" end
    if escaped then
        if not idle then return nil,"watching survivors" end
        return "idle-after-escape"
    end
    if left==0 then return nil,"exits unlocked" end
    if phase=="waiting" and R.chain>=2 then return nil,"waiting for next game" end
    return phase
end
function R.canLeave(reason)
    if unloaded or R.closed or R.paused or not R.hop or R.pauseRequest or not R.storage
        or R.diskError or R.saveError or R.beast or FH.AmBeast() or FH.ActiveSurvivor(LocalPlayer)
        or not R.safe() then return false end
    local now=time()
    if reason==nil or reason=="sparse" then
        return R.sparse(now,#Players:GetPlayers()) and R.roundIdle()
    end
    if not R.waitSince or R.waitReason~=reason or now<(R.retryHopAt or 0)
        or now-R.waitSince<R.waitDelay or R.map~=R.waitMap then return false end
    return R.midRoundReason(now)==reason
end
function R.hopFail(reason)
    R.hopState=reason
    R.nextHop=time()+math.min(300,45*2^math.min(3,R.failures or 0))
    R.retryHopAt=R.nextHop
    if R.transfer then R.transfer=nil R.save() end
    R.failures=(R.failures or 0)+1
    R.hopping,R.departing=nil,nil
    R.log("hop",{status=reason})
end
local function lookup()
    local url="https://games.roblox.com/v1/games/"..tostring(game.PlaceId).."/servers/Public?sortOrder=Desc&excludeFullGames=true&limit=100"
    local fetch=request or http_request
    local text
    if type(fetch)=="function" then
        local res=fetch({Url=url,Method="GET"})
        if not res or tonumber(res.StatusCode or 200)~=200 then return nil end
        text=res.Body
    else text=game:HttpGet(url) end
    if type(text)~="string" or #text>1024*1024 then return nil end
    return R.choose(decode(text).data,game.JobId,R.recent)
end
function R.hopAttempt(ticket,reason)
    reason=reason or "sparse"
    local queue=queue_on_teleport or queueonteleport
    if type(queue)~="function" or type(readfile)~="function" then return R.hopFail("queue unavailable") end
    local src
    for _,path in ipairs({"v5recordautohop","v5recordautohop.lua","v5_record.lua","v5recordautohop.txt",
        "v5_record.lua.txt","v5recorderautohop","v5recorderautohop.lua","v5recorderautohop.txt"}) do
        local ok,body=pcall(readfile,path)
        if ok and type(body)=="string" then body=body:gsub("^\239\187\191","") end
        if ok and type(body)=="string" and body:match("^%-%- ROC local record v2\r?\n")
            and body:match("%-%- ROC recording end%s*$") then src=body break end
    end
    if not src then return R.hopFail("need v5recordautohop") end
    local target=lookup()
    if R.hopping~=ticket then return end
    if not target then return R.hopFail("no open server") end
    if not R.canLeave(reason) then return R.hopFail("cancelled") end
    for _,id in ipairs({game.JobId,target}) do
        if not table.find(R.recent,id) then table.insert(R.recent,id) end
    end
    while #R.recent>6 do table.remove(R.recent,1) end
    -- Only the target job may consume this leg. A cancelled/failed hop
    -- leaves the current round alive and does not advance the 2+2 schedule.
    local count=R.live and R.played and not R.beast and R.seconds>=5
    R.transfer={target=target,expires=os.time()+180,step=count and (R.step+1)%4 or R.step,
        chain=reason=="waiting" and R.chain+1 or 0,reason=reason}
    R.log("hop",{status="leaving",reason=reason,count=#Players:GetPlayers(),step=R.step,
        nextStep=R.transfer.step,phase=R.phase,seconds=round(R.seconds),counts=R.counts})
    if not R.flush() or not R.save() then return R.hopFail("save failed") end
    if R.hopping~=ticket then return end
    if not R.canLeave(reason) then return R.hopFail("cancelled") end
    if not R.queued then
        local guard=("if not game:IsLoaded() then game.Loaded:Wait() end\nif game.PlaceId~=%d then return end\n"):format(game.PlaceId)
        if queue(guard..src)==false then return R.hopFail("queue failed") end
        R.queued=true
    end
    if R.hopping~=ticket then return end
    if not R.canLeave(reason) then return R.hopFail("cancelled") end
    R.departing=true
    R.hopState="teleporting"
    teleport:TeleportToPlaceInstance(game.PlaceId,target,LocalPlayer)
end
function R.checkHop(now)
    local sparse=R.sparse(now,#Players:GetPlayers())
    local reason,note
    if R.hop and not R.paused and not R.closed and not R.beast and R.live then
        reason,note=R.midRoundReason(now)
    end
    if reason~=R.waitReason or R.map~=R.waitMap then
        R.waitReason,R.waitMap,R.waitSince=reason,R.map,reason and now or nil
        if reason then R.log("hop",{status="checking",reason=reason,delay=R.waitDelay}) end
    end
    R.waitNote=note
    if R.hopping then
        if now-R.hopping>35 then R.hopFail("timeout") end
        return
    end
    if not reason and not sparse then
        if now>=(R.retryHopAt or 0) then R.hopState=nil R.failures=0 end
        return
    end
    if sparse then reason="sparse" end
    if not R.canLeave(reason) then return end
    R.hopping,R.hopState=now,"searching"
    task.spawn(function()
        local ok=pcall(R.hopAttempt,now,reason)
        if not ok and R.hopping==now then R.hopFail("hop failed") end
    end)
end
TrackConnection(Players.PlayerAdded:Connect(function()
    if #Players:GetPlayers()>2 then R.lowSince=nil end
end))
TrackConnection(teleport.TeleportInitFailed:Connect(function(p)
    if p==LocalPlayer and R.departing then R.hopFail("teleport failed") end
end))

local function setup()
    if type(writefile)~="function" or type(readfile)~="function" then R.status="need readfile + writefile" return end
    if type(makefolder)=="function" and (not isfolder or not isfolder("ROC_Logs")) then pcall(makefolder,"ROC_Logs") end
    if not put("check.txt","ROC") or readfile(R.dir.."check.txt")~="ROC" then R.status="storage unavailable" return end
    R.append=type(appendfile)=="function" and put("check.txt","1",true) and readfile(R.dir.."check.txt")=="ROC1"
    if not R.append then R.limit=512*1024 end
    R.restore()
    R.session=tostring(os.time()).."-"..tostring(math.random(10000,99999))
    R.storage=true
    R.split("load")
    R.flush()
end
local ok=pcall(setup)
if not ok then R.status="check storage" R.storage=false end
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
local mark=label(65,84,52,29,"Mark",function() R.mark=true end)
local cut=label(121,84,46,29,"Split",function() R.cut=true end)
local auto=label(171,84,50,29,"2+2",function() R.auto=not R.auto R.log("rotation",{enabled=R.auto}) end)
local hop=label(225,84,50,29,"Hop",function() R.hop=not R.hop R.lowSince,R.waitReason,R.waitSince=nil,nil,nil R.log("autohop",{enabled=R.hop}) end)
local fold
fold=label(249,4,26,22,"-",function()
    R.small=not R.small
    fold.Text=R.small and "+" or "-"
    panel.Size=UDim2.fromOffset(284,R.small and 30 or 123)
    for _,v in ipairs({info,detail,pause,mark,cut,auto,hop}) do v.Visible=not R.small end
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
    local bad=not R.storage or R.diskError or R.saveError
    local mode=R.phase=="playing" and R.mode:upper() or R.phase:upper()
    header.Text=("ROC  /  %s     %s     #%03d"):format(bad and "ERR" or R.paused and "PAUSE" or "REC",mode,R.serial)
    header.TextColor3=bad and RED or R.paused and YELLOW or Color3.fromRGB(103,237,198)
    info.Text=("Next   %s %d/2    •    %d KB    •    lost %d    err %d"):format(R.plan(R.step),R.step%2+1,
        math.floor((R.bytes+R.pending)/1024),R.dropped,R.errors)
    local countdown=not R.live and R.lowSince and ("low pop  "..math.max(0,math.ceil(math.max(R.lowSince+R.hopDelay,R.nextHop)-time())).."s")
    if R.waitSince then countdown=R.waitReason.."  "..math.max(0,math.ceil(R.waitSince+R.waitDelay-time())).."s" end
    detail.Text=not R.storage and R.status or bad and "save failed • retrying" or
        ((R.hop and (R.hopState or countdown or R.waitNote) or R.defer or R.path or "").."   "..(R.marked or ""))
    pause.Text=R.paused and "Start" or "Pause"
    auto.TextColor3=R.auto and GREEN or Theme.SubText
    hop.TextColor3=R.hop and GREEN or Theme.SubText
end
function R.tick(now)
    if not R.storage then return end
    if R.pauseRequest then
        R.pauseRequest=nil
        if not R.paused then R.log("pause",{}) R.flush() R.save() end
        R.paused=not R.paused
        R.lowSince,R.restored,R.waitReason,R.waitSince,R.still=nil,nil,nil,nil,weak()
        if not R.paused then R.tracks={} R.split("resume") end
    end
    if R.paused then
        DG.Events={}
        if R.pending>0 and now>=(R.retry or 0) then R.flush() end
        return
    end
    local marked=R.mark
    if R.mark then R.mark=nil R.log("marker",{mode=R.mode}) R.marked="marked "..R.seq R.markTime=now end
    if R.markTime and now-R.markTime>4 then R.marked=nil end
    if (not R.path or R.cut or now-R.opened>=R.period or R.bytes+R.pending>R.limit-65536) and now>=(R.retry or 0) then
        if R.split(R.cut and "manual" or "rotate") then R.cut=nil else R.retry=now+4 end
    end
    if now>=(R.cycleAt or 0) then
        R.cycleAt=now+0.75
        local active=CB.PlayerRepValue({"GameActive","GameActiveBool","RoundActive"},"boolean")
        local map=GetCurrentMap()
        local on=active==true or (active==nil and FH.MatchOn())
        R.update(now,map,on,FH.AmBeast(),on and FH.ActiveSurvivor(LocalPlayer))
        R.checkHop(now)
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
            players=#Players:GetPlayers(),round=R.rounds,step=R.step,mode=R.mode})
        R.healthAt,R.maxTick,R.maxInterval=now+10,0,0
    end
    if now>=(R.traceAt or 0) then
        local fast=now<(R.fastUntil or 0)
        R.traceAt=now+(R.live and (fast and 0.092 or 0.185) or (fast and 0.2 or 0.4))
        R.traceAll(now)
    end
    if now>=(R.frameAt or 0) then
        R.frameAt=now+(R.live and (R.beast and 0.16 or 0.21) or 0.55)
        if not pcall(R.frame,now) then R.errors+=1 R.log("error",{at="frame"}) end
        if not pcall(R.survey,now) then R.errors+=1 R.log("error",{at="geometry"}) end
    end
    if now>=(R.retry or 0) and (marked or R.pending>=32768 or now-R.saveAt>=4) then R.flush() end
    if now>=(R.checkpointAt or 0) then R.checkpointAt=now+15 R.save() end
end
function R.close()
    if R.closed then return end
    R.log("unload",{dropped=R.dropped,errors=R.errors})
    R.closed=true
    R.flush()
    R.save()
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
