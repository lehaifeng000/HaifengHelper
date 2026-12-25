"""Offline integration test with synthetic character data. Python + lupa + PowerShell."""
from pathlib import Path
import subprocess
import shutil
import tempfile
import zipfile
from lupa.lua51 import LuaRuntime

ROOT = Path(__file__).resolve().parents[1]
MOCK = r"""
local role="示例法师"
function UnitName() return role end
function GetRealmName() return "测试服A" end
function UnitLevel() return 44 end
function UnitXP() return 400 end
function UnitXPMax() return 1000 end
function GetMoney() return 180125 end
function UnitClass() return "法师","MAGE" end
function UnitRace() return "侏儒" end
function UnitFactionGroup() return "Alliance","联盟" end
function GetBuildInfo() return "1.60.1","100","",16001 end
function GetSpellBonusDamage(i) if i==5 then return 99 end return 40 end
function GetSpellCritChance() return 9.25 end
function GetNumSkillLines() return 2 end
function GetSkillLineInfo(i)
    if i==1 then return "专业",true end
    return "裁缝",false,false,245,0,0,300
end
function GetNumTalentTabs() return 1 end
function GetTalentTabInfo() return "冰霜",1,5 end
function GetNumTalents() return 2 end
function GetTalentInfo(i,j)
    if j==1 then return "强化寒冰箭",0,1,2,5,5 end
    return "未学习",0,1,1,0,3
end
function GetInventoryItemLink(unit,slot)
    if slot==16 then return "|cff123456|Hitem:777:123:0|h[测试杖]|h|r" end
end
function GetItemInfo() return "测试物品",nil,3,50,44,"武器","法杖",1,"INVTYPE_WEAPON" end
function GetItemStats() return {ITEM_MOD_INTELLECT_SHORT=8} end
C_TooltipInfo={GetInventoryItem=function() return {lines={{leftText="装备：测试法伤加成"}}} end}
Enum={BagIndex={ReagentBag=5,BankBag_1=6}}
C_Container={
  GetContainerNumSlots=function(b) if b==0 or b==5 then return 2 end return 0 end,
  GetContainerItemInfo=function(b,s)
     if b==0 then return {hyperlink="|Hitem:12:0|h[泉水]|h",itemID=12,stackCount=s*5} end
     if b==5 and s==1 then return {hyperlink="|Hitem:20:0|h[矿石]|h",itemID=20,stackCount=4} end
  end
}
C_QuestLog={
  GetNumQuestLogEntries=function() return 2,2 end,
  GetInfo=function(i)
    if i==1 then return {title="测试区",isHeader=true,isCollapsed=true} end
    return {title="测试 1% %0A ' \\ \"",level=44,questID=99}
  end,
  IsComplete=function() return true end,
  GetQuestObjectives=function() return {{text="击败 1/1",finished=true}} end
}
date=function() return "2026-01-02 18:00:00" end
GetServerTime=function() return 1767350000 end
function legacy()
    role="示例猎人"
    C_Container=nil
    C_QuestLog=nil
    GetContainerNumSlots=function(i) return i==0 and 2 or 0 end
    GetContainerItemInfo=function() return 0,3,false,nil,nil,nil,"|Hitem:88:0|h[面包]|h",nil,nil,88 end
    GetNumQuestLogEntries=function() return 1,1 end
    GetQuestLogTitle=function() return "测试旧接口",10,nil,2,false,false,0,122 end
    GetNumQuestLeaderBoards=function() return 1 end
    GetQuestLogLeaderBoard=function() return "摘花 1/3",nil,false end
    GetTalentInfo=function() return 122,"测试天赋",32,1,1,1,5 end
end
SlashCmdList={} UISpecialFrames={}
local proto={}
local function empty() end
local function mock() return setmetatable({},{__index=function(t,k) return proto[k] or empty end}) end
proto.CreateFontString=mock
proto.CreateTexture=mock
proto.GetStringHeight=function() return 15 end
proto.SetScript=function(self,k,v) self[k]=v end
proto.IsShown=function() return false end
function CreateFrame()
    local f=mock()
    if not events then events=f end
    return f
end
print=function() end
"""
def load_addon(path):
    l = LuaRuntime(unpack_returned_tuples=True)
    l.execute(MOCK)
    l.execute('H={}')
    for line in (path/'HaifengHelper.toc').read_text('utf-8').splitlines():
        if line.endswith('.lua'):
            l.execute((path/line).read_text('utf-8'), 'HaifengHelper', l.globals().H)
    return l

