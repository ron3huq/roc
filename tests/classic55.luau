    -- Original follow dispatcher uses Chase on the same floor. The Live
    -- dispatcher goes directly through WalkTo, so test their contracts separately.
    do
        local chase,walk,frame,pos,velocity=Follow.Chase,Follow.WalkTo,b.CFrame,b.Position,b.AssemblyLinearVelocity
        local ground=Follow.GoalOnFloor
        b.CFrame={LookVector=vec(1,0,0)}
        b.AssemblyLinearVelocity=vec(16,0,0)
        Follow.GoalOnFloor=yes
        for _,case in ipairs({"chase","blocked","upstairs","trapped"}) do
            b.Position=vec(50,case=="upstairs" and 15 or 0,0)
            down,match,blocked=false,false,case=="blocked"
            local count=0
            Follow.Chase=function(t,goal,stop)
                assert(t==Follow.Token and goal() and type(stop())=="number")
                count+=1
                return case=="trapped" and "trapped" or "arrived"
            end
            Follow.WalkTo=function(t,goal,stop)
                assert(t==Follow.Token and goal() and type(stop())=="number")
                count+=10
                return "arrived"
            end
            local co=coroutine.create(Follow.Main)
            local ok,err=coroutine.resume(co,Follow.Token,p)
            assert(ok,tostring(err))
            coroutine.close(co)
            assert(count==(case=="chase" and 1 or case=="trapped" and 11 or 10),case.." "..count)
        end
        Follow.Chase,Follow.WalkTo,Follow.GoalOnFloor=chase,walk,ground
        b.CFrame,b.Position,b.AssemblyLinearVelocity=frame,pos,velocity
        down,match,blocked=false,false,false
        print("classic dispatch ok")
    end
