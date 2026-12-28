-- Inject an executor-style local disk into the mock. Keep lengths for data
-- parts, and the actual checkpoint tables for simulated reloads.
local night={time=1,checkpoints={},length={},count=0,revision=0}
os={clock=function()return night.time end,time=function()return 1700000000+math.floor(night.time) end}
function writefile(file,data)
    if file:find("part_") then night.length[file]=#data else night[file]=data end
end
function appendfile(file,data)
    if file:find("part_") then night.length[file]+=#data else night[file]..=data end
end
function readfile(file)return assert(night[file])end
HttpService.JSONEncode=function(_,data)
    if data.rev then
        local id="rev"..data.rev
        night.checkpoints[id]=table.clone(data)
        return id
    end
    if data.k=="tracks" then night.count+=#data.d end
    return string.rep("a",data.k=="frame" and 1400 or data.k=="tracks" and 440 or 100)
end
HttpService.JSONDecode=function(_,key)return night.checkpoints[key]end
game.PlaceId,game.JobId=77,"session-night"
