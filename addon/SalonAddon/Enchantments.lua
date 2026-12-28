local _,S=...
local E={}
S.Enchantments=E
local M,C,G,T,A=S.Model,S.Client,S.Guild,S.Workshop,S.Access

E.slots={
    {1,"Kopf"},{2,"Hals"},{3,"Schultern"},{15,"Rücken"},{5,"Brust"},{9,"Handgelenke"},{10,"Hände"},{6,"Taille"},
    {7,"Beine"},{8,"Füße"},{11,"Ring 1"},{12,"Ring 2"},{13,"Schmuck 1"},{14,"Schmuck 2"},
    {16,"Waffenhand"},{17,"Nebenhand"},{18,"Fernkampf"},{19,"Wappenrock"},
}

local function readable(value)
    return not issecretvalue or not issecretvalue(value)
end

function E.equipment()
    local entries={}
    for _,definition in ipairs(E.slots) do
        local slot,label=definition[1],definition[2]
        local link=C.call(GetInventoryItemLink,"player",slot)
        if type(link)~="string" or not readable(link) then link=nil end
        local row={slot=slot,label=label,link=link}
        if link then
            local id=tonumber(link:match("item:(%d+)"))
            local _,_,_,equipLoc,icon,classID=C.call(C_Item and C_Item.GetItemInfoInstant,link)
            local enchantID=tonumber(link:match("item:%d+:(%d+)"))
            row.itemID=id;row.name=id and C.itemName(id) or label;row.equipLoc=equipLoc;row.classID=classID
            row.icon=C.call(GetInventoryItemTexture,"player",slot) or icon;row.enchantID=enchantID
            row.location=C.call(ItemLocation and ItemLocation.CreateFromEquipmentSlot,ItemLocation,slot)
            if row.location then
                local guid=C.call(C_Item and C_Item.GetItemGUID,row.location)
                if type(guid)=="string" and readable(guid) then row.guid=guid end
            end
        end
        entries[#entries+1]=row
    end
    return entries
end

local function contains(value,words)
    for _,word in ipairs(words) do if value:find(word,1,true) then return true end end
    return false
end

-- A conservative fallback for clients that cannot validate another
-- character's recipe against this item. These are slot matches only and
-- the UI explicitly distinguishes them from a native positive result.
function E.slotKind(name)
    local text=type(name)=="string" and name:lower() or ""
    text=text:match("^(.-) %- ") or text:match("^(.-) – ") or text
    if contains(text,{"öl","oil","zauberstab","wand","rute","rod","entzauber","disenchant","lute","salvager","forge","schmiede"}) then
        -- The compound 'Wand' in German names is not a gear slot either.
        if not contains(text,{"weapon","waffe","armschiene","bracer","stiefel","boots","handschuh","gloves","schild","shield"}) then return nil end
    end
    if contains(text,{"zweihand","zweihändig","two-handed","two-hand","2h weapon","2-h weapon"}) then return "TWOHAND" end
    if contains(text,{"schild","shield"}) then return "SHIELD" end
    if contains(text,{"nebenhand","off-hand","offhand","off hand"}) then return "OFFHAND" end
    if contains(text,{"armschiene","handgelenk","bracer","wrist"}) then return "WRIST" end
    if contains(text,{"handschuh","glove"}) then return "HANDS" end
    if contains(text,{"stiefel","schuhe","boots","feet","füße"}) then return "FEET" end
    if contains(text,{"umhang","cloak","rücken"}) then return "BACK" end
    if contains(text,{"brust","chest"}) then return "CHEST" end
    if contains(text,{"hals","neck","amulett"}) then return "NECK" end
    if contains(text,{"schulter","shoulder"}) then return "SHOULDER" end
    local head=contains(text,{"kopf","helm","head"})
    local legs=contains(text,{"beine","beinlinge","beinrüstung","beinschutz","beinverzauber","hose","leggings","legs","leg armor","leg armour","leg slot","leg item","pants"})
    if head and legs then return "HEAD_LEGS" end
    if head then return "HEAD" end
    if legs then return "LEGS" end
    if contains(text,{"gürtel","taille","belt","waist"}) then return "WAIST" end
    if contains(text,{"ring","finger"}) then return "RING" end
    if contains(text,{"fernkampf","ranged","scope","zielfernrohr"}) then return "RANGED" end
    if contains(text,{"waffe","weapon"}) then return "WEAPON" end
end

function E.slotMatches(kind,item)
    if not item or not item.link or not kind then return false end
    local slots={HEAD=1,NECK=2,SHOULDER=3,BACK=15,CHEST=5,WRIST=9,HANDS=10,WAIST=6,LEGS=7,FEET=8,RANGED=18}
    if slots[kind] then return item.slot==slots[kind] end
    if kind=="HEAD_LEGS" then return item.slot==1 or item.slot==7 end
    if kind=="RING" then return item.slot==11 or item.slot==12 end
    if kind=="SHIELD" then return item.slot==17 and item.equipLoc=="INVTYPE_SHIELD" end
    if kind=="OFFHAND" then return item.slot==17 and item.equipLoc=="INVTYPE_HOLDABLE" end
    if kind=="TWOHAND" then return item.slot==16 and item.equipLoc=="INVTYPE_2HWEAPON" end
    if kind=="WEAPON" then
        return (item.slot==16 or item.slot==17) and (item.equipLoc=="INVTYPE_WEAPON" or item.equipLoc=="INVTYPE_WEAPONMAINHAND"
            or item.equipLoc=="INVTYPE_WEAPONOFFHAND" or item.equipLoc=="INVTYPE_2HWEAPON")
    end
    return false
end

function E.validation(recipeID,item)
    if not item or not item.guid then return nil end
    local valid=C.call(C_TradeSkillUI and C_TradeSkillUI.IsEnchantTargetValid,recipeID,item.guid)
    if type(valid)=="boolean" and readable(valid) then return valid end
end

function E.guildRecipes()
    local rows={};local profiles=G.profiles();local catalogs=T.catalogs();local now=time()
    for name in pairs(catalogs) do profiles[name]=profiles[name] or {professions={}} end
    for name,p in pairs(profiles) do
        if name==S.me or G.roster[name] and A.can("recipesWrite",name) then
            local function add(id,entry,stamp)
                local r=rows[id]
                if not r then r={id=id,name=entry.name,makers={}};rows[id]=r end
                local existing=r.makers[name]
                if existing and existing.scannedAt>stamp then return end
                local actual=(catalogs[name] or {})[id]
                local reagents=actual and (actual.scannedAt or 0)>=stamp and actual.reagents or entry.reagents
                r.makers[name]={name=name,scannedAt=stamp,stale=now-stamp>M.STALE,reagents=reagents,
                    online=G.roster[name] and G.roster[name].online==true}
            end
            local profession=p.professions and p.professions[333]
            if profession then
                for id,r in pairs(profession.recipes) do if r.learned then add(id,r,profession.scannedAt or 0) end end
            end
            for id,r in pairs(catalogs[name] or {}) do
                if r.professionID==333 then
                    -- A newer explicit unlearned state overrides older catalog data.
                    local known=profession and profession.recipes[id]
                    if not profession or (r.scannedAt or 0)>(profession.scannedAt or 0) or known and known.learned then
                        add(id,r,r.scannedAt or 0)
                    end
                end
            end
        end
    end
    return rows
end

function E.forItem(item,query)
    if not item or not item.link then return {} end
    local result={};local needle=(query or ""):lower()
    for _,r in pairs(E.guildRecipes()) do
        if needle=="" or r.name:lower():find(needle,1,true) or tostring(r.id)==needle then
            local kind=E.slotKind(r.name)
            if not kind then
                local recipeInfo=C.call(C_TradeSkillUI and C_TradeSkillUI.GetRecipeInfo,r.id)
                if recipeInfo and recipeInfo.isEnchantingRecipe==true then kind=E.slotKind(E.description(r.id)) end
            end
            local slotMatch=E.slotMatches(kind,item)
            -- The target slot is mandatory, including when the client reports a
            -- positive answer for a recipe belonging to another equipment slot.
            local native=slotMatch and E.validation(r.id,item)
            local own=r.makers[S.me]
            -- A negative result for a locally known recipe is decisive. For a
            -- remote recipe the client may lack information; mark it as a slot hint.
            if slotMatch and not (native==false and own and not own.stale) then
                local makers={};for _,maker in pairs(r.makers) do makers[#makers+1]=maker end
                table.sort(makers,function(a,b)
                    if a.stale~=b.stale then return not a.stale end
                    if a.online~=b.online then return a.online==true end
                    return a.name<b.name
                end)
                r.makers=makers;r.confirmed=native==true
                result[#result+1]=r
            end
        end
    end
    table.sort(result,function(a,b)
        if a.confirmed~=b.confirmed then return a.confirmed end
        return a.name<b.name
    end)
    return result
end

function E.materials(recipe,maker)
    if not recipe or not maker then return nil end
    if maker.reagents then return maker.reagents end
    local reagents=C.reagents(recipe.id)
    return reagents
end

function E.description(id)
    local value=C.call(C_Spell and C_Spell.GetSpellDescription,id)
    if type(value)=="string" and readable(value) then return M.clean(value,600) end
    local desc=C.call(C_TradeSkillUI and C_TradeSkillUI.GetRecipeDescription,id,{})
    return type(desc)=="string" and readable(desc) and M.clean(desc,600) or nil
end
