local _, S = ...
S.Model = {}
local M = S.Model
M.STALE = 7 * 86400
M.permissionKeys={"recipesRead","recipesWrite","calendarRead","calendarWrite","adminRead"}
function M.newer(candidate,current)
    local function parts(value)
        if type(value)~="string" then return nil end
        local a,b,c=value:match("^(%d+)%.(%d+)%.(%d+)$")
        if not a or #a>4 or #b>4 or #c>4 then return nil end
        return {tonumber(a),tonumber(b),tonumber(c)}
    end
    local a,b=parts(candidate),parts(current)
    if not a or not b then return false end
    for i=1,3 do if a[i]~=b[i] then return a[i]>b[i] end end
    return false
end

function M.clean(value, limit)
    if type(value) ~= "string" then return "" end
    return value:gsub("[%z\1-\31\127|]", ""):sub(1, limit or 120)
end

function M.number(value, low, high)
    return type(value) == "number" and value == value and value == math.floor(value)
        and value >= low and value <= high
end

function M.character(name, realm)
    if not name or name == "" then return nil end
    -- Forever uses a complete first name + surname, unique within a region.
    -- A transport realm suffix is not part of that identity. In particular,
    -- never interpret UnitName's second return (the surname) as a realm.
    return name:gsub("%-.*$", ""):gsub("%s+", " "):match("^%s*(.-)%s*$")
end

function M.recipeStatus(recipe, profile, now)
    if not profile then return "unknown", "Noch keine Addon-Daten" end
    local profession = profile.professions[recipe.professionID]
    if not profession then return "unknown", "Beruf nicht erfasst" end
    local entry = profession.recipes[recipe.id]
    if not entry then return "unknown", "Rezept nicht erfasst" end
    if now - (profession.scannedAt or 0) > M.STALE then
        return "stale", entry.learned and "Alter Stand: kennt es" or "Alter Stand: fehlt"
    end
    if entry.learned then return "known", "Kennt das Rezept" end
    return "missing", "Fehlt – möglicher Bedarf"
end

function M.materials(reagents, quantity, counter)
    local rows, missing, unknown = {}, 0, 0
    for _, reagent in ipairs(reagents or {}) do
        local bags, total = counter(reagent.itemID)
        local need = reagent.count * quantity
        local known = type(bags) == "number" and (type(total) == "number" or bags >= need)
        local enough = known and ((total or bags) >= need)
        if not known then unknown = unknown + 1 elseif not enough then missing = missing + 1 end
        rows[#rows + 1] = {itemID = reagent.itemID, need = need, bags = bags,
            bank = total and bags and math.max(0, total - bags) or nil, total = total,
            enough = enough, known = known, short = known and math.max(0, need - (total or bags)) or nil}
    end
    return rows, missing, unknown
end

