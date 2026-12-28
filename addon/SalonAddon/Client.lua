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
    local realm=C.call(GetRealmName)
    if issecretvalue and issecretvalue(realm) or type(realm)~="string" or realm=="" then
        realm=C.call(GetNormalizedRealmName)
    end
    if issecretvalue and issecretvalue(realm) or type(realm)~="string" then realm="" end
    return M.character(name),realm
end

-- Forever can return an empty realm name or a changing shard name. The actual
-- game rules identify its shared world more reliably than the display name.
function C.ruleset(realm)
    local rules=Enum and Enum.GameRule
    local active=C_GameRules and C_GameRules.IsGameRuleActive
    if type(rules)=="table" and type(active)=="function" and (rules.HardcoreRuleset~=nil or rules.RPRuleset~=nil or rules.PvPRuleset~=nil) then
        local function gameRule(key)
            if rules[key]==nil then return false end
            local value=C.call(active,rules[key])
            if issecretvalue and issecretvalue(value) or type(value)~="boolean" then return nil end
            return value
        end
        local hardcore,rp,pvp=gameRule("HardcoreRuleset"),gameRule("RPRuleset"),gameRule("PvPRuleset")
        if hardcore==true then return "hardcore" end
        if hardcore~=nil and rp~=nil and pvp~=nil then
            if rp and pvp then return "rppvp" end
            if rp then return "rp" end
            if pvp then return "pvp" end
            return "normal"
        end
    end
    local name=type(realm)=="string" and realm:lower():gsub("[%s_%-]","") or ""
    if name:find("hardcore",1,true) then return "hardcore" end
    if name:match("rppvp%d*$") or name:match("roleplaypvp%d*$") then return "rppvp" end
    if name:match("pvp%d*$") then return "pvp" end
    if name:match("rp%d*$") or name:find("roleplay",1,true) then return "rp" end
    if name:match("pve%d*$") or name=="normal" then return "normal" end
end

function C.storageScope(ruleset,realm)
    local world=ruleset
    if not world and type(realm)=="string" then
        local name=realm:lower():gsub("[%s_%-]","")
        if name~="" then world="realm:"..name end
    end
    if world then return tostring(C.call(GetCurrentRegion) or "EU").."@"..world end
end

-- Follow the native category ancestry when the client has category data.
local function recipeCategory(api,id,cache)
    if not M.number(id,1,10000000) then return nil end
    if cache[id]~=nil then return cache[id] or nil end
    local path,seen={},{}
    local current=id
    while M.number(current,1,10000000) and not seen[current] and #path<6 do
        seen[current]=true
        local info=C.call(api.GetCategoryInfo,current)
        if type(info)~="table" or type(info.name)~="string" then
            cache[id]=false
            return nil
        end
        local name=M.clean(info.name,100)
        if name~="" then table.insert(path,1,name) end
        current=info.parentCategoryID
    end
    if M.number(current,1,10000000) then path={} end
    cache[id]=#path>0 and path or false
    return cache[id] or nil
end

-- Recipe IDs can sometimes be resolved even without an open profession.
-- Only category metadata is read here; knowledge and skill are untouched.
function C.lookupRecipeCategory(id,cache)
    local api=C_TradeSkillUI
    if not api then return nil end
    local info=C.call(api.GetRecipeInfo,id)
    if type(info)~="table" or info.recipeID and info.recipeID~=id then return nil end
    return recipeCategory(api,info.categoryID,cache)
end

local function ownProfessionInfo(api)
    if not api or C.call(api.IsTradeSkillReady)~=true
        or C.call(api.IsTradeSkillLinked)~=false or C.call(api.IsTradeSkillGuild)~=false
        or C.call(api.IsNPCCrafting)==true then return nil end
    return C.call(api.GetBaseProfessionInfo)
end

