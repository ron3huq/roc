-- Track stubs advance independently of rendering. Neither Stopped nor a
-- synthetic signal advances the sequence, even after interruption.
local function exercise()
    local now=100
    os={clock=function()return now end}
    local function track(length)
        local t={Length=length,TimePosition=0,IsPlaying=false,Speed=1,WeightTarget=1,
            Looped=false,plays=0,DidLoop=node(),Stopped=node()}
        function t:Play(_,w,speed)
            self.plays+=1
            self.Speed,self.WeightTarget,self.IsPlaying,self.TimePosition=speed,w,true,0
        end
        function t:Stop()self.IsPlaying=false end
        function t:Destroy()self.destroyed=true end
        function t:AdjustSpeed(speed)self.Speed=speed end
        function t:AdjustWeight(w)self.WeightTarget=w end
        function t:advance(dt)
            if not self.IsPlaying then return end
            self.TimePosition+=dt*self.Speed
            if self.TimePosition>=self.Length then
                self.TimePosition=0
                if not self.Looped then self.IsPlaying=false end
            end
        end
        return t
    end
    local worship=Hub.groups[12][4]
    local completed=0
    for _,mult in ipairs({.1,1,8,32}) do
        for _,dt in ipairs({1/60,1/30,1/15,.13}) do
            for _,fault in ipairs({"regular","wrapped","stopped","stalled","weight","tiny"}) do
                local up,down=track(1.4),track(fault=="tiny" and .025 or .9)
                local st={tracks={up,down},preparing=true,at=now}
                worship.mult=mult
                Hub.beginPrepared(worship,st)
                assert(up.IsPlaying and not down.IsPlaying and not up.Looped)
                local firstMax,secondMax,secondFrames=0,0,0
                local failed={}
                for _=1,2000 do
                    now+=dt
                    local t=st.tracks[st.phase]
                    if fault~="stalled" then t:advance(dt) end
                    if not failed[t] and st.playhead>=t.Length*.33 then
                        failed[t]=true
                        if fault=="wrapped" then t.Looped=true t.TimePosition=0 end
                        if fault=="stopped" then t.IsPlaying=false end
                        if fault=="weight" then t.WeightTarget=0 end
                    end
                    Hub.tickSequence(worship,st)
                    if st.finished then break end
                    if st.phase==1 then
                        assert(up.IsPlaying and not down.IsPlaying)
                        firstMax=math.max(firstMax,up.TimePosition/up.Length)
                    else
                        assert(firstMax>.97 and not up.IsPlaying and down.IsPlaying and down.WeightTarget==1)
                        assert(down.Priority==Enum.AnimationPriority.Action4 and not down.Looped)
                        secondFrames+=1
                        secondMax=math.max(secondMax,down.TimePosition/down.Length)
                    end
                end
                assert(st.finished and secondFrames>=5 and secondMax>.97,fault.."/"..mult.."/"..dt)
                completed+=1
            end
        end
    end
    print("WORSHIP",completed)
    worship.mult=1
    local up,down=track(1),track(0)
    local st={tracks={up,down},at=now,preparing=true}
    Hub.beginPrepared(worship,st)
    assert(not st.phase and not up.IsPlaying)
    now+=8.1
    Hub.beginPrepared(worship,st)
    assert(st.finished and worship.loadError==2)
    st={tracks={up,track(1)},at=now,preparing=true}
    Hub.beginPrepared(worship,st)
    st.disposed=true
    now+=5
    Hub.tickSequence(worship,st)
    assert(st.tracks[2].plays==0)

    -- Exercise the real key dispatcher, render and animation callbacks.
    local p=node({Parent=Players})
    -- INSERT VECTORS
    local function key(k) UserInputService.InputBegan.callback({KeyCode=Enum.KeyCode[k]},false) end
    local function pose(x)
        local t={Position=vec(0,0,0),angle=x}
        function t:Lerp(o,a) return pose(x+(o.angle-x)*a) end
        t.Rotation=t
        return setmetatable(t,{__mul=function(_,other)return other end})
    end
    CFrame.new=function()return pose(0)end
    local torso,head=node({Name="Torso"}),node({Name="Head"})
    local neck=node({Part0=torso,Part1=head,Parent=torso,Transform=pose(0),IsA=yes,Name="Neck"})
    local left,right={Transform="swing"},{Transform="grip"}
    torso.FindFirstChild=function(_,n)return ({Neck=neck,["Left Shoulder"]=left,["Right Shoulder"]=right})[n] end
    a.Name="HumanoidRootPart"
    a.FindFirstChild=function(_,n) if n=="RootJoint" then return node({Name=n}) end end
    local char=LocalPlayer.Character
    local liveTracks,rigs={},{}
    local body={GetPlayingAnimationTracks=empty}
    function body:LoadAnimation(asset)
        local t=track(.38)
        t.id=asset.AnimationId
        table.insert(liveTracks,t)
        return t
    end
    hum.FindFirstChildOfClass=function(_,n) if n=="Animator" then return body end end
    hum.Parent,hum.Sit,hum.PlatformStand=char,false,false
    hum.GetState=none
    hum.FloorMaterial,hum.RigType=Enum.Material.Plastic,Enum.HumanoidRigType.R6
    char.FindFirstChild=function(_,n)return ({HumanoidRootPart=a,Torso=torso,Head=head})[n]end
    char.FindFirstChildOfClass=function(_,n) if n=="Humanoid" then return hum end end
    local create=Instance.new
    local sampled,deleted=0,0
    Instance.new=function(cls)
        local obj=create(cls)
        if cls=="Part" then obj.Position=vec(0,0,0) end
        if cls=="Model" then
            table.insert(rigs,obj)
            obj.Destroy=function(self) assert(not rawget(self,"gone")) self.gone=true deleted+=1 end
        end
        if cls=="Motor6D" then obj.Transform=pose(.52) end
        if cls=="Animator" then
            obj.LoadAnimation=function(self,asset)
                assert(self.Parent.Parent.Name=="ROC_HeadSample" and self.Parent.Parent.Parent==Workspace)
                sampled+=1
                return track(.8)
            end
        end
        return obj
    end
    local function frame(dt)
        now+=dt
        for _,t in ipairs(liveTracks) do t:advance(dt) end
        renderBindings.FTFSpidermanV3(dt)
        RunService.PreAnimation.callback()
        neck.Transform=pose(.1)
        RunService.PreSimulation.callback()
    end
    key("Tab")
    local names={"One","Two","Three","Four","Five"}
    local count=0
    for _,role in ipairs({"lobby","survivor","beast"}) do
        Hub.emotes()
        FH.InMatchPlayer=function() return role~="lobby" end
        FH.AmBeast=function()return false end
        -- Q cycles pages only as a non-Beast. While Beast, use the UI.
        for group=1,8 do
            if group>1 then key("Q") end
            for i,item in ipairs(Hub.groups[group]) do
                if not item.head and item.kind~="tilt" then continue end
                FH.AmBeast=function()return role=="beast" end
                key(names[i])
                for tick=1,7 do
                    right.Transform=role..tick
                    frame(1/30)
                    assert(right.Transform==role..tick and left.Transform=="swing")
                end
                assert(math.abs(neck.Transform.angle-.52)<.001,role..item.name)
                key(names[i])
                assert(math.abs(neck.Transform.angle-.1)<.001)
                assert(#liveTracks==0 and deleted==#rigs,item.name)
                FH.AmBeast=function()return false end
                count+=1
            end
        end
    end
    assert(sampled==69 and count==69)
    print("NECK",count)
    Hub.emotes()
    key("F") key("Three") frame(.03) key("Four") frame(.04)
    assert(#rigs-deleted==2)
    key("F") frame(.04) assert(#rigs-deleted==1)
    Hub.clear()
    assert(deleted==#rigs)
    for i=2,12 do key("Q") end
    key("Four")
    for _=1,40 do frame(1/30) end
    assert(#liveTracks==2 and liveTracks[1].id=="rbxassetid://56146409"
        and liveTracks[2].id=="rbxassetid://56153856" and liveTracks[2].plays>=1)
    assert(not liveTracks[1].IsPlaying and not liveTracks[2].IsPlaying)
    key("Four") frame(.03) key("Four")
    for _=1,40 do frame(.04) end
    assert(#liveTracks==4 and liveTracks[4].plays==0)
    print("RENDER OK")
end
exercise()
