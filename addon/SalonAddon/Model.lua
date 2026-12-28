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

M.slots = {
    INVTYPE_HEAD={1}, INVTYPE_NECK={2}, INVTYPE_SHOULDER={3}, INVTYPE_BODY={4},
    INVTYPE_CHEST={5}, INVTYPE_ROBE={5}, INVTYPE_WAIST={6}, INVTYPE_LEGS={7},
    INVTYPE_FEET={8}, INVTYPE_WRIST={9}, INVTYPE_HAND={10}, INVTYPE_FINGER={11,12},
    INVTYPE_TRINKET={13,14}, INVTYPE_CLOAK={15}, INVTYPE_WEAPON={16,17},
    INVTYPE_2HWEAPON={16}, INVTYPE_WEAPONMAINHAND={16}, INVTYPE_WEAPONOFFHAND={17},
    INVTYPE_SHIELD={17}, INVTYPE_HOLDABLE={17}, INVTYPE_RANGED={18},
    INVTYPE_RANGEDRIGHT={18}, INVTYPE_THROWN={18}, INVTYPE_RELIC={18}, INVTYPE_TABARD={19},
}

function M.compare(candidate, worn)
    if not candidate or not worn or not candidate.stats or not worn.stats then return nil end
    local keys, result = {}, {}
    for key in pairs(candidate.stats) do keys[key] = true end
    for key in pairs(worn.stats) do keys[key] = true end
    for key in pairs(keys) do
        local delta = (candidate.stats[key] or 0) - (worn.stats[key] or 0)
        if delta ~= 0 then result[#result + 1] = {key = key, delta = delta} end
    end
    table.sort(result, function(a,b) return a.key < b.key end)
    return result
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

function M.events(profiles, now)
    local events = {}
    for owner, profile in pairs(profiles) do
        for id, event in pairs(profile.events or {}) do
            if event.startAt >= now - 86400 then
                local row = {id=id, owner=owner, title=event.title, note=event.note,
                    startAt=event.startAt, kind=event.kind or "DUNGEON", signups={}}
                for name, participant in pairs(profiles) do
                    local role = participant.signups and participant.signups[id]
                    if role then row.signups[#row.signups+1] = {name=name, role=role} end
                end
                table.sort(row.signups, function(a,b) return a.name < b.name end)
                events[#events+1] = row
            end
        end
    end
    table.sort(events, function(a,b)
        if a.startAt == b.startAt then return a.id < b.id end
        return a.startAt < b.startAt
    end)
    return events
end

function M.inactive(roster,threshold)
    local rows,unknown={},0
    for name,member in pairs(roster) do
        if not member.online then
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