def main(temp):
    game=temp/'游戏 目录'
    drive=temp/'OneDrive'
    local=temp/'本地'
    save=game/'WTF'/'Account'/'mock'/'SavedVariables'/'HaifengHelper.lua'
    save.parent.mkdir(parents=True)
    (game/'Interface').mkdir()
    drive.mkdir()
    addon=game/'Interface'/'AddOns'/'HaifengHelper'
    notes=drive/'笔记'/'娱乐'/'魔兽'/'法师'/'HaifengHelper'
    def sync(mode='Once',ok=True):
        result=subprocess.run([shutil.which('pwsh') or 'powershell.exe','-NoProfile','-NonInteractive',
            '-File',str(ROOT/'Bridge.ps1'),'-Mode',mode,'-Game',str(game),'-Drive',str(drive),
            '-LocalRoot',str(local)],capture_output=True)
        assert (result.returncode==0)==ok, (result.stdout.decode(errors='replace'),result.stderr.decode(errors='replace'))
    sync('Install')
    with zipfile.ZipFile(notes/'HaifengHelper-1.0.0.zip') as z:
        assert z.testzip() is None and len(z.namelist())==10
    l=load_addon(addon)
    l.execute('events:OnEvent("PLAYER_LOGIN")')
    for tab in ('','gear','quest','talent','bag','stats','save'):
        l.globals().SlashCmdList.HAIFENGHELPER(tab)
    l.execute('events:OnEvent("PLAYER_LOGOUT")')
    doc=l.globals().H.snapshot.doc
    for word in ('强化寒冰箭 5/5','冰霜 99','9.25%','附魔ID 123','智+8','装备：测试法伤加成','泉水','× 15','矿石',
                 '可交','击败 1/1','折叠','裁缝 245/300','40.0%'):
        assert word in doc,(word,doc)
    assert '未能读取' not in doc and '未学习' not in doc
    l.execute('legacy(); events:OnEvent("PLAYER_LOGOUT")')
    alt=l.globals().H.snapshot.doc
    for word in ('面包','× 6','测试旧接口','摘花 1/3','测试天赋 1/5'):
        assert word in alt,(word,alt)
    assert '未能读取' not in alt
    data='HaifengHelperDB = {\n'
    for key,text in l.globals().HaifengHelperDB.items():
        data+=f'["{key}"] = "{text}",\n'
    data+='}\n'
    save.write_text(data,encoding='utf-8')
    sync()
    exported=notes/'角色快照'/'示例法师-测试服A.md'
    assert exported.read_text('utf-8')==doc
    assert (notes/'角色快照'/'示例猎人-测试服A.md').read_text('utf-8')==alt
    mt=exported.stat().st_mtime_ns
    msg='# 测试\n中文 "引号" \\ % : |Tfake|t \n" }; injected=true; --\n/run test()'
    (notes/'建议.md').write_text(msg,encoding='utf-8')
    personal=notes/'角色建议'/'示例法师-测试服A.md'
    personal.write_text('单人任务建议',encoding='utf-8')
    sync('Install')
    assert mt==exported.stat().st_mtime_ns
    n=load_addon(addon)
    assert n.globals().injected is None
    assert n.globals().H.notes['*'].text==msg
    assert n.globals().H.notes['示例法师-测试服A'].text=='单人任务建议'
    n.globals().SlashCmdList.HAIFENGHELPER('')
    save.write_text(data.replace('1767350000','1667350000'),encoding='utf-8')
    sync()
    assert exported.read_text('utf-8')==doc
    save.write_text(data[:-3],encoding='utf-8')
    sync(ok=False)
    assert exported.read_text('utf-8')==doc
    save.write_text(data.replace('1767350000','1867350000'),encoding='utf-8')
    personal.write_text('x'*26000,encoding='utf-8')
    sync(ok=False)
    assert '1867350000' in exported.read_text('utf-8')
    assert load_addon(addon).globals().H.notes['示例法师-测试服A'].text=='单人任务建议'
    print('PASS: Lua 5.1, panel, both API variants, two characters, installer, backup, bidirectional sync, invalid files, inert text')
if __name__=='__main__':
    with tempfile.TemporaryDirectory() as d:
        main(Path(d))