function C.beginProfessionScan(profile,now)
    local api=C_TradeSkillUI
    local info=ownProfessionInfo(api)
    if not info then return nil,"Bitte dein eigenes Berufsfenster öffnen." end
    local ids=C.call(api.GetAllRecipeIDs)
    if type(info)~="table" or not M.number(info.professionID,1,100000)
        or not M.number(info.skillLevel,0,10000) or not M.number(info.maxSkillLevel,1,10000)
        or type(ids)~="table" or #ids==0 or #ids>14000 then
        return nil,"Berufsdaten sind noch nicht verfügbar."
    end
    local profession={name=M.clean(info.professionName,100),rank=info.skillLevel,
        maximum=info.maxSkillLevel,scannedAt=now,skillVerificationVersion=1,recipes={}}
    if profession.name=="" then return nil,"Berufsname fehlt noch." end
    return {profile=profile,pid=info.professionID,profession=profession,ids=ids,index=1,categories={}}
end

function C.stepProfessionScan(job,maxRows)
    local api=C_TradeSkillUI
    local info=ownProfessionInfo(api)
    local profession=job.profession
    if type(info)~="table" or info.professionID~=job.pid or info.skillLevel~=profession.rank
        or info.maxSkillLevel~=profession.maximum then
        return false,"Berufsfenster gewechselt; bisherigen Datenstand behalten."
    end
    local deadline=debugprofilestop and debugprofilestop()+1.5
    for i=job.index,math.min(#job.ids,job.index+maxRows-1) do
        local id=job.ids[i]
        local recipe=C.call(api.GetRecipeInfo,id)
        if not M.number(id,1,10000000) or type(recipe)~="table"
            or type(recipe.learned)~="boolean" or type(recipe.name)~="string" then
            return false,"Rezeptdaten werden geladen; bisherigen Stand behalten."
        end
        local link=C.call(api.GetRecipeItemLink,id)
        local entry={learned=recipe.learned,name=M.clean(recipe.name,160),category=recipeCategory(api,recipe.categoryID,job.categories),
            output=type(link)=="string" and tonumber(link:match("item:(%d+)")) or nil}
        if recipe.learned then
            local reagents,_,schematic=C.reagents(id)
            if schematic then
                entry.output=schematic.outputItemID or entry.output
                entry.quantityMin=schematic.quantityMin
                entry.quantityMax=schematic.quantityMax
            end
            entry.reagents=reagents
            local trivial=Enum and Enum.TradeskillRelativeDifficulty and Enum.TradeskillRelativeDifficulty.Trivial or 3
            local limit=recipe.maxTrivialLevel
            entry.skillVerified=true
            entry.skillUp=recipe.canSkillUp==true and recipe.disabled~=true
                and recipe.relativeDifficulty~=trivial and info.skillLevel<info.maxSkillLevel
                and (type(limit)~="number" or limit<=0 or info.skillLevel<limit)
        end
        profession.recipes[id]=entry;job.index=i+1
        if deadline and debugprofilestop()>=deadline then break end
    end
    if job.index<=#job.ids then return nil end
    job.profile.professions[job.pid]=profession
    return true,profession.name..": "..#job.ids.." Rezepte erfasst."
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

local recipeProfessions={[1]=165,[2]=197,[3]=202,[4]=164,[5]=185,[6]=171,[7]=129,[8]=333,[9]=356,[10]=755,[11]=773}
local function readable(value)
    return not issecretvalue or not issecretvalue(value)
end

local professionNames={
    [164]={"Schmiedekunst","Blacksmithing"},[165]={"Lederverarbeitung","Leatherworking"},
    [171]={"Alchemie","Alchemy"},[182]={"Kräuterkunde","Herbalism"},[185]={"Kochkunst","Cooking"},
    [186]={"Bergbau","Mining"},[197]={"Schneiderei","Tailoring"},[202]={"Ingenieurskunst","Engineering"},
    [129]={"Erste Hilfe","First Aid"},[333]={"Verzauberkunst","Enchanting"},[356]={"Angeln","Fishing"},
    [755]={"Juwelenschleifen","Jewelcrafting"},[773]={"Inschriftenkunde","Inscription"},
}

-- Only called for the selected recipe scroll while Salon is open. The native
-- tooltip can establish the profession skill requirement; other prerequisites
-- (such as reputation and specialization) cannot be inferred for a guildmate.
function C.recipeRequirement(item)
    if not item or not item.itemID then return nil end
    local professionID=item.recipe and item.recipe.professionID or item.professionID
    local key=tostring(item.itemID)..":"..tostring(professionID or 0)
    C.recipeRequirements=C.recipeRequirements or {}
    local now=GetTime();local cached=C.recipeRequirements[key]
    if cached and (cached.value or now<cached.retryAt) then return cached.value end
    local data=C.call(C_TooltipInfo and C_TooltipInfo.GetItemByID,item.itemID)
    local result
    local expected=professionNames[professionID] or {}
    local lines=readable(data) and type(data)=="table" and data.lines or nil
    if not readable(lines) or type(lines)~="table" then lines={} end
    for _,line in ipairs(lines) do
        local value=readable(line) and type(line)=="table" and line.leftText or nil
        if readable(value) and type(value)=="string" then
            value=value:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")
            local name,rank=value:match("^Benötigt%s+(.+)%s+%((%d+)%)$")
            if not name then name,rank=value:match("^Requires%s+(.+)%s+%((%d+)%)$") end
            if name then
                name=name:match("^%s*(.-)%s*$");rank=tonumber(rank)
                local same=name==item.professionName or item.recipe and name==item.recipe.professionName
                for _,alias in ipairs(expected) do if name==alias then same=true;break end end
                if same and M.number(rank,1,10000) then result={name=name,rank=rank};break end
            end
        end
    end
    C.recipeRequirements[key]={value=result,retryAt=now+15}
    return result
end

local function recipeSlot(bag,slot,rows,types)
    local container=C_Container
    local info=C.call(container.GetContainerItemInfo,bag,slot)
    if not info then
        local id=C.call(container.GetContainerItemID,bag,slot)
        return readable(id) and (id==nil or id==0)
    end
    local id=info.itemID
    if not readable(id) or not M.number(id,1,10000000) then return false end
    local kind=types[id]
    if kind==nil then
        local _,_,subtype,_,_,classID,subclassID=C.call(C_Item and C_Item.GetItemInfoInstant,id)
        if not readable(classID) or type(classID)~="number" then C.call(C_Item and C_Item.RequestLoadItemDataByID,id);return false end
        local recipeClass=Enum and Enum.ItemClass and Enum.ItemClass.Recipe or 9
        if not readable(subclassID) then subclassID=nil end
        if not readable(subtype) or type(subtype)~="string" then subtype=nil end
        kind=classID==recipeClass and {professionID=recipeProfessions[subclassID],professionName=subtype} or false
        types[id]=kind
    end
    if not kind then return true end
    local bound=info.isBound
    if bound==nil then
        local loc=C.call(ItemLocation and ItemLocation.CreateFromBagAndSlot,ItemLocation,bag,slot)
        if loc then bound=C.call(C_Item and C_Item.IsBound,loc) end
    end
    if not readable(bound) or type(bound)~="boolean" then return false end
    if bound or C.call(C_Item and C_Item.IsItemBindToAccount,id)==true then return true end
    local quantity=info.stackCount
    if not readable(quantity) or not M.number(quantity,1,100000) then return false end
    local row=rows[id]
    if not row then
        local name=info.itemName
        if not readable(name) or type(name)~="string" or name=="" then name=C.itemName(id) end
        row={itemID=id,name=M.clean(name,160),professionID=kind.professionID,
            professionName=kind.professionName or "Rezeptrollen",count=0}
        rows[id]=row
    end
    row.count=row.count+quantity
    return true
end

-- Bags are scanned only when the user opens or explicitly refreshes Salon.
function C.captureBagRecipes()
    if not C_Container then return false end
    local rows,types={},{}
    local last=Enum and Enum.BagIndex and Enum.BagIndex.ReagentBag or NUM_BAG_SLOTS or 4
    local complete=true
    for bag=0,last do
        local slots=C.call(C_Container.GetContainerNumSlots,bag) or 0
        for slot=1,slots do if not recipeSlot(bag,slot,rows,types) then complete=false end end
    end
    S.bagRecipes=rows;S.bagRecipesAt=time()
    S.bagRecipesComplete=complete
    return complete
end

-- Forever's personal bank uses purchased character bank tabs. Capture a
-- bounded number of slots per tick and keep the last complete snapshot.
function C.scheduleBankRecipes()
    if S.bankOpen then
        S.bankRecipeJob=nil;S.bankRecipeScanAt=GetTime()+.3
        S.bankRecipeRetries=0
    end
end

function C.tickBankRecipes()
    if not S.bankOpen then return end
    local now=GetTime()
    if S.bankRecipeScanAt and now>=S.bankRecipeScanAt then
        S.bankRecipeScanAt=nil
        local bankType=Enum and Enum.BankType and Enum.BankType.Character or 0
        local tabs=C.call(C_Bank and C_Bank.FetchPurchasedBankTabIDs,bankType)
        local job={tabs={},tab=1,slot=1,rows={},types={},nextAt=now,complete=true}
        if type(tabs)=="table" then
            for _,id in ipairs(tabs) do
                if M.number(id,6,14) then
                    local slots=C.call(C_Container and C_Container.GetContainerNumSlots,id)
                    if M.number(slots,1,1000) then job.tabs[#job.tabs+1]={id=id,slots=slots}
                    else job.complete=false end
                else job.complete=false end
            end
        end
        if #job.tabs>0 then S.bankRecipeJob=job
        elseif (S.bankRecipeRetries or 0)<2 then
            S.bankRecipeRetries=(S.bankRecipeRetries or 0)+1;S.bankRecipeScanAt=now+1
        end
    end
    local job=S.bankRecipeJob
    if not job or now<job.nextAt then return end
    local deadline=debugprofilestop and debugprofilestop()+1.5
    for _=1,32 do
        local tab=job.tabs[job.tab]
        if not tab then break end
        if not recipeSlot(tab.id,job.slot,job.rows,job.types) then job.complete=false end
        job.slot=job.slot+1
        if job.slot>tab.slots then job.tab=job.tab+1;job.slot=1 end
        if deadline and debugprofilestop()>=deadline then break end
    end
    job.nextAt=now+.1
    if job.tab>#job.tabs then
        S.bankRecipeJob=nil
        if job.complete then
            S.character.bankRecipes={entries=job.rows,scannedAt=time()}
            S.refresh()
        elseif (S.bankRecipeRetries or 0)<2 then
            S.bankRecipeRetries=(S.bankRecipeRetries or 0)+1;S.bankRecipeScanAt=now+1
        end
    end
end

function C.recipeInventory()
    local rows={}
    local bank=S.character.bankRecipes
    local function add(source,field)
        for id,entry in pairs(source or {}) do
            local row=rows[id]
            if not row then
                row={itemID=id,name=entry.name,professionID=entry.professionID,professionName=entry.professionName,
                    bags=0,bank=bank and 0 or nil,bankScannedAt=bank and bank.scannedAt}
                rows[id]=row
            end
            row[field]=entry.count
        end
    end
    add(S.bagRecipes,"bags");add(bank and bank.entries,"bank")
    return rows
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

local instanceCatalog
function C.instanceCatalog(kind)
    if not instanceCatalog then
        instanceCatalog={DUNGEON={},RAID={}}
        -- Forever uses a static catalogue to avoid native LFG/map discovery
        -- while rendering the calendar or opening the instance selector.
        for category,entries in pairs(M.instances) do
            for _,entry in ipairs(entries) do
                instanceCatalog[category][#instanceCatalog[category]+1]={
                    id=entry[1],name=entry[2],de=entry[2],en=entry[3],
                    capacity=entry[4],level=entry[5],icon="Interface\\Icons\\"..entry[6]}
            end
            table.sort(instanceCatalog[category],function(a,b) if a.level==b.level then return a.name<b.name end;return a.level<b.level end)
        end
    end
    return instanceCatalog[kind] or {}
end

function C.calendarInstance(kind,id,title)
    for _,entry in ipairs(C.instanceCatalog(kind)) do
        if entry.id==id or title and (title==entry.name or title==entry.de or title==entry.en) then return entry end
    end
end

function C.calendarIcon(event)
    if event.kind=="EVENT" then return "Interface\\AddOns\\SalonAddon\\Media\\RoseMinimap.blp" end
    local instance=instanceCatalog and C.calendarInstance(event.kind,event.instanceID,event.title)
    if instance then return instance.icon end
    local fallback=M.instance(event.kind,event.instanceID,event.title)
    if fallback then return "Interface\\Icons\\"..fallback[6] end
    return event.kind=="RAID" and "Interface\\Icons\\INV_Misc_Head_Dragon_Black" or "Interface\\Icons\\INV_Sword_04"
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
