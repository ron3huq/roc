local function exercise()
    local now=10
    os={clock=function()return now end}
    local worship=Hub.groups[12][4]
    local function clip(duration)
        local t={Length=duration,TimePosition=0,IsPlaying=false,Speed=1,WeightTarget=1,
            Looped=true,plays=0,Stopped={}}
        function t.Stopped:Connect(f)
            self.fire=f
            return {Disconnect=function()self.fire=nil end}
        end
        function t:Play(_,w,speed)
            self.plays+=1
            self.Speed,self.WeightTarget,self.IsPlaying=speed,w,true
        end
        function t:Stop()self.IsPlaying=false end
        function t:AdjustSpeed(speed)self.Speed=speed end
        function t:AdjustWeight(w)self.WeightTarget=w end
        return t
    end
    for _,mult in ipairs({.1,1,8,32}) do
        for _,cause in ipairs({"wrap","silent","late","ended","stalled"}) do
            local a,b=clip(1.4),clip(2.7)
            local st={preparing=true,tracks={a,b},at=now}
            worship.mult=mult
            Hub.beginPrepared(worship,st)
            local stale=a.Stopped.fire
            assert(not a.Looped and a.Priority==Enum.AnimationPriority.Action4)
            assert(st.phase==1 and a.plays==1 and b.plays==0)
            now+=1.2/mult
            a.TimePosition=1.2
            Hub.tickSequence(worship,st)
            assert(st.phase==1)
            if cause=="wrap" then a.TimePosition=.07 a.Looped=true
            elseif cause=="silent" then a.IsPlaying=false now+=.1
            elseif cause=="late" then a.TimePosition=a.Length
            elseif cause=="ended" then a.IsPlaying=false stale()
            else now+=.6+.21/mult end
            Hub.tickSequence(worship,st)
            stale()
            assert(st.phase==2 and not st.finished and b.plays==1 and b.Speed==mult and not b.Looped,cause)
            b.TimePosition=2.7
            Hub.tickSequence(worship,st)
            assert(st.finished and not st.endConn and b.plays==1)
        end
    end
    local count=0
    for _,group in ipairs(Hub.groups) do
        for _,item in ipairs(group) do
            if not item.head or #item.layers==1 then continue end
            count+=1
            local st={tracks={},preparing=true,at=now}
            for i in ipairs(item.layers)do st.tracks[i]=clip(3.2) end
            Hub.beginPrepared(item,st)
            for i=2,#st.tracks do
                local t=st.tracks[i]
                t.Speed,t.WeightTarget,t.TimePosition=8,0,.6
            end
            Hub.holdMasks(item,st)
            for i=2,#st.tracks do
                local tr=st.tracks[i]
                assert(tr.WeightTarget==1 and tr.Speed==0 and tr.TimePosition==item.layers[i].time)
                tr.IsPlaying=false
            end
            Hub.holdMasks(item,st)
            for i=1,50 do Hub.holdMasks(item,st) end
            assert(st.tracks[2].plays==2 and st.tracks[1].plays==1)
            local torso={}
            local arm={Part0=torso,Part1={},IsA=yes}
            function torso:FindFirstChild(n) if n=="Left Shoulder" then return arm end end
            st.char={FindFirstChild=function(_,key)if key=="Torso" then return torso end end,FindFirstChildOfClass=none}
            local h={Health=100,GetState=none}
            now+=1
            Hub.settleArms(item,st,st.char,h)
            assert(arm.Transform==CFrame.identity)
            arm.Transform="tool"
            st.char.FindFirstChildOfClass=yes
            Hub.settleArms(item,st,st.char,h)
            assert(arm.Transform=="tool")
        end
    end
    assert(count==20)
    print("WORSHIP",20,"MASKS",count)
end
exercise()
