local addonName, S = ...
local C,G,U=S.Client,S.Guild,S.UI
local frame=CreateFrame("Frame")
S.frame=frame
function S.status(message)
    S.notice=message;U.dirty=true
end
function S.refresh() U.dirty=true;U.badgeDirty=true end
function S.windowOpened()
    C.captureBagRecipes()
    C.refreshProfessions(S.character)
    S.Workshop.invalidateCategories(true);S.Workshop.scheduleCategoryLookup()
    if C.call(C_TradeSkillUI and C_TradeSkillUI.IsTradeSkillReady)==true then
        local info=C.call(C_TradeSkillUI.GetBaseProfessionInfo)
        local p=info and S.character.professions[info.professionID]
        if S.pendingProfessionScan or not p or (p.scannedAt or 0)==0 or p.skillVerificationVersion~=1 then S.scanAt=GetTime()+.3 end
    end
    if S.bankOpen then C.scheduleBankRecipes() end
    S.refresh()
end

function S.scan()
    if not U.frame or not U.frame:IsShown() then return false end
    C.refreshProfessions(S.character);S.Workshop.invalidateCrafts()
    local job,message=C.beginProfessionScan(S.character,time())
    if not job then S.status(message);return false end
    S.scanJob=job;job.nextAt=GetTime();S.pendingProfessionScan=false
    S.status("Erfasse "..job.profession.name.." …")
    return true
end

local function dayKey(value)
    return value.year*10000+value.month*100+value.day
end

function S.checkLoginReminders()
    if not S.ready or not S.loginReminderDeadline or GetTime()>S.loginReminderDeadline
        or GetTime()<(S.loginReminderAt or 0) or not G.key or not S.Access.can("calendarRead") then return end
    local data=S.character.guildData[G.key];data.reminders=data.reminders or {}
    local now=time();local today=date("*t",now)
    local tomorrow=date("*t",time({year=today.year,month=today.month,day=today.day+1,hour=12,min=0,sec=0}))
    local todayKey,tomorrowKey=dayKey(today),dayKey(tomorrow)
    for id,record in pairs(data.reminders) do
        if (record.expiresAt or 0)<now then data.reminders[id]=nil end
    end
    for _,event in ipairs(S.Model.events(G.profiles(),now)) do
        if event.kind=="RAID" or event.kind=="EVENT" then
            local eventKey=dayKey(date("*t",event.startAt))
            local phase=eventKey==todayKey and "today" or eventKey==tomorrowKey and "before" or nil
            if phase then
                local record=data.reminders[event.id]
                if not record or record.day~=eventKey then record={day=eventKey};data.reminders[event.id]=record end
                if not record[phase] then
                    record[phase]=true;record.expiresAt=event.startAt+172800
                    U.calendarWarning(event,phase)
                end
            end
        end
    end
end

-- Keep the existing account store for its first verified world so upgrades
-- retain every recipe and order. Other rulesets use their own local stores;
-- on-wire guild keys stay unchanged for older clients in the same guild.
local function selectWorldStore(root,scope,character)
    root.characterScopes=root.characterScopes or {}
    if scope then root.characterScopes[character]=scope
    else scope=root.characterScopes[character] end
    if not root.storageScope and scope then root.storageScope=scope end
    if root.storageScope and scope~=root.storageScope then
        root.worldStores=root.worldStores or {}
        local key=scope or "unknown"
        root.worldStores[key]=root.worldStores[key] or {}
        local store=root.worldStores[key];store.settings=root.settings
        return store
    end
    return root
end

local function login()
    SalonAddonDB=type(SalonAddonDB)=="table" and SalonAddonDB or {}
    S.db=SalonAddonDB
    S.db.settings=S.db.settings or {share=true,brightness=.025}
    if S.db.settings.share==nil then S.db.settings.share=true end
    S.db.settings.brightness=tonumber(S.db.settings.brightness) or .025
    S.db.settings.brightness=math.max(.02,math.min(.18,S.db.settings.brightness))
    S.me,S.realm=C.identity()
    if not S.me then return end
    S.ruleset=C.ruleset(S.realm);S.storageScope=C.storageScope(S.ruleset,S.realm)
    S.db=selectWorldStore(SalonAddonDB,S.storageScope,S.me)
    S.db.characters=S.db.characters or {};S.db.guilds=S.db.guilds or {}
    S.db.characters[S.me]=S.db.characters[S.me] or {professions={},guildData={}}
    S.character=S.db.characters[S.me]
    S.character.guildData=S.character.guildData or {}
    S.character.professions=S.character.professions or {}
    local registration=C.call(C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix,G.prefix)
    G.registered=registration==true or registration==0 or registration==1
    local calendarRegistration=C.call(C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix,G.calendarPrefix)
    G.calendarRegistered=calendarRegistration==true or calendarRegistration==0 or calendarRegistration==1
    C.refreshProfessions(S.character);G.context();U.minimap()
    S.Workshop.login()
    C.call(C_GuildInfo and C_GuildInfo.GuildRoster)
    S.ready=true;G.schedule(5+math.random()*30);S.Workshop.scheduleCategoryLookup()
    S.loginReminderAt=GetTime()+2;S.loginReminderDeadline=GetTime()+120
    SlashCmdList.SALONADDON=function() U.toggle() end
    SLASH_SALONADDON1="/salon"
    SLASH_SALONADDON2="/salonaddon"
