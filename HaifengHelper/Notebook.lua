-- Text comes from custom, non-executable TOC metadata. Never load the data
-- addon or interpret markup as Lua, slash commands or executable macros.
local _, H = ...
local dataAddon = "HaifengHelperNotes"
local function read(tag)
    local query = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
    if not query then return end
    local ok, value = pcall(query, dataAddon, "X-HF-"..tag)
    if ok and type(value) == "string" then
        return (value:gsub("^%s+",""):gsub("%s+$",""))
    end
end

local function parse()
    local count = tonumber(read("Lines") or "")
    if read("Format") ~= "1" or not count or count<1 or count>200 or count%1~=0 then return end
    local stamp = read("Date")
    if not stamp or stamp=="" or #stamp>60 then return end
    local map,role,total = {}, "*", 0
    for i=1,count do
        local value = read(string.format("%03d",i))
        if not value or value=="" or #value>200 or value:find("%c") then return end
        total = total + #value
        if total>24576 then return end
        if value:sub(1,1)=="@" and value:sub(2,2)~="@" then
            role = value:sub(2)
            if role=="" then return end
        else
            if value:sub(1,2)=="@@" then value=value:sub(2) end
            if not map[role] then map[role]={} end
            table.insert(map[role],value)
        end
    end
    local results={}
    for key,rows in pairs(map) do
        results[key]={text=table.concat(rows,"\n"),stamp=stamp}
    end
    return results
end

function H.loadNotebook()
    H.pages = parse()
    if type(HaifengHelperRead)~="table" then HaifengHelperRead={} end
end

function H.currentNote()
    local key = H.identity()
    local pages,backup = H.pages or {},H.notes or {}
    if pages[key] then return pages[key],"OneDrive · 角色攻略" end
    if pages["*"] then return pages["*"],"OneDrive · 通用攻略" end
    if backup[key] then return backup[key],"本地 · 角色攻略" end
    return backup["*"],"本地 · 备用攻略"
end

function H.markRead(n)
    if n and HaifengHelperRead then HaifengHelperRead.lastText=n.text end
end

function H.shouldOpen()
    local n=H.currentNote()
    return n and HaifengHelperRead and HaifengHelperRead.auto~=false
        and n.text~=HaifengHelperRead.lastText
end
