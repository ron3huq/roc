    -- INSERT GEOMETRY
    local started,passed=0,0
    FH.AmBeast=none
    Follow.Target,Follow.Farming=p,false
    FH.MotionAvailable=yes
    FH.Jump=function(h,d,t,aim)
        assert(h==hum and not d and t==Follow.Token and aim.X>3.5)
        started+=1
        FH.JumpFlight={token=t,root=a,hum=h,t=now}
        return true
    end
    local aimed
    FH.Move=function(t,h,goal) aimed=goal return true end
    for _,case in ipairs({"sill","rail","threshold","wall","roof","shaft","vent","edge","flat","stairs","wrongway"}) do
        -- INSERT CASE
        local ok=Follow.windowStep({},Follow.Token,hum,a,b,now)
        local expected=case=="sill" or case=="rail" or case=="threshold"
        assert(ok==expected,case)
        if expected then
            local jump=FH.JumpFlight
            assert(aimed==jump.vaultAim and jump.commitDir.X>.99)
            local before=started
            b.Position=vec(-1,3,-4)
            a.Position=vec(2,4,0)
            assert(Follow.windowStep({},Follow.Token,hum,a,b,now+.18) and aimed==jump.vaultAim)
            a.Position=vec(6,4,0)
            assert(not Follow.landingAim(jump,a))
            assert(Follow.windowStep({},Follow.Token,hum,a,b,now+.32) and started==before)
            passed+=1
        end
        FH.JumpFlight=nil
        a.Position,b.Position=vec(0,3,0),vec(14,3,0)
    end
    assert(passed==3 and started==3)
    print("FOLLOW VAULT",started,"BLOCK",8)
end
hunt()
