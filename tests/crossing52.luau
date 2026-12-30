-- Combine the gate controller with the real movement lease and render
-- steering. Movement only occurs on render input, not on a MoveTo order.
local function crossing()
    local p=node({UserId=55,Parent=Players})
    -- INSERT VECTORS
    local now=10
    os={clock=function()return now end}
    hum.WalkSpeed,hum.RootPart,hum.FloorMaterial,hum.Sit,hum.PlatformStand=16,a,Enum.Material.Plastic,false,false
    a.Parent,a.Size=LocalPlayer.Character,vec(2,2,1)
    hum.Parent=LocalPlayer.Character
    hum.GetState=function()return Enum.HumanoidStateType.Running end
    local pressed
    hum.MoveTo=none
    hum.Move=function(_,d) pressed=d end
    RootNow=function()return a end
    GetHumanoid=function()return hum end
    local map=node({Parent=Workspace})
    local door=node({Parent=map})
    GetCurrentMap=function()return map end
    FH.Feet=function()return 0 end
    FH.MotionValid,FH.MotionAvailable=yes,yes
    FH.AmBeast,FH.VentBetween,FH.LaneRejected,FH.TryJump,Ctl.On,Fly.Active=none,none,none,none,none,false
    FH.IsWorking,FH.IsHacking,FH.ExitPanelAhead=none,none,none
    FH.True=function(_,flag)return flag==FH.ESC end
    FH.InLobby=yes -- loose bounds overlap the door
    Workspace.Raycast=none
    local count=0
    for _,tok in ipairs({Follow.Token,{owner="evade",ok=yes}}) do
        for _,wall in ipairs({2,17}) do
            for _,dt in ipairs({1/30,.065,.125}) do
                local returned,back,second=false,false,false
                a.Position,a.AssemblyLinearVelocity=vec(-6,3,0),vec(16,0,0)
                task.wait=function()
                    now+=dt
                    pressed=nil
                    FH.GroundMoveStep(dt)
                    assert(pressed and math.abs(pressed.X)>.9,"render brake")
                    local x=a.Position.X
                    local step=pressed*math.min(16*dt,Flat(FH.Motion.aim-a.Position).Magnitude)
                    if pressed.X<0 then back=true end
                    if back and x<=-3 then second=true end
                    if second and x>=0 then
                        a.Position=vec(150,3,0)
                        returned=true
                    else
                        a.Position=vec(math.min(wall,x+step.X),3,0)
                    end
                    a.AssemblyLinearVelocity=pressed*16
                end
                local state={door=door,center=vec(0,3,0),stand={Position=a.Position}}
                assert(FH.ExitTraverse(tok,state,none) and returned and not FH.Motion.token)
                count+=1
                now+=9
            end
        end
    end
    print("CROSSING",count)
end
crossing()
