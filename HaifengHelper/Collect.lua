-- HaifengHelper. Only documented Lua queries. No outgoing messages or hardware actions.
local _, H = ...
local fmt, join = string.format, table.concat
local function call(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a,b,c,d,e,f,g,h,i,j,k,l = pcall(fn, ...)
    if ok then return a,b,c,d,e,f,g,h,i,j,k,l end
    return nil
end

local function clean(s)
    return (tostring(s or ""):gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")
        :gsub("|T.-|t",""):gsub("|A.-|a",""):gsub("|H.-|h(.-)|h","%1")
        :gsub("[%c|]", " "):gsub(" +"," "):gsub("^%s+",""):gsub("%s+$",""))
end
local function val(n) return n ~= nil and tostring(n) or "?" end
local function pct(n) return type(n)=="number" and fmt("%.2f%%", n) or "?" end
local function add(out, s) out[#out+1] = s end
local function list(out, s) add(out, "- "..s) end
local function heading(out, s) add(out, "### "..s) end
local function identity()
    local name, realm = call(UnitName, "player")
    if not realm or realm=="" then realm = call(GetRealmName) end
    if not name or name=="" or not realm or realm=="" then return end
    return clean(name).."-"..clean(realm)
end
H.identity = identity
local function profile(out)
    local race = call(UnitRace, "player")
    local class = call(UnitClass, "player")
    local side, faction = call(UnitFactionGroup, "player")
    local xp, cap = call(UnitXP, "player"), call(UnitXPMax, "player")
    local zone, sub = call(GetZoneText),call(GetSubZoneText)
    local version, build, _, api = call(GetBuildInfo)
    list(out, fmt("%s 级  %s%s  %s  ·  %s %s", val(call(UnitLevel,"player")),
        clean(race),clean(class),clean(faction or side),clean(zone),clean(sub)))
    if xp and cap and cap>0 then
        list(out, fmt("经验 %d / %d（%.1f%%）  距升级 %d  休息经验池 %d",
            xp,cap,100*xp/cap,math.max(0,cap-xp),call(GetXPExhaustion) or 0))
    end
    local m=call(GetMoney)
    if m then list(out,fmt("随身金币 %d 金 %d 银 %d 铜",math.floor(m/10000),math.floor(m/100)%100,m%100)) end
    local mana=call(UnitPowerMax,"player",0) or call(UnitManaMax,"player")
    list(out,"生命上限 "..val(call(UnitHealthMax,"player")).."  法力上限 "..val(mana))
    local a={}
    for i, label in ipairs({"力量","敏捷","耐力","智力","精神"}) do
        local base,eff=call(UnitStat,"player",i)
        add(a,label.." "..val(eff or base))
    end
    list(out,join(a,"  "))
    local dmg={}
    for i,school in ipairs({"物理","神圣","火焰","自然","冰霜","暗影","奥术"}) do
        if i>1 then
            local n=call(GetSpellBonusDamage,i)
            if n then add(dmg,school.." "..n) end
        end
    end
    if #dmg>0 then list(out,"法伤  "..join(dmg,"  ")) end
    local crit=call(GetSpellCritChance,5)
    local hit=call(GetSpellHitModifier)
    if crit or hit then list(out,"冰霜暴击 "..pct(crit).."  法术命中修正 "..pct(hit).."（接口值，可能不含天赋）") end
    local atk,pos,neg=call(UnitAttackPower,"player")
    if atk then list(out,"近战攻强 "..(atk+(pos or 0)+(neg or 0)).."  近战暴击 "..pct(call(GetCritChance))) end
    local buffs={}
    for i=1,40 do
        local aura=call(C_UnitAuras and C_UnitAuras.GetBuffDataByIndex,"player",i)
        local name = aura and aura.name or call(UnitBuff,"player",i)
        if not name then break end
        add(buffs, clean(name))
    end
    if #buffs>0 then list(out,"当前增益（面板可能受影响）  "..join(buffs,"、")) end
    list(out,fmt("客户端 %s  build %s  接口 %s",val(version),val(build),val(api)))
    heading(out,"专业与生活技能")
    local learned,seen={},{}
    local function skill(name,rank,max)
        if name and rank and max and max>0 and not seen[name] then
            seen[name]=true
            add(learned,fmt("%s %s/%s",clean(name),rank,max))
        end
    end
    local professions = {call(GetProfessions)}
    for i=1,8 do
        if professions[i] then
            local name,_,rank,max=call(GetProfessionInfo,professions[i])
            skill(name,rank,max)
        end
    end
    local inSection=false
    for i=1,(call(GetNumSkillLines) or 0) do
        local name,header,_,rank,_,_,max=call(GetSkillLineInfo,i)
        if header then
            inSection=name=="专业" or name=="专业技能" or name=="辅助技能" or name=="生活技能"
                or name=="Professions" or name=="Secondary Skills"
        elseif inSection or (name and ("|附魔|裁缝|工程学|炼金术|剥皮|制皮|锻造|采矿|草药学|急救|钓鱼|烹饪|学习|"):find("|"..name.."|",1,true)) then
            skill(name,rank,max)
        end
    end
    list(out,#learned>0 and join(learned,"  ·  ") or "未读到专业。可在技能面板展开专业栏后刷新。")
end

local function talents(out)
    local group=call(GetActiveTalentGroup)
    local free=call(GetUnspentTalentPoints)
    if group or free then list(out,"当前天赋组 "..val(group).."  未用点数 "..val(free)) end
    local total=0
    local count=call(GetNumTalentTabs) or 0
    for tab=1,count do
        local a,b=call(GetTalentTabInfo,tab)
        local label=type(a)=="string" and a or type(b)=="string" and b or ("第 "..tab.." 系")
        local rows,points={},0
        for i=1,(call(GetNumTalents,tab) or 0) do
            local name,icon,tier,col,rank,max,extra=call(GetTalentInfo,tab,i)
            if type(name)=="number" and type(icon)=="string" then name,rank,max=icon,max,extra end
            if name and type(rank)=="number" and rank>0 then
                points=points+rank
                add(rows,clean(name).." "..rank.."/"..val(max))
            end
        end
        heading(out,clean(label).."  ·  "..points.." 点")
        for _,s in ipairs(rows) do list(out,s) end
        total=total+points
    end
    if count==0 or total==0 then
        list(out,"未读到已分配天赋。若已加点，请打开天赋面板，稍后刷新。")
    else
        table.insert(out,1,"- 当前启用  ·  共 "..total.." 点")
    end
end

local statNames={
    ITEM_MOD_STAMINA_SHORT="耐",ITEM_MOD_INTELLECT_SHORT="智",ITEM_MOD_SPIRIT_SHORT="精",
    ITEM_MOD_AGILITY_SHORT="敏",ITEM_MOD_STRENGTH_SHORT="力",ITEM_MOD_SPELL_POWER_SHORT="法强",
    ITEM_MOD_SPELL_DAMAGE_DONE_SHORT="法伤",ITEM_MOD_SPELL_HEALING_DONE_SHORT="治疗",
    ITEM_MOD_FROST_DAMAGE_SHORT="冰伤",ITEM_MOD_CRIT_RATING_SHORT="暴击等级",
    ITEM_MOD_HIT_RATING_SHORT="命中等级",ITEM_MOD_MANA_REGENERATION_SHORT="五回",
    ITEM_MOD_ATTACK_POWER_SHORT="攻强",ITEM_MOD_ARMOR_SHORT="护甲"
}
local qualities={[0]="灰","白","绿","蓝","紫","橙","神器","传家宝"}
local function describe(link,id,full)
    id=id or (link and link:match("item:(%d+)"))
    if not id and not link then return "空" end
    local key=link or tonumber(id)
    local name,_,rarity,ilvl,req,_,_,_,equip = call((C_Item and C_Item.GetItemInfo) or GetItemInfo,key)
    name=(link and link:match("%[(.-)%]")) or name or "未缓存"
    local parts={clean(name),"ID "..val(id)}
    if full or (equip and equip~="" and equip~="INVTYPE_BAG") then
        if rarity then add(parts,qualities[rarity] or "品质 "..rarity) end
        if ilvl then add(parts,"装等 "..ilvl) end
        if req and req>0 then add(parts,"需 "..req.." 级") end
        local enchant=link and link:match("item:%d+:(%d*)")
        if enchant then add(parts,(tonumber(enchant) or 0)>0 and ("附魔ID "..enchant) or "无永久附魔") end
        local stats=call((C_Item and C_Item.GetItemStats) or GetItemStats,key)
        local details={}
        if type(stats)=="table" then
            for k,v in pairs(stats) do
                if type(v)=="number" and v~=0 then add(details,(statNames[k] or _G[k] or k)..fmt("%+g",v)) end
            end
        end
        table.sort(details)
        if #details>0 then add(parts,join(details," ")) end
    end
    return join(parts," · ")
end

-- Keep only game item effects, not plugin-injected owner or auction information.
local function effects(out,slot)
    local tip=call(C_TooltipInfo and C_TooltipInfo.GetInventoryItem,"player",slot)
    if not tip or not tip.lines then return end
    for _,line in ipairs(tip.lines) do
        local t=clean(line.leftText)
        if t:find("^装备[:：]") or t:find("^使用[:：]") or t:find("^击中时") or t:find("^Equip:") or t:find("^Use:") then
            add(out,"  - "..t)
        end
    end
end
local function equipment(out)
    local names={"头部","颈部","肩部","衬衣","胸部","腰部","腿部","脚部","手腕","手套",
        "戒指一","戒指二","饰品一","饰品二","背部","主手","副手","远程","战袍"}
    for i,name in ipairs(names) do
        local link=call(GetInventoryItemLink,"player",i)
        local id=call(GetInventoryItemID,"player",i)
        if link or id or (i~=4 and i~=19) then
            list(out,name.."  "..describe(link,id,true))
            if link then effects(out,i) end
        end
    end
    list(out,"属性来自物品接口，可能缺少绿字、套装或随机词缀。附魔ID 只表示永久附魔栏。")
end

local function bags(out)
    local c=C_Container or {}
    local size=c.GetContainerNumSlots or GetContainerNumSlots
    if not size then list(out,"客户端未提供背包接口。") return end
    local entries,keys,slots,used,unread={},{},0,0,0
    -- On some clients slot 5 is a bank bag. Only include an extra slot if
    -- the client explicitly identifies it as equipped or as the reagent bag.
    local idx=Enum and Enum.BagIndex or {}
    local maxBag=math.max(NUM_BAG_SLOTS or 4,NUM_TOTAL_EQUIPPED_BAG_SLOTS or 0,idx.ReagentBag or 0)
    if idx.BankBag_1 and idx.BankBag_1>0 then maxBag=math.min(maxBag,idx.BankBag_1-1) end
    for bag=0,maxBag do
        local n=call(size,bag) or 0
        slots=slots+n
        local free=call(c.GetContainerNumFreeSlots or GetContainerNumFreeSlots,bag)
        local counted=0
        for slot=1,n do
            local info=call(c.GetContainerItemInfo,bag,slot)
            local link,count,id
            if type(info)=="table" then
                link,count,id=info.hyperlink,info.stackCount,info.itemID
            elseif GetContainerItemInfo then
                local _,num,_,_,_,_,item,_,_,itemID=call(GetContainerItemInfo,bag,slot)
                link,count,id=item,num,itemID
            end
            if not link then link=call(c.GetContainerItemLink or GetContainerItemLink,bag,slot) end
            id=id or (link and link:match("item:(%d+)")) or call(c.GetContainerItemID or GetContainerItemID,bag,slot)
            if link or id then
                local k=link or tostring(id)
                if not entries[k] then
                    entries[k]={num=0,desc=describe(link,id,false)}
                    add(keys,k)
                end
                entries[k].num=entries[k].num+(count or 1)
                counted=counted+1
            end
        end
        used=used+counted
        if free then unread=unread+math.max(0,n-free-counted) end
    end
    list(out,fmt("已识别 %d / %d 格  ·  %d 种（同链接合并，不含银行）",used,slots,#keys))
    if unread>0 or slots==0 then list(out,"部分背包数据未就绪，请打开背包稍后刷新。") end
    table.sort(keys,function(a,b) return entries[a].desc<entries[b].desc end)
    for _,k in ipairs(keys) do
        local e=entries[k]
        list(out,fmt("%s  × %d",e.desc,e.num))
    end
end

local function objectives(out,api,id,index)
    local rows=id and id>0 and call(api.GetQuestObjectives,id)
    if type(rows)=="table" and #rows>0 then
        for _,obj in ipairs(rows) do
            if obj.text then add(out,"  - "..(obj.finished and "已达成  " or "")..clean(obj.text)) end
        end
    else
        for j=1,call(GetNumQuestLeaderBoards,index) or 0 do
            local desc,_,done=call(GetQuestLogLeaderBoard,j,index)
            if desc then add(out,"  - "..(done and "已达成  " or "")..clean(desc)) end
        end
    end
end
local function quests(out)
    local api=C_QuestLog or {}
    local modern=api.GetInfo and api.GetNumQuestLogEntries
    local n,expected=call(modern or GetNumQuestLogEntries)
    if not n then list(out,"未读取到任务日志。") return end
    local count,completed,collapsed=0,0,false
    for i=1,n do
        local title,level,group,header,folded,done,id
        local t=modern and call(api.GetInfo,i)
        if t then
            title,level,group,header,folded,done,id=t.title,t.level,t.suggestedGroup,t.isHeader,t.isCollapsed,t.isComplete,t.questID
        else
            local a,b,_,d,e,f,g,h=call(GetQuestLogTitle,i)
            title,level,group,header,folded,done,id=a,b,d,e,f,g,h
        end
        if type(id)~="number" then id=nil end
        if header then
            if folded then collapsed=true end
            heading(out,clean(title))
        elseif title then
            count=count+1
            local finished=done==1 or done==true or (id and id>0 and call(api.IsComplete,id))
            local failed=done==-1 or (id and id>0 and call(api.IsFailed,id))
            if finished and not failed then completed=completed+1 end
            local status=failed and "失败" or finished and "可交" or "进行中"
            local party=type(group)=="number" and group>1 and (" · 建议 "..group.." 人") or ""
            list(out,fmt("[%s] %s  ·  %s%s  ·  ID %s",val(level),clean(title),status,party,val(id)))
            objectives(out,api,id,i)
        end
    end
    if collapsed or (expected and expected>count) then
        table.insert(out,1,"- 有折叠或未读取的任务。请展开任务日志的所有地区，再输入 /reload。")
    end
    table.insert(out,1,fmt("- 已读取 %d 个任务，%d 个可交。",count,completed))
end

H.tabs={"角色","天赋","装备","背包","任务"}
local readers={profile,talents,equipment,bags,quests}
local function build()
    local key=identity()
    if not key then return end
    local stamp=date("%Y-%m-%d %H:%M:%S")
    local now=call(GetServerTime) or time()
    local doc={"# "..key,"","采集时间 "..stamp.."  ·  HaifengHelper v1  ·  "..now}
    local sections={}
    for i,label in ipairs(H.tabs) do
        local rows={}
        local ok=pcall(readers[i],rows)
        if not ok then list(rows,"本栏有未能读取的字段，请检查游戏接口版本。") end
        sections[i]=rows
        add(doc,"")
        add(doc,"## "..label)
        add(doc,"")
        for _,line in ipairs(rows) do add(doc,line) end
    end
    return {key=key,stamp=stamp,sections=sections,doc=join(doc,"\n").."\n"}
end

-- A single readable UTF-8 record. Only escape characters that could change
-- the SavedVariables string literal. The desktop reader never evaluates Lua.
local escapes={["%"]="%25",["\n"]="%0A",['"']="%22",["\\"]="%5C"}
function H.capture()
    local ok,s=pcall(build)
    if not ok or not s then return false end
    if type(HaifengHelperDB)~="table" then HaifengHelperDB={} end
    HaifengHelperDB[s.key]="HF1:"..s.doc:gsub('[%%\n"\\]',escapes)
    H.snapshot=s
    return true
end
