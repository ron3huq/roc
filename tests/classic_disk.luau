local disk57={files={},encoded={},rows={},time=90}
os={clock=function()return disk57.time end,time=function()return 1700000000 end}
function writefile(file,data)
    if disk57.fail then error("disk full") end
    disk57.files[file]=data
end
function appendfile(file,data)
    if disk57.fail then error("disk full") end
    disk57.files[file]..=data
end
function readfile(file)return assert(disk57.files[file])end
HttpService.JSONEncode=function(_,row)
    if row.k then disk57.rows[row.k]=row end
    local id=tostring(#disk57.encoded+1)
    table.insert(disk57.encoded,table.clone(row))
    return id
end
HttpService.JSONDecode=function(_,id)return assert(disk57.encoded[tonumber(id)])end
