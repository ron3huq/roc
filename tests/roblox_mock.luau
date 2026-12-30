-- GUI nodes only model the properties and callbacks used by these tests.
-- Connect retains the final key dispatcher. Background tasks do not run.
_G={}
local mt={}
local function node(t) return setmetatable(t or {},mt) end
local function empty() return {} end
local function none() end
local function yes() return true end
local methods={GetPlayers=empty,GetChildren=empty,GetDescendants=empty,GetFocusedTextBox=none,FindFirstChild=none,IsKeyDown=none,IsA=none,GetAttributes=empty,GetAttribute=none,IsDescendantOf=yes,Connect=function(s,f) s.callback=f return node() end}
mt.__index=function(t,k)
 if methods[k] then return methods[k] end
 if k=="Magnitude" or k=="Value" or k=="X" or k=="Y" or k=="Z" then return 0 end
 if k=="Character" or k=="Parent" then return end
 if k=="Name" or k=="DisplayName" then return "tester" end
 t[k]=node();return t[k]
end
mt.__call=function(t,s,key) if type(key)=="string" and type(s)=="table" then return s[key] end return node() end
mt.__mul=function() return node() end
mt.__add=mt.__mul mt.__sub=mt.__mul mt.__unm=mt.__mul mt.__div=mt.__mul
game=node() workspace=game.Workspace
Enum=node() Vector3=node() Vector2=node() local instances={}
-- Axis fields default to zero on vectors. Keyboard keys still need distinct identities.
Enum.KeyCode.X=node() Enum.KeyCode.Y=node() Enum.KeyCode.Z=node()
Instance={new=function(class)
    local instance=node({ClassName=class})
    table.insert(instances,instance)
    return instance
end}
CFrame=node() UDim2=node() UDim=node() Color3=node() BrickColor=node() TweenInfo=node() RaycastParams=node()
task={spawn=none,defer=none,delay=none,wait=error} warn=print
methods.GetPropertyChangedSignal=function()return node()end
UDim2.new=function()return node({X=node(),Y=node()})end

-- Retain render bindings so tests can drive the actual emote lifecycle.
local renderBindings={}
game.RunService.BindToRenderStep=function(_,name,_,fn) renderBindings[name]=fn end
game.RunService.UnbindFromRenderStep=function(_,name) renderBindings[name]=nil end
