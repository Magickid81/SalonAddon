local addonName, S = ...
local C,G,U=S.Client,S.Guild,S.UI
local frame=CreateFrame("Frame")
S.frame=frame
function S.status(message)
    S.notice=message;U.dirty=true
end
function S.refresh() U.dirty=true;U.badgeDirty=true end
function S.scan()
    C.refreshProfessions(S.character)
    local ok,message=C.scan(S.character,time());S.status(message)
    if ok then G.schedule(4) end
    return ok
end

local function login()
    SalonAddonDB=type(SalonAddonDB)=="table" and SalonAddonDB or {}
    S.db=SalonAddonDB
    S.db.settings=S.db.settings or {share=true,brightness=.025}
    if S.db.settings.share==nil then S.db.settings.share=true end
    S.db.settings.brightness=tonumber(S.db.settings.brightness) or .025
    S.db.settings.brightness=math.max(.02,math.min(.18,S.db.settings.brightness))
    S.db.characters=S.db.characters or {};S.db.guilds=S.db.guilds or {}
    S.me,S.realm=C.identity()
    if not S.me then return end
    S.db.characters[S.me]=S.db.characters[S.me] or {professions={},guildData={}}
    S.character=S.db.characters[S.me]
    S.character.guildData=S.character.guildData or {}
    S.character.professions=S.character.professions or {}
    local registration=C.call(C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix,G.prefix)
    G.registered=registration==true or registration==0 or registration==1
    C.refreshProfessions(S.character);G.context();U.minimap()
    S.Workshop.login()
    C.call(C_GuildInfo and C_GuildInfo.GuildRoster)
    S.ready=true;G.schedule(5+math.random()*30)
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
        S.scanAt=GetTime()+.8
    elseif event=="SKILL_LINES_CHANGED" then
        C.refreshProfessions(S.character);S.scanAt=GetTime()+1;G.schedule(5);S.refresh()
    elseif event=="BANKFRAME_OPENED" then
        S.character.lastBank=time();S.refresh()
    elseif event=="UNIT_INVENTORY_CHANGED" then
        if ...=="player" then S.refresh() end
    elseif event=="BAG_UPDATE_DELAYED" or event=="PLAYER_EQUIPMENT_CHANGED" or event=="GET_ITEM_INFO_RECEIVED" then S.refresh() end
end)
frame:SetScript("OnUpdate",function(_,elapsed)
    if not S.ready then return end
    G.tick(elapsed)
    if S.scanAt and GetTime()>=S.scanAt then S.scanAt=nil;S.scan() end
    S.renderElapsed=(S.renderElapsed or 0)+elapsed
    if S.renderElapsed>.25 then S.renderElapsed=0;U.update() end
end)
for _,event in ipairs({"PLAYER_LOGIN","PLAYER_GUILD_UPDATE","GUILD_ROSTER_UPDATE","CHAT_MSG_ADDON",
    "TRADE_SKILL_SHOW","TRADE_SKILL_LIST_UPDATE","TRADE_SKILL_DATA_SOURCE_CHANGED","SKILL_LINES_CHANGED",
    "BANKFRAME_OPENED","BAG_UPDATE_DELAYED","PLAYER_EQUIPMENT_CHANGED","UNIT_INVENTORY_CHANGED","GET_ITEM_INFO_RECEIVED"}) do
    frame:RegisterEvent(event)
end
