local _, S = ...
local M, C = S.Model, {}
S.Client = C

function C.call(fn, ...)
    if type(fn) ~= "function" then return nil end
    local function result(ok, ...)
        if ok then return ... end
    end
    return result(pcall(fn, ...))
end

function C.identity()
    local name=C.call(GetUnitName,"player",false)
    if not name or name=="" then
        local first,surname=C.call(UnitFullName,"player")
        if not first then first,surname=C.call(UnitName,"player") end
        name=first
        if first and surname and surname~="" and not first:find(" ",1,true) then name=first.." "..surname end
    end
    local realm=C.call(GetRealmName) or C.call(GetNormalizedRealmName) or ""
    return M.character(name),realm
end

-- Follow the native category ancestry while the owner's profession is open.
local function recipeCategory(api,id,cache)
    if not M.number(id,1,10000000) then return nil end
    if cache[id]~=nil then return cache[id] or nil end
    local path,seen={},{}
    local current=id
    while M.number(current,1,10000000) and not seen[current] and #path<6 do
        seen[current]=true
        local info=C.call(api.GetCategoryInfo,current)
        if type(info)~="table" or type(info.name)~="string" then break end
        local name=M.clean(info.name,100)
        if name~="" then table.insert(path,1,name) end
        current=info.parentCategoryID
    end
    cache[id]=#path>0 and path or false
    return cache[id] or nil
end

function C.scan(profile, now)
    local api = C_TradeSkillUI
    if not api or C.call(api.IsTradeSkillReady) ~= true
        or C.call(api.IsTradeSkillLinked) ~= false or C.call(api.IsTradeSkillGuild) ~= false
        or C.call(api.IsNPCCrafting) == true then
        return false, "Bitte dein eigenes Berufsfenster öffnen."
    end
    local info = C.call(api.GetBaseProfessionInfo)
    local ids = C.call(api.GetAllRecipeIDs)
    if type(info) ~= "table" or not M.number(info.professionID,1,100000)
        or not M.number(info.skillLevel,0,10000) or not M.number(info.maxSkillLevel,1,10000)
        or type(ids) ~= "table" or #ids == 0 or #ids > 14000 then
        return false, "Berufsdaten sind noch nicht verfügbar."
    end
    local profession = {name=M.clean(info.professionName,100),rank=info.skillLevel,
        maximum=info.maxSkillLevel,scannedAt=now,recipes={}}
    if profession.name == "" then return false, "Berufsname fehlt noch." end
    local categories={}
    for _, id in ipairs(ids) do
        local recipe = C.call(api.GetRecipeInfo, id)
        if not M.number(id,1,10000000) or type(recipe) ~= "table"
            or type(recipe.learned) ~= "boolean" or type(recipe.name) ~= "string" then
            return false, "Rezeptdaten werden geladen; bisherigen Stand behalten."
        end
        local link = C.call(api.GetRecipeItemLink, id)
        local entry={learned=recipe.learned,name=M.clean(recipe.name,160),category=recipeCategory(api,recipe.categoryID,categories),
            output=type(link)=="string" and tonumber(link:match("item:(%d+)")) or nil}
        if recipe.learned then
            local reagents,_,schematic=C.reagents(id)
            if schematic then
                entry.output=schematic.outputItemID or entry.output
                entry.quantityMin=schematic.quantityMin
                entry.quantityMax=schematic.quantityMax
            end
            entry.reagents=reagents
            entry.skillUp=recipe.canSkillUp==true and info.skillLevel<info.maxSkillLevel
        end
        profession.recipes[id]=entry
    end
    profile.professions[info.professionID] = profession
    return true, profession.name .. ": " .. #ids .. " Rezepte erfasst."
end

function C.refreshProfessions(profile)
    -- Never infer ownership from a linked profession window. GetProfessions is
    -- about the logged-in character, including a profession they just unlearned.
    if type(GetProfessions) ~= "function" or type(GetProfessionInfo) ~= "function" then return end
    local indices = {C.call(GetProfessions)}
    local owned, valid = {}, true
    for _, index in pairs(indices) do
        local name, _, rank, maximum, _, _, id = C.call(GetProfessionInfo,index)
        if not name or not id then valid=false else
            owned[id]=true
            local p=profile.professions[id]
            if p and (p.rank~=rank or p.maximum~=maximum) then
                -- A changed skill may change recipe availability. Keep positive
                -- historical information, but require a new scan for decisions.
                p.scannedAt=0
            end
        end
    end
    if valid then
        for id in pairs(profile.professions) do
            if not owned[id] then profile.professions[id]=nil end
        end
    end
end

function C.reagents(recipeID)
    local schematic = C.call(C_TradeSkillUI and C_TradeSkillUI.GetRecipeSchematic,recipeID,false)
    if not schematic or type(schematic.reagentSlotSchematics) ~= "table" then return nil end
    local quantities = {}
    for _, slot in ipairs(schematic.reagentSlotSchematics) do
        if slot.required ~= false and (slot.quantityRequired or 0) > 0 then
            if type(slot.reagents) ~= "table" or #slot.reagents ~= 1 or not slot.reagents[1].itemID then
                return nil, "Materialauswahl wird von dieser Version noch nicht unterstützt."
            end
            local itemID=slot.reagents[1].itemID
            if not M.number(itemID,1,10000000) or not M.number(slot.quantityRequired,1,100000) then return nil end
            quantities[itemID]=(quantities[itemID] or 0)+slot.quantityRequired
        end
    end
    local reagents={}
    for itemID,count in pairs(quantities) do reagents[#reagents+1]={itemID=itemID,count=count} end
    table.sort(reagents,function(a,b) return a.itemID<b.itemID end)
    return reagents,nil,schematic
end

function C.count(itemID)
    local fn=C_Item and C_Item.GetItemCount
    local bags=C.call(fn,itemID,false,false,false,false)
    -- Bank counts are only labelled as known after the player visited the bank.
    local total=S.character.lastBank and C.call(fn,itemID,true,false,true,false) or nil
    return bags,total
end

function C.itemName(id)
    local name=C.call(C_Item and C_Item.GetItemInfo,id)
    if not name then C.call(C_Item and C_Item.RequestLoadItemDataByID,id) end
    return name or ("Gegenstand #" .. id)
end

function C.query(text)
    if text:find("|Hitem:",1,true) or text:match("^item:%d+") then
        local name=C.call(C_Item and C_Item.GetItemInfo,text)
        if not name then return nil,"Gegenstand wird geladen; gleich erneut versuchen." end
        -- Name-based lookup deliberately shows all matches for user confirmation.
        -- This is not a recipe-item-to-spell database.
        name=name:gsub("^[^:]+:%s*", "")
        return name,"Rezeptgegenstand über den Namen suchen; passenden Eintrag auswählen."
    end
    return text
end

function C.parseDate(text, now)
    local day,month,year,hour,minute=text:match("^(%d%d)%.(%d%d)%.(%d%d%d%d) (%d%d):(%d%d)$")
    if not day then return nil end
    day,month,year,hour,minute=tonumber(day),tonumber(month),tonumber(year),tonumber(hour),tonumber(minute)
    if not M.number(day,1,31) or not M.number(month,1,12) or not M.number(year,2020,2100)
        or not M.number(hour,0,23) or not M.number(minute,0,59) then return nil end
    local stamp=time({year=year,month=month,day=day,hour=hour,min=minute,sec=0})
    if not stamp or stamp < now or stamp > now + 90*86400 then return nil end
    if date("%d.%m.%Y %H:%M",stamp)~=text then return nil end
    return stamp
end
