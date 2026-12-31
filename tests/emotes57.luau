-- Test the real dispatcher and character Animator. Network delivery is outside this stub.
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
    local p=node({Parent=Players})
    -- INSERT VECTORS
    local function key(k) UserInputService.InputBegan.callback({KeyCode=Enum.KeyCode[k]},false) end
    local char=LocalPlayer.Character
    local tracks={}
    local body={GetPlayingAnimationTracks=empty}
    local animator=body
    local delayed
    function body:LoadAnimation(asset)
        local t=track(delayed and 0 or 3.2)
        t.id=tonumber(asset.AnimationId:match("%d+$"))
        table.insert(tracks,t)
        return t
    end
    hum.FindFirstChildOfClass=function(_,n) if n=="Animator" then return animator end end
    hum.Parent,hum.Sit,hum.PlatformStand=char,false,false
    hum.GetState=none
    hum.FloorMaterial,hum.RigType=Enum.Material.Plastic,Enum.HumanoidRigType.R6
    char.FindFirstChild=function(_,n) if n=="HumanoidRootPart" then return a end end
    char.FindFirstChildOfClass=function(_,n) if n=="Humanoid" then return hum end end
    local create=Instance.new
    Instance.new=function(cls)
        assert(cls~="Animator" and cls~="AnimationController" and cls~="Motor6D","local-only playback")
        return create(cls)
    end
    local function frame(dt)
        now+=dt
        for _,t in ipairs(tracks) do t:advance(dt) end
        renderBindings.FTFSpidermanV3(dt)
    end
    local function quiet()
        for _,tr in ipairs(tracks) do assert(not tr.IsPlaying) end
    end
    key("Tab")
    local names={"One","Two","Three","Four","Five"}
    local count,masks=0,0
    for _,role in ipairs({"lobby","survivor","beast"}) do
        Hub.emotes()
        FH.InMatchPlayer=function() return role~="lobby" end
        FH.AmBeast=function()return false end
        for group=1,8 do
            if group>1 then key("Q") end
            for i,item in ipairs(Hub.groups[group]) do
                if not item.head and item.kind~="tilt" then continue end
                FH.AmBeast=function()return role=="beast" end
                local start=#tracks+1
                key(names[i])
                for j=1,7 do frame(1/30) end
                local clip=tracks[start]
                assert(clip and clip.id==item.id and clip.IsPlaying and clip.plays==1,role..item.name)
                if item.kind=="tilt" then
                    assert(clip.id==283545583)
                    frame(.5)
                    assert(clip.Speed==0 and clip.TimePosition==.6)
                elseif #item.layers>1 then
                    if item.id==85721204 then
                        assert(tracks[start+1].id==126741747)
                    else
                        assert(tracks[start+1].id==289338750 and tracks[start+2].id==101862746)
                    end
                    key("C")
                    for j=2,#item.layers do
                        local m=tracks[start+j-1]
                        assert(m and m.IsPlaying and m.Speed==0 and m.TimePosition==item.layers[j].time)
                        m:Stop()
                    end
                    frame(.04)
                    assert(clip.plays==1 and tracks[start+1].plays==2)
                    masks+=1
                end
                key(names[i])
                quiet()
                FH.AmBeast=function()return false end
                count+=1
            end
        end
    end
    print("CHARACTER",count,"POSES",masks)
    Hub.emotes()
    animator=nil
    local n=#tracks
    key("Three") frame(.03)
    assert(#tracks==n)
    animator=body
    delayed=true
    frame(.03)
    assert(#tracks==n+3)
    tracks[n+1].Length=1
    frame(.03)
    quiet()
    key("Three")
    delayed=false
    frame(.03)
    quiet()
    key("F") key("Three") frame(.03) key("Four") frame(.04)
    assert(tracks[n+4].IsPlaying and tracks[n+7].IsPlaying)
    key("F") frame(.04)
    assert(not tracks[n+4].IsPlaying and tracks[n+7].IsPlaying)
    Hub.clear() quiet()
    for i=2,12 do key("Q") end
    local presses=0
    for _,button in ipairs({"Four","Five"}) do
        for _,dt in ipairs({1/15,1/30,1/60,.13}) do
            local at=#tracks+1
            key(button) frame(dt)
            assert(#tracks==at and tracks[at].id==(button=="Four" and 56153856 or 56146409))
            assert(not tracks[at].Looped and tracks[at].IsPlaying)
            for j=1,math.ceil(4/dt) do frame(dt) end
            assert(#tracks==at and tracks[at].plays==1)
            quiet()
            key(button) frame(dt) key(button) frame(dt)
            quiet()
            assert(#tracks==at+1)
            presses+=2
        end
    end
    print("WORSHIP",presses)
end
exercise()
