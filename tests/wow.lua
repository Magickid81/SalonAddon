-- Strict public widget simulation; no real client or server is being tested.
CLOCK=100;NOW=1800000000;FRAME_COUNT=0;SENT={};SlashCmdList={};UISpecialFrames={}
STANDARD_TEXT_FONT="Fonts\\FRIZQT__.TTF"
local methods={}
for _,name in ipairs({"SetJustifyH","SetJustifyV","SetFont","SetTextColor","SetVertexColor","SetBackdropColor","SetBackdropBorderColor","SetBackdrop","SetFrameStrata","SetClampedToScreen","SetMovable","EnableMouse","EnableMouseWheel","RegisterForDrag","StartMoving","StopMovingOrSizing","SetAutoFocus","SetMaxLetters","SetNumeric","SetOwner","SetHyperlink","AddLine","SetAllPoints"}) do methods[name]=function() end end
function methods:SetPoint(...) self.point={...} end
function methods:GetPoint() return unpack(self.point) end
function methods:ClearAllPoints() self.point=nil end
function methods:SetSize(w,h) assert(w>0 and h>0);self.w=w;self.h=h end
function methods:SetWidth(w) assert(w>0);self.w=w end
function methods:SetHeight(h) assert(h>0);self.h=h end
function methods:GetWidth() return self.w or 100 end
function methods:GetHeight() return self.h or 100 end
function methods:SetScale(value) self.scale=value end
function methods:SetTexture(value) self.texture=value end
function methods:SetText(value)
    local old=self.text;self.text=tostring(value or "")
    if old~=self.text and self.scripts.OnTextChanged then self.scripts.OnTextChanged(self) end
end
function methods:GetText() return self.text or "" end
function methods:GetStringHeight() return #self:GetText()/60*15 end
function methods:SetScript(name,fn) self.scripts[name]=fn end
function methods:HookScript(name,fn) local old=self.scripts[name];self.scripts[name]=function(...) if old then old(...) end;fn(...) end end
function methods:Show() local old=self.shown;self.shown=true;if not old and self.scripts.OnShow then self.scripts.OnShow(self) end end
function methods:Hide() local old=self.shown;self.shown=false;if self.kind=="EditBox" then self.focus=false end;if old and self.scripts.OnHide then self.scripts.OnHide(self) end end
function methods:SetShown(v) if v then self:Show() else self:Hide() end end
function methods:SetEnabled(v) self.enabled=v end
function methods:IsEnabled() return self.enabled~=false end
function methods:IsShown() return self.shown end
function methods:SetScrollChild(child) self.scrollChild=child end
function methods:ClearFocus() self.focus=false end
function methods:RegisterEvent(name) self.events[name]=true end
function methods:UnregisterEvent(name) self.events[name]=nil end
function methods:CreateFontString() return CreateFrame("FontString",nil,self) end
function methods:CreateTexture() return CreateFrame("Texture",nil,self) end
function CreateFrame(kind,name,parent,template)
    FRAME_COUNT=FRAME_COUNT+1
    local f=setmetatable({kind=kind,name=name,parent=parent,template=template,shown=true,scripts={},events={}}, {__index=methods})
    if name then _G[name]=f end
    return f
end
UIParent=CreateFrame("Frame");UIParent:SetSize(1920,1080)
Minimap=CreateFrame("Frame");GameTooltip=CreateFrame("Frame")
function UnitFullName() return "Anna","Rose" end
function GetUnitName() return "Anna Rose" end
function UnitName() return "Anna" end
function GetNormalizedRealmName() return "Realm" end
function GetRealmName() return "Realm" end
GUILD="Salon der Schwarzen Rose"
function GetGuildInfo() return GUILD,"Mitglied",4,"Realm" end
function GetNumGuildMembers() return 3 end
function GetGuildRosterInfo(i)
    local ranks={4,0,3}
    return ({"Anna Rose","Bert Rose","Cara Rose"})[i],i==2 and "Gildenmeister" or "Mitglied",ranks[i],60,"Magier","", "", "",i~=3
end
function GetGuildRosterLastOnline(i) if i==3 then return 0,2,4,0 end end
function GuildControlGetNumRanks() return 5 end
function GuildControlGetRankName(i) return i==1 and "Gildenmeister" or ("Rang "..(i-1)) end
function GetTime() return CLOCK end
function time(t) if t then return NOW+3600 end;return NOW end
function date(format,t)
    if format=="*t" then return {year=2027,month=1,day=15,hour=20,min=0} end
    if format=="%H:%M" then return "20:00" end
    return "15.01.2027 20:00"
end
function GetProfessions() return 1,nil,nil,nil,2 end
function GetProfessionInfo(index) return index==1 and "Schmiedekunst" or "Kochkunst",1,300,300,0,0,index==1 and 164 or 185 end
Enum={SendAddonMessageResult={Success=0,AddonMessageThrottle=3},GameRule={HardcoreRuleset=1,RPRuleset=2,PvPRuleset=3}}
C_GameRules={IsGameRuleActive=function(rule)return false end}
C_ChatInfo={RegisterAddonMessagePrefix=function() return 0 end,
    SendAddonMessage=function(prefix,message,channel) assert(#prefix<=16 and #message<=255);SENT[#SENT+1]={prefix,message,channel};return SEND_RESULT or 0 end}
C_GuildInfo={GuildRoster=function() end}
C_TradeSkillUI={IsTradeSkillReady=function() return true end,IsTradeSkillLinked=function() return false end,
    IsTradeSkillGuild=function() return false end,IsNPCCrafting=function() return false end,
    GetBaseProfessionInfo=function() return {professionID=164,professionName="Schmiedekunst",skillLevel=300,maxSkillLevel=300} end,
    GetAllRecipeIDs=function() return {100,101} end,
    GetRecipeInfo=function(id) return {name=id==100 and "Testschwert" or "Testhelm",learned=id==100,categoryID=id==100 and 41 or 42} end,
    GetCategoryInfo=function(id) return ({[40]={name="Schmiedekunst"},[41]={name="Waffen",parentCategoryID=40},[42]={name="Rüstung",parentCategoryID=40}})[id] end,
    GetRecipeItemLink=function(id) return "item:"..(id+1000) end,
    GetRecipeSchematic=function(id) return {outputItemID=id+1000,quantityMin=1,quantityMax=1,reagentSlotSchematics={{required=true,quantityRequired=3,reagents={{itemID=200}}}}} end}
C_Item={GetItemInfo=function(link) return "Testgegenstand",tostring(link),2,60,55,"Waffe","Schwert",1,"INVTYPE_WEAPON" end,
    GetItemIconByID=function(id) return id+10000 end,
    GetItemStats=function(link) return {ITEM_MOD_STRENGTH_SHORT=link=="item:900" and 3 or 8} end,
    GetItemCount=function(_,bank) return bank and 9 or 2 end,RequestLoadItemDataByID=function() end}
function GetInventoryItemLink(_,slot) if slot==16 then return "item:900" end end
function GetCursorInfo() end
function ClearCursor() end
function SendChatMessage() error("Visible chat is forbidden") end
function print() error("Visible output is forbidden") end
DEFAULT_CHAT_FRAME={AddMessage=function() error("Visible chat is forbidden") end}

-- Synchronously finish the same atomic scan used by the window's batched loop.
function ScanForTest()
    S.Client.refreshProfessions(S.character)
    local job=S.Client.beginProfessionScan(S.character,time())
    if not job then return false end
    local done
    repeat done=S.Client.stepProfessionScan(job,100) until done~=nil
    if done then S.Workshop.invalidateCategories(true);S.Guild.schedule(4) end
    return done
end
