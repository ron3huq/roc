"""Exercise the extracted client's packet, the real HTTP bridge and native Ollama.
Luau CLI has no sockets. Shuttle the wire record between two deterministic runs.
No external chat. Use 'python -B tests/bridge.py --real' to require Ollama.
"""
from run_transitions import here,harness
import json,sys,threading,tempfile,zipfile
from urllib.request import Request

LUA=r'''
local function bridgeFixture()
    local p=node({Name="Alex",DisplayName="Alex",UserId=2,Parent=Players})
    LocalPlayer.Name,LocalPlayer.DisplayName,LocalPlayer.UserId="Nova_77","Nova",77
    Players.GetPlayers=function()return {LocalPlayer,p}end
    -- INSERT VECTORS
    local map=node({Parent=Workspace})
    local beast=false
    GetCurrentMap=function()return map end
    FH.MatchOn,FH.InMatchPlayer=yes,yes
    FH.True=none
    FH.Stat=function(_,flag)if flag==FH.BEASTN then return {Value=beast} end end
    FH.AmBeast=function()return beast end
    CB.Active=true
    CB.localChat.session="harness"
    CB.PlayerRepValue=function()return 2 end
    local packet
    local function tojson(value)
        if type(value)=="string" then return string.format("%q",value) end
        if type(value)=="table" then
            if #value>0 then
                local items={}
                for _,entry in ipairs(value) do table.insert(items,tojson(entry)) end
                return "["..table.concat(items,",").."]"
            end
            local pairsList={}
            for k,v in pairs(value) do table.insert(pairsList,tojson(k)..":"..tojson(v)) end
            return "{"..table.concat(pairsList,",").."}"
        end
        return tostring(value)
    end
    local clock,jobs=100,{}
    os={clock=function()return clock end}
    task.wait=coroutine.yield
    task.spawn=function(f)
        local co=coroutine.create(f)
        local ok,dt=coroutine.resume(co)
        assert(ok,tostring(dt))
        if coroutine.status(co)~="dead" then table.insert(jobs,{co=co,due=clock+dt}) end
    end
    task.defer=task.spawn
    task.delay=function(t,f)if t<1 then task.spawn(function()task.wait(t)f()end)end end
    HttpService.JSONEncode=function(_,data) packet=data return tojson(data) end
    local response=RESPONSE
    local delivered=0
    HttpService.JSONDecode=function()return response end
    request=function(req)
        print("WIRE",req.Body)
        if CHANGE then beast=true FH.SampleWorld(true) end
        return {StatusCode=200,Body="injected"}
    end
    local public=node({Name="RBXGeneral"})
    local service=game:GetService("TextChatService")
    service.FindFirstChild=function()return {FindFirstChild=function()return public end}end
    Players.GetPlayerByUserId=function(_,id)if id==2 then return p end end
    public.SendAsync=function(_,line)
        print("OUT",line)
        delivered+=1
        return {TextChannel=public,Text=line,Status=Enum.TextChatMessageStatus.Success}
    end
    CB.ReceivePublic({TextSource={UserId=2},MessageId="fixture-44",Text="Nova coffee or boba?",
        TextChannel=public,Status=Enum.TextChatMessageStatus.Success},public)
    for i=1,2000 do
        if #jobs==0 then break end
        table.sort(jobs,function(a,b)return a.due<b.due end)
        local j=table.remove(jobs,1)
        clock=j.due
        local ok,dt=coroutine.resume(j.co)
        assert(ok,tostring(dt))
        if coroutine.status(j.co)~="dead" then j.due=clock+math.max(dt or 0,0.01) table.insert(jobs,j) end
    end
    assert(#jobs==0)
    if delivered>0 then
        assert(CB.localChat.heard[p.UserId].count==delivered and CB.delivery.code=="SENT")
    else
        assert(not CB.localChat.heard[p.UserId])
    end
    assert(packet and packet.text=="coffee or boba?" and packet.messageId=="fixture-44")
    assert(delivered==EXPECTED)
end
bridgeFixture()
'''
receipt="--receipt" in sys.argv
if receipt:
    LUA=LUA.replace("coffee or boba?", "can u see my message?")
def lua(v):
    if isinstance(v,str):
        return json.dumps(v,ensure_ascii=False)
    if isinstance(v,list):
        return "{"+",".join(map(lua,v))+"}"
    if isinstance(v,dict):
        return "{"+",".join("["+lua(k)+"]="+lua(x) for k,x in v.items())+"}"
    return json.dumps(v)
def run(script,resp=None,changed=False,expected=0):
    body=LUA.replace("RESPONSE",lua(resp or {})).replace("CHANGE",lua(changed)).replace("EXPECTED",str(expected))
    return harness(body,script)
with tempfile.TemporaryDirectory() as tmp:
    from pathlib import Path
    if "--zip" in sys.argv:
        with zipfile.ZipFile(here.parent/'ROC_AI_60s.zip') as z:
            z.extractall(tmp)
        sys.path.insert(0,tmp)
        script=Path(tmp)/("v5_classic.lua" if "--classic" in sys.argv else "v5.lua")
    else:
        sys.path.insert(0,str(here.parent/"local_chat"))
        script=here.parent/("v5_classic" if "--classic" in sys.argv else "v5")
    import live,launcher
    assert launcher.server is live
    wire=json.loads(run(script).split("WIRE\t")[1].splitlines()[0])
    if "--real" in sys.argv:
        live.warm_model()
    else:
        live.generate=lambda *args,**kw:"yeah this one" if receipt else "boba"
    with live.LocalServer(("127.0.0.1",0),live.Handler) as http:
        live.PORT=http.server_port
        threading.Thread(target=http.serve_forever,daemon=True).start()
        req=Request(f'http://127.0.0.1:{live.PORT}/chat',json.dumps(wire).encode(),{"Content-Type":"application/json"})
        resp=json.load(live.http.open(req,timeout=24))
        http.shutdown()
    assert resp["lines"] and (receipt or "boba" in resp["lines"][0].lower()),resp
    print(run(script,resp,expected=len(resp["lines"])).split("OUT\t")[1].strip())
    run(script,resp,True)
    for key in ("target","roundId","selfUserId","messageId","sessionId","channel","turn"):
        run(script,dict(resp,**{key:"other"}))
    print("Luau -> HTTP ->",resp["model"] if "--real" in sys.argv else "stub","-> Luau / wrong scope and role switches rejected")