end

frame:SetScript("OnEvent",function(_,event,...)
    if event=="PLAYER_LOGIN" then login();return end
    if not S.ready then return end
    if event=="CHAT_MSG_ADDON" then G.message(...)
    elseif event=="PLAYER_GUILD_UPDATE" then G.context();S.refresh()
    elseif event=="GUILD_ROSTER_UPDATE" then
        local changed=...
        if changed~=false then G.context();S.refresh() end
    elseif event=="TRADE_SKILL_SHOW" or event=="TRADE_SKILL_LIST_UPDATE" or event=="TRADE_SKILL_DATA_SOURCE_CHANGED" then
        if U.frame and U.frame:IsShown() then
            if event~="TRADE_SKILL_LIST_UPDATE" or not S.scanJob and GetTime()-(S.lastScanFinished or -100)>2 then
                S.scanAt=GetTime()+.8
            end
        else S.pendingProfessionScan=true end
    elseif event=="SKILL_LINES_CHANGED" then
        if U.frame and U.frame:IsShown() then
            C.refreshProfessions(S.character);S.Workshop.invalidateCategories(true);S.scanAt=GetTime()+1
            G.schedule(5);S.refresh()
        end
    elseif event=="BANKFRAME_OPENED" then
        S.bankOpen=true;S.character.lastBank=time()
        frame:RegisterEvent("BAG_UPDATE");C.scheduleBankRecipes();S.refresh()
    elseif event=="BANKFRAME_CLOSED" then
        S.bankOpen=false;S.bankRecipeScanAt=nil;S.bankRecipeJob=nil
        frame:UnregisterEvent("BAG_UPDATE");S.refresh()
    elseif event=="BAG_UPDATE" then
        local bag=...
        if S.bankOpen and type(bag)=="number" and bag>=6 and bag<=14 then C.scheduleBankRecipes() end
    elseif event=="UNIT_INVENTORY_CHANGED" then
        if ...=="player" and U.frame and U.frame:IsShown() then U.dirty=true end
    elseif event=="BAG_UPDATE_DELAYED" or event=="PLAYER_EQUIPMENT_CHANGED" or event=="GET_ITEM_INFO_RECEIVED" then
        if U.frame and U.frame:IsShown() then U.dirty=true end
    end
end)
frame:SetScript("OnUpdate",function(_,elapsed)
    if not S.ready then return end
    G.tick(elapsed)
    if S.loginReminderAt and GetTime()>=S.loginReminderAt then
        S.checkLoginReminders();S.loginReminderAt=nil
    end
    if S.bankOpen then C.tickBankRecipes() end
    local shown=U.frame and U.frame:IsShown()
    if shown then
        S.Workshop.tickCategoryLookup()
        local now=GetTime()
        if U.tab==8 and now>=(S.syncStatusAt or 0) then S.syncStatusAt=now+1;U.dirty=true end
        if S.scanAt and now>=S.scanAt then S.scanAt=nil;S.scan() end
        local job=S.scanJob
        if job and now>=job.nextAt then
            local done,message=C.stepProfessionScan(job,12)
            if done~=nil then
                S.scanJob=nil;S.lastScanFinished=now;S.status(message)
                if done then S.Workshop.invalidateCategories(true);G.schedule(4) end
            else job.nextAt=now+.08 end
        end
    else
        if S.scanJob or S.scanAt then S.pendingProfessionScan=true end
        S.scanAt=nil;S.scanJob=nil
    end
    if shown or U.badgeDirty then
        S.renderElapsed=(S.renderElapsed or 0)+elapsed
        if S.renderElapsed>.25 then S.renderElapsed=0;U.update() end
    end
end)
for _,event in ipairs({"PLAYER_LOGIN","PLAYER_GUILD_UPDATE","GUILD_ROSTER_UPDATE","CHAT_MSG_ADDON",
    "TRADE_SKILL_SHOW","TRADE_SKILL_LIST_UPDATE","TRADE_SKILL_DATA_SOURCE_CHANGED","SKILL_LINES_CHANGED",
    "BANKFRAME_OPENED","BANKFRAME_CLOSED","BAG_UPDATE_DELAYED","PLAYER_EQUIPMENT_CHANGED","UNIT_INVENTORY_CHANGED","GET_ITEM_INFO_RECEIVED"}) do
    frame:RegisterEvent(event)
end
