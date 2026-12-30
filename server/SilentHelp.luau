-- Optional server-side ability for an experience you administer.
-- Call install once in ServerScriptService. All game callbacks run on
-- the server. They must not yield. See LIVE54.md for the contract.
local Players=game:GetService("Players")
local Storage=game:GetService("ReplicatedStorage")
local function position(player)
    local c=player.Character
    local h=c and c:FindFirstChildOfClass("Humanoid")
    local r=c and c:FindFirstChild("HumanoidRootPart")
    if h and h.Health>0 and r then return r.Position end
end

return function(api)
    for _,name in ipairs({"round","survivor","capture","allow","release"}) do
        assert(type(api[name])=="function","missing server rule "..name)
    end
    assert(not Storage:FindFirstChild("ROC_SilentHelp"),"SilentHelp already installed")
    local event=Instance.new("RemoteEvent")
    event.Name="ROC_SilentHelp"
    event:SetAttribute("Protocol",1)
    local nextAt={}
    local function rescue(helper)
        local round,pos=api.round(helper),position(helper)
        if not round or not pos or not api.survivor(helper) or api.capture(helper) then return "DENIED" end
        local best,token,dist
        for _,p in ipairs(Players:GetPlayers()) do
            if p==helper or api.round(p)~=round or not api.survivor(p) then continue end
            local held=api.capture(p)
            local other=held and position(p)
            if not other or not api.allow(helper,p,held,round) then continue end
            local d=(other-pos).Magnitude
            if not dist or d<dist then best,token,dist=p,held,d end
        end
        if not best then return "EMPTY" end
        -- The game owns its actual state transition. Check the capture
        -- identity again so a new occupant can never inherit an old request.
        if helper.Parent~=Players or best.Parent~=Players or api.round(helper)~=round
            or api.round(best)~=round or api.capture(helper) or api.capture(best)~=token
            or not api.allow(helper,best,token,round) then return "DENIED" end
        if api.release(helper,best,token,round)==true and not api.capture(best) then return "OK" end
        return "DENIED"
    end
    local receive=event.OnServerEvent:Connect(function(player,nonce,...)
        if player.Parent~=Players or type(nonce)~="number" or nonce%1~=0 or nonce<1
            or nonce>2147483647 or select("#",...)>0 then return end
        local now=os.clock()
        if now<(nextAt[player] or 0) then return end
        nextAt[player]=now+1
        local ok,status=pcall(rescue,player)
        if player.Parent==Players then event:FireClient(player,nonce,ok and status or "DENIED") end
    end)
    local removing=Players.PlayerRemoving:Connect(function(p) nextAt[p]=nil end)
    event.Parent=Storage
    return function()
        receive:Disconnect()
        removing:Disconnect()
        event:Destroy()
        table.clear(nextAt)
    end
end
