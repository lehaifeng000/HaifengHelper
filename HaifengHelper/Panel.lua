local _, H = ...
local accent, muted, gold = "|cff72ded0","|cff9bb6bf","|cffffd583"
local function say(s) print(accent.."HaifengHelper|r  "..s) end
local function plain(s) return (s:gsub("|","||")) end
local window,scroller,sheet,status,subhead
local buttons,lines={},{}
local chosen=0

local note=H.currentNote
local function text(parent,font,s,x,y)
    local f=parent:CreateFontString(nil,"OVERLAY",font)
    f:SetPoint("TOPLEFT",x,y)
    f:SetText(s)
    return f
end
local function rect(parent,x,y,w,h,r,g,b,a)
    local t=parent:CreateTexture(nil,"BACKGROUND")
    t:SetPoint("TOPLEFT",x,y)
    t:SetSize(w,h)
    t:SetColorTexture(r,g,b,a)
    return t
end
local function btn(parent,x,y,w,label,click)
    local b=CreateFrame("Button",nil,parent,"UIPanelButtonTemplate")
    b:SetPoint("TOPLEFT",x,y)
    b:SetSize(w,26)
    b:SetText(label)
    b:SetScript("OnClick",click)
    return b
end
local function render(index)
    chosen=index
    local s=H.snapshot
    local n,scope=note()
    local source={}
    local meta
    if index==0 then
        for line in ((n and n.text or "暂时没有建议。").."\n"):gmatch("([^\n]*)\n") do
            source[#source+1]=line
        end
        meta=scope.."   /   "..(n and n.stamp or "未同步")
    elseif s then
        source=s.sections[index]
        meta=s.key.."   /   本次采集 "..s.stamp
    else
        source={"角色还没加载完，请稍后点击「重新采集」。"}
        meta="正在等待角色数据"
    end
    subhead:SetText(muted..plain(meta).."|r")
    for i=0,#H.tabs do
        local b=buttons[i]
        b.label:SetText((i==index and accent or muted)..b.title.."|r")
        b.underline:SetShown(i==index)
    end
    local y=4
    for i,line in ipairs(source) do
        local row=lines[i]
        if not row then
            row=sheet:CreateFontString(nil,"OVERLAY","GameFontHighlight")
            row:SetJustifyH("LEFT")
            row:SetJustifyV("TOP")
            row:SetWidth(538)
            row:SetSpacing(3)
            row:SetWordWrap(true)
            if row.SetNonSpaceWrap then row:SetNonSpaceWrap(true) end
            lines[i]=row
        end
        row:ClearAllPoints()
        local indent=line:match("^  %- ") and 18 or 0
        if line:match("^#+ ") then
            y=y+7
            line=gold..plain((line:gsub("^#+ ",""))).."|r"
        elseif line:match("^%s*%- ") then
            line=accent.."•  |r"..plain((line:gsub("^%s*%- ","")))
        else
            line=plain(line)
        end
        row:SetPoint("TOPLEFT",sheet,"TOPLEFT",indent,-y)
        row:SetWidth(538-indent)
        row:SetText(line)
        row:Show()
        y=y+math.max(row:GetStringHeight(),5)+8
    end
    for i=#source+1,#lines do lines[i]:Hide() end
    sheet:SetHeight(math.max(y+8,330))
    scroller:SetVerticalScroll(0)
    status:SetText(muted.."新攻略在启动游戏时读取   ·   /hf auto 切换新攻略自动显示|r")
    if index==0 then H.markRead(n) end
end
local function refresh()
    local ok=H.capture()
    render(chosen)
    status:SetText(ok and accent.."已在游戏内更新。输入 /reload 后，同步工具才能读取。|r"
        or gold.."采集未完成，请稍等几秒再试。|r")
end
local function create()
    local f=CreateFrame("Frame","HaifengHelperNotebook",UIParent)
    window=f
    f:SetSize(626,510)
    f:SetPoint("CENTER")
    f:SetFrameStrata("DIALOG")
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:SetMovable(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart",f.StartMoving)
    f:SetScript("OnDragStop",f.StopMovingOrSizing)
    local base=f:CreateTexture(nil,"BACKGROUND",nil,-5)
    base:SetAllPoints()
    base:SetColorTexture(.036,.067,.084,.98)
    rect(f,0,0,626,3,.38,.88,.80,1)
    rect(f,0,-98,626,1,.25,.40,.42,1)
    rect(f,0,-463,626,1,.17,.29,.33,1)
    text(f,"GameFontNormalLarge",accent.."HaifengHelper|r    冒险手记",22,-17)
    subhead=text(f,"GameFontHighlightSmall","",23,-44)
    local close=CreateFrame("Button",nil,f,"UIPanelCloseButton")
    close:SetPoint("TOPRIGHT",-4,-6)
    close:SetScript("OnClick",function() f:Hide() end)
    if UISpecialFrames then table.insert(UISpecialFrames,"HaifengHelperNotebook") end
    for i=0,#H.tabs do
        local idx=i
        local b=CreateFrame("Button",nil,f)
        buttons[i]=b
        b:SetSize(90,32)
        b:SetPoint("TOPLEFT",17+98*i,-65)
        b.title=i==0 and "最新建议" or H.tabs[i]
        b.label=b:CreateFontString(nil,"OVERLAY","GameFontNormal")
        b.label:SetPoint("CENTER")
        b.underline=rect(b,5,-30,80,3,.39,.87,.79,1)
        b:SetHighlightTexture("Interface\\Buttons\\UI-Listbox-Highlight2")
        b:SetScript("OnClick",function() render(idx) end)
    end
    scroller=CreateFrame("ScrollFrame",nil,f,"UIPanelScrollFrameTemplate")
    scroller:SetPoint("TOPLEFT",25,-112)
    scroller:SetPoint("BOTTOMRIGHT",-46,58)
    sheet=CreateFrame("Frame",nil,scroller)
    sheet:SetSize(543,340)
    scroller:SetScrollChild(sheet)
    scroller:EnableMouseWheel(true)
    scroller:SetScript("OnMouseWheel",function(frame,delta)
        frame:SetVerticalScroll(math.max(0,math.min(frame:GetVerticalScrollRange(),frame:GetVerticalScroll()-delta*48)))
    end)
    status=text(f,"GameFontHighlightSmall","",22,-480)
    status:SetWidth(465)
    status:SetJustifyH("LEFT")
    btn(f,501,-473,105,"重新采集",refresh)
end

local function open(index)
    if not window then create() end
    H.capture()
    window:Show()
    render(index or 0)
end
SLASH_HAIFENGHELPER1="/hf"
SLASH_HAIFENGHELPER2="/haifenghelper"
SlashCmdList.HAIFENGHELPER=function(msg)
    msg=(msg or ""):lower():match("^%s*(.-)%s*$")
    if msg=="status" then
        local n,scope=note()
        say(scope.."  "..(n and plain(n.stamp) or "无版本").."   自动弹窗"..(HaifengHelperRead.auto==false and "关闭" or "开启"))
        if not H.pages then
            say("没有读到有效的 HaifengHelperNotes.toc。请检查目录连接和本机文件，完全重启游戏后再试。")
        end
    elseif msg=="auto" then
        HaifengHelperRead.auto=HaifengHelperRead.auto==false
        say(HaifengHelperRead.auto and "有新攻略时自动打开。" or "已关闭自动弹窗，输入 /hf 随时查看。")
    elseif msg=="save" then
        if H.capture() then say("快照已采集，请再输入 /reload 写入磁盘。")
        else say("暂时无法采集，请稍后再试。") end
    elseif msg=="" and window and window:IsShown() then window:Hide()
    else open(({stats=1,talent=2,gear=3,bag=4,quest=5})[msg] or 0) end
end
local events=CreateFrame("Frame")
local function showNew()
    if not H.shouldOpen() then return end
    if InCombatLockdown and InCombatLockdown() then
        events:RegisterEvent("PLAYER_REGEN_ENABLED")
        return
    end
    if window and window:IsShown() then return end
    open(0)
end
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_LOGOUT")
events:SetScript("OnEvent",function(_,ev)
    if ev=="PLAYER_LOGOUT" then H.capture() return end
    if ev=="PLAYER_REGEN_ENABLED" then
        events:UnregisterEvent(ev)
        showNew()
        return
    end
    H.loadNotebook()
    local n,scope=note()
    say((n and (scope.."  "..plain(n.stamp).."   ") or "").."输入 /hf 查看。")
    local function ready()
        if H.shouldOpen() then showNew() else H.capture() end
    end
    if C_Timer and C_Timer.After then C_Timer.After(3,ready) else ready() end
end)