function M.catalog(profiles)
    local recipes = {}
    for _, profile in pairs(profiles) do
        for professionID, profession in pairs(profile.professions) do
            for id, recipe in pairs(profession.recipes) do
                local previous = recipes[id]
                if not previous or profession.scannedAt > previous.scannedAt then
                    recipes[id] = {id=id, name=recipe.name, professionID=professionID,
                        professionName=profession.name, output=recipe.output, scannedAt=profession.scannedAt}
                end
            end
        end
    end
    local list = {}
    for _, recipe in pairs(recipes) do list[#list+1] = recipe end
    table.sort(list, function(a,b) return a.name < b.name end)
    return list
end

function M.matches(recipe, query)
    query = query or ""
    local id = query:match("^%s*(%d+)%s*$") or query:match("enchant:(%d+)") or query:match("spell:(%d+)")
    if id then return recipe.id == tonumber(id) end
    -- Recipe items and crafting spells have different IDs. Item links are resolved
    -- by name in Client.lua; never treat an item ID as a crafting spell ID.
    local haystack = (recipe.name .. " " .. recipe.professionName):lower()
    for word in query:lower():gmatch("%S+") do
        if not haystack:find(word, 1, true) then return false end
    end
    return true
end

function M.eventID(owner, stamp, counter)
    return owner .. ":" .. stamp .. ":" .. counter
end

-- Forever's live Group Finder instance catalog, verified against build 71619.
-- German and English aliases with local game icon motifs. Calendar access
-- deliberately requires no native instance discovery.
M.instances={
    DUNGEON={
        {389,"Ragefireabgrund","Ragefire Chasm",5,13,"Spell_Fire_Fire"},
        {3065,"Halle der Thane","The Hall of Thanes",5,13,"INV_Helmet_08"},
        {2999,"Ruinen von Lordaeron","Ruins of Lordaeron",5,15,"Spell_Shadow_RaiseDead"},
        {36,"Die Todesminen","Deadmines",5,16,"INV_Misc_Bandana_03"},
        {43,"Die Höhlen des Wehklagens","Wailing Caverns",5,17,"Spell_Nature_CorrosiveBreath"},
        {33,"Burg Shadowfang","Shadowfang Keep",5,18,"Ability_Hunter_Pet_Wolf"},
        {48,"Tiefschwarze Grotte","Blackfathom Deeps",5,22,"Spell_Frost_SummonWaterElemental"},
        {34,"Das Verlies","Stormwind Stockade",5,23,"INV_Misc_Key_03"},
        {47,"Der Kral von Razorfen","Razorfen Kraul",5,24,"Ability_Hunter_Pet_Boar"},
        {90,"Gnomeregan","Gnomeregan",5,25,"INV_Gizmo_02"},
        {2998,"Ausgrabungsstätte: Sumpfland","Excavation Site: Wetlands",5,26,"INV_Misc_Pick_02"},
        {2959,"Stadt Dalaran","City of Dalaran",5,28,"Spell_Arcane_Blink"},
        {189,"Das Scharlachrote Kloster","Scarlet Monastery",5,30,"Spell_Holy_SealOfSacrifice"},
        {129,"Die Hügel von Razorfen","Razorfen Downs",5,34,"INV_Misc_Bone_01"},
        {70,"Uldaman","Uldaman",5,35,"INV_Stone_02"},
        {2970,"Die versunkene Stadt","The Drowned City",5,35,"Spell_Frost_WaterElemental"},
        {3039,"Festung Krol'dok","Krol'dok Stronghold",10,40,"INV_Misc_Head_Orc_01"},
        {349,"Maraudon","Maraudon",5,42,"INV_Misc_Gem_Emerald_01"},
        {209,"Zul'Farrak","Zul'Farrak",5,42,"INV_Sword_27"},
        {109,"Versunkener Tempel","Sunken Temple",5,45,"Spell_Shadow_Charm"},
        {230,"Blackrocktiefen","Blackrock Depths",5,48,"Spell_Fire_MoltenBlood"},
        {2994,"Gefängnis von Alcaz","Alcaz Prison",5,48,"INV_Misc_Key_06"},
        {229,"Blackrockspitze","Blackrock Spire",10,53,"INV_Hammer_17"},
        {429,"Düsterbruch","Dire Maul",5,54,"INV_Misc_Book_11"},
        {2974,"Blackmaw Hold","Blackmaw Hold",5,55,"Ability_Druid_Cower"},
        {329,"Stratholme","Stratholme",5,55,"Spell_Holy_Exorcism_02"},
        {289,"Scholomance","Scholomance",5,57,"Spell_Shadow_DeathCoil"},
        {3001,"Terrasse des Formers","The Shaper's Terrace",5,60,"Ability_Hunter_Pet_Raptor"},
    },
    RAID={
        {3052,"Barrow Deeps","The Barrow Deeps",10,60,"Spell_Shadow_ShadowwordPain"},
        {2981,"Hyjalgipfel","Hyjal Summit",20,60,"Spell_Nature_ForceOfNature"},
        {249,"Onyxias Hort","Onyxia's Lair",40,60,"INV_Misc_Head_Dragon_Black"},
    },
}

local function instanceSearchKey(value)
    return value:lower():gsub("Ä","ae"):gsub("ä","ae"):gsub("Ö","oe"):gsub("ö","oe")
        :gsub("Ü","ue"):gsub("ü","ue"):gsub("ẞ","ss"):gsub("ß","ss")
end

function M.instanceMatches(instance,query)
    local names=instanceSearchKey(instance.name.." "..instance.en)
    for word in instanceSearchKey(query):gmatch("%S+") do
        if not names:find(word,1,true) then return false end
    end
    return true
end

function M.instance(kind,id,title)
    for _,entry in ipairs(M.instances[kind] or {}) do
        if id==entry[1] or title and (title==entry[2] or title==entry[3]) then return entry end
    end
end

function M.eventCapacity(kind,id,title,capacity)
    if kind=="EVENT" then return nil,0 end
    local entry=M.instance(kind,id,title)
    if entry then return entry[4],kind=="RAID" and 5 or 2 end
    if kind=="RAID" then
        return M.number(capacity,5,40) and capacity or 40,5
    end
    return (capacity==10 and 10 or 5),2
end

function M.assignParticipants(event)
    table.sort(event.signups,function(a,b)
        if a.at~=b.at then return a.at<b.at end
        return a.name<b.name
    end)
    local capacity,reserve=M.eventCapacity(event.kind,event.instanceID,event.title,event.capacity)
    event.capacity=capacity;event.reserveLimit=reserve
    event.mainCount=0;event.reserveCount=0;event.overflowCount=0
    event.roleCounts={TANK=0,HEALER=0,DAMAGER=0}
    local limits=event.kind=="DUNGEON" and capacity==5 and {TANK=1,HEALER=1,DAMAGER=3}
    local waiting={}
    for _,signup in ipairs(event.signups) do
        if not capacity or event.mainCount<capacity and (not limits or event.roleCounts[signup.role]<limits[signup.role]) then
            signup.status="main";event.mainCount=event.mainCount+1
            event.roleCounts[signup.role]=event.roleCounts[signup.role]+1
        else waiting[#waiting+1]=signup end
    end
    for _,signup in ipairs(waiting) do
        if event.reserveCount<reserve then
            event.reserveCount=event.reserveCount+1;signup.status="reserve"
        else event.overflowCount=event.overflowCount+1;signup.status="overflow" end
    end
end

function M.events(profiles, now)
    local events,participants={},{}
    for name,profile in pairs(profiles) do
        for id,role in pairs(profile.signups or {}) do
            if role=="TANK" or role=="HEALER" or role=="DAMAGER" then
                participants[id]=participants[id] or {}
                participants[id][#participants[id]+1]={name=name,role=role,at=(profile.signupTimes or {})[id] or 0}
            end
        end
    end
    for owner,profile in pairs(profiles) do
        for id,event in pairs(profile.events or {}) do
            if event.startAt>=now-86400 then
                local row={id=id,owner=owner,title=event.title,note=event.note,
                    startAt=event.startAt,kind=event.kind or "DUNGEON",instanceID=event.instanceID,
                    capacity=event.capacity,signups=participants[id] or {}}
                M.assignParticipants(row)
                events[#events+1]=row
            end
        end
    end
    table.sort(events,function(a,b)
        if a.startAt==b.startAt then return a.id<b.id end
        return a.startAt<b.startAt
    end)
    return events
end

function M.inactive(roster,threshold,isOnline)
    local rows,unknown={},0
    for name,member in pairs(roster) do
        if not member.online and not (isOnline and isOnline(name)) then
            if member.offlineDays==nil then unknown=unknown+1
            elseif member.offlineDays>threshold then
                rows[#rows+1]={name=name,rank=member.rankName,days=member.offlineDays,
                    lastOnline=member.lastOnline,level=member.level}
            end
        end
    end
    table.sort(rows,function(a,b) if a.days==b.days then return a.name<b.name end;return a.days>b.days end)
    return rows,unknown
end

M.kinds={DUNGEON="Dungeon", RAID="Raid", EVENT="Event"}
function M.month(year,month)
    local leap=year%4==0 and (year%100~=0 or year%400==0)
    local days=({31,leap and 29 or 28,31,30,31,30,31,31,30,31,30,31})[month]
    local offsets={0,3,2,5,0,3,5,1,4,6,2,4}
    local y=month<3 and year-1 or year
    local sundayZero=(y+math.floor(y/4)-math.floor(y/100)+math.floor(y/400)+offsets[month]+1)%7
    return days,(sundayZero+6)%7 -- Monday is the first column.
end
