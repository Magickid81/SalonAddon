local _, S = ...
local M = S.Model
local W = {MAX_BYTES=400000, MAX_CHUNKS=2400}
S.Wire = W

local function escape(value)
    -- Every addon message must be valid UTF-8 by itself. ASCII percent escapes
    -- also preserve compatibility with receivers that expect fixed 180-byte chunks.
    return (tostring(value):gsub("[%%%z\1-\31\127-\255]",function(byte)
        return string.format("%%%02X",byte:byte())
    end))
end
local function unescape(value)
    return (value:gsub("%%(%x%x)", function(hex) return string.char(tonumber(hex,16)) end))
end
local function fields(line)
    local values = {}
    for value in (line .. "\t"):gmatch("(.-)\t") do values[#values+1] = unescape(value) end
    return values
end
local function row(lines, ...)
    local values = {...}
    for i, value in ipairs(values) do values[i] = escape(value) end
    lines[#lines+1] = table.concat(values, "\t")
end
W.fields=fields
W.row=row

function W.encode(profile, guild, character, now)
    local lines = {}
    row(lines, "H", 1, guild, character, now)
    row(lines, "V", S.version)
    if profile.policy then
        local p=profile.policy
        row(lines,"O",p.revision,p.recipesRead,p.recipesWrite,p.calendarRead,p.calendarWrite,p.adminRead)
    end
    local professionIDs = {}
    for id in pairs(profile.professions) do professionIDs[#professionIDs+1] = id end
    table.sort(professionIDs)
    for _, id in ipairs(professionIDs) do
        local p = profile.professions[id]
        row(lines, "P", id, p.name, p.rank, p.maximum, p.scannedAt)
        local recipeIDs = {}
        for rid in pairs(p.recipes) do recipeIDs[#recipeIDs+1] = rid end
        table.sort(recipeIDs)
        for _, rid in ipairs(recipeIDs) do
            local r = p.recipes[rid]
            row(lines, "R", id, rid, r.learned and 1 or 0, r.name, r.output or 0)
        end
    end
    for id, event in pairs(profile.events or {}) do
        row(lines, "E", id, event.title, event.startAt, event.note or "", event.kind or "DUNGEON")
    end
    for id, role in pairs(profile.signups or {}) do row(lines, "A", id, role) end
    row(lines, "Z", #lines + 1)
    local result = table.concat(lines, "\n")
    if #result > W.MAX_BYTES then return nil, "Zu viele Daten für eine Übertragung" end
    return result
end

function W.decode(payload, guild, character, now)
    if type(payload) ~= "string" or #payload > W.MAX_BYTES then return nil end
    local profile = {professions={}, events={}, signups={}, receivedAt=now}
    local index, ended, recipeCount, eventCount, signupCount = 0, false, 0, 0, 0
    for line in (payload .. "\n"):gmatch("(.-)\n") do
        index = index + 1
        if index > 16000 or ended then return nil end
        local f = fields(line)
        if index == 1 then
            if #f ~= 5 or f[1] ~= "H" or f[2] ~= "1" or f[3] ~= guild or f[4] ~= character then return nil end
            local stamp = tonumber(f[5])
            if not M.number(stamp, 1, now + 300) then return nil end
            profile.sentAt = stamp
        elseif f[1] == "V" then
            if #f~=2 or profile.version or not f[2]:match("^%d+%.%d+%.%d+$") or #f[2]>14 then return nil end
            profile.version=f[2]
        elseif f[1] == "O" then
            if #f~=7 or profile.policy or not M.number(tonumber(f[2]),1,1000000000) then return nil end
            local p={revision=tonumber(f[2]),author=character}
            for i,key in ipairs(M.permissionKeys) do
                p[key]=tonumber(f[i+2]);if not M.number(p[key],0,99) then return nil end
            end
            if p.recipesWrite>p.recipesRead or p.calendarWrite>p.calendarRead then return nil end
            profile.policy=p
        elseif f[1] == "P" then
            local id, rank, maximum, stamp = tonumber(f[2]), tonumber(f[4]), tonumber(f[5]), tonumber(f[6])
            if #f ~= 6 or not M.number(id,1,100000) or not M.number(rank,0,10000)
                or not M.number(maximum,1,10000) or rank > maximum or not M.number(stamp,0,now+300)
                or #f[3] == 0 or #f[3] > 100 or profile.professions[id] then return nil end
            local count=0; for _ in pairs(profile.professions) do count=count+1 end
            if count >= 12 then return nil end
            profile.professions[id] = {name=M.clean(f[3],100),rank=rank,maximum=maximum,scannedAt=stamp,recipes={}}
        elseif f[1] == "R" then
            local p, rid, output = profile.professions[tonumber(f[2])], tonumber(f[3]), tonumber(f[6])
            recipeCount=recipeCount+1
            if #f ~= 6 or not p or not M.number(rid,1,10000000) or not M.number(output,0,10000000)
                or (f[4] ~= "0" and f[4] ~= "1") or #f[5] == 0 or #f[5] > 160
                or p.recipes[rid] or recipeCount > 14000 then return nil end
            p.recipes[rid] = {name=M.clean(f[5],160),learned=f[4]=="1",output=output>0 and output or nil}
        elseif f[1] == "E" then
            local stamp = tonumber(f[4]); eventCount=eventCount+1
            if #f ~= 6 or not M.kinds[f[6]] or eventCount > 12 or #f[2] > 150
                or f[2]:sub(1,#character+1) ~= character .. ":" or profile.events[f[2]]
                or #f[3] == 0 or #f[3] > 80 or #f[5] > 180
                or not M.number(stamp,1,now+90*86400) then return nil end
            profile.events[f[2]] = {title=M.clean(f[3],80),startAt=stamp,note=M.clean(f[5],180),kind=f[6]}
        elseif f[1] == "A" then
            signupCount=signupCount+1
            if #f ~= 3 or #f[2] > 150 or #f[2] < 3 or signupCount > 100 or profile.signups[f[2]]
                or not ({TANK=true,HEALER=true,DAMAGER=true})[f[3]] then return nil end
            profile.signups[f[2]] = f[3]
        elseif f[1] == "Z" then
            if #f ~= 2 or tonumber(f[2]) ~= index then return nil end
            ended=true
        else return nil end
    end
    if not ended then return nil end
    profile.recipeCount=recipeCount
    return profile
end

-- Separate compact calendar snapshots preserve the original profile wire
-- format for members using older versions.
function W.encodeCalendar(profile,guild,character,now)
    local lines={}
    row(lines,"H",1,guild,character,now,profile.calendarRevision or 0)
    for id,event in pairs(profile.events or {}) do
        row(lines,"E",id,event.title,event.startAt,event.note or "",event.kind or "DUNGEON",event.instanceID or 0,event.capacity or 0)
    end
    for id,role in pairs(profile.signups or {}) do
        row(lines,"A",id,role,(profile.signupTimes or {})[id] or 0)
    end
    row(lines,"Z",#lines+1)
    return table.concat(lines,"\n")
end

function W.decodeCalendar(payload,guild,character,now)
    if type(payload)~="string" or #payload>40000 then return nil end
    local profile={events={},signups={},signupTimes={}}
    local index,ended,events,signups=0,false,0,0
    for line in (payload.."\n"):gmatch("(.-)\n") do
        index=index+1
        if ended or index>115 then return nil end
        local f=fields(line)
        if index==1 then
            local stamp,revision=tonumber(f[5]),tonumber(f[6])
            if #f~=6 or f[1]~="H" or f[2]~="1" or f[3]~=guild or f[4]~=character or not M.number(stamp,1,now+300) or not M.number(revision,0,1000000000) then return nil end
            profile.sentAt=stamp;profile.revision=revision
        elseif f[1]=="E" then
            local start,id,capacity=tonumber(f[4]),tonumber(f[7]),tonumber(f[8]);events=events+1
            if #f~=8 or not M.kinds[f[6]] or events>12 or #f[2]>150
                or f[2]:sub(1,#character+1)~=character..":" or profile.events[f[2]]
                or #f[3]==0 or #f[3]>80 or #f[5]>180 or not M.number(start,1,now+90*86400)
                or not M.number(id,0,10000000) or not M.number(capacity,0,40) then return nil end
            profile.events[f[2]]={title=M.clean(f[3],80),startAt=start,note=M.clean(f[5],180),
                kind=f[6],instanceID=id>0 and id or nil,capacity=capacity>0 and capacity or nil}
        elseif f[1]=="A" then
            local stamp=tonumber(f[4]);signups=signups+1
            if #f~=4 or #f[2]>150 or #f[2]<3 or signups>100 or profile.signups[f[2]]
                or not ({TANK=true,HEALER=true,DAMAGER=true})[f[3]] or not M.number(stamp,0,now+300) then return nil end
            profile.signups[f[2]]=f[3];profile.signupTimes[f[2]]=stamp
        elseif f[1]=="Z" then
            if #f~=2 or tonumber(f[2])~=index then return nil end
            ended=true
        else return nil end
    end
    if ended then return profile end
end

function W.chunks(payload, token)
    if not payload or #payload > W.MAX_BYTES or not token:match("^[%w]+$") or #token > 24 then return nil end
    local count = math.ceil(#payload / 180)
    if count < 1 or count > W.MAX_CHUNKS then return nil end
    local result = {"B:" .. token .. ":" .. count .. ":" .. #payload}
    for i=1,count do result[#result+1] = "D:" .. token .. ":" .. i .. ":" .. payload:sub((i-1)*180+1,i*180) end
    return result
end

function W.receive(transfers, sender, message, now)
    for name, transfer in pairs(transfers) do
        if now - (transfer.lastProgress or transfer.started) > 600 then transfers[name] = nil end
    end
    local token, count, bytes = message:match("^B:([%w]+):(%d+):(%d+)$")
    if token then
        count, bytes = tonumber(count), tonumber(bytes)
        local active=0; for _ in pairs(transfers) do active=active+1 end
        local previous=transfers[sender]
        if #token > 24 or not M.number(bytes,1,W.MAX_BYTES) or count ~= math.ceil(bytes/180)
            or count > W.MAX_CHUNKS or (active >= 80 and not previous)
            or (previous and now-previous.started<2) then return nil end
        transfers[sender]={token=token,count=count,bytes=bytes,parts={},got=0,size=0,started=now,lastProgress=now}
        return nil
    end
    local index, part
    token,index,part=message:match("^D:([%w]+):(%d+):(.*)$")
    local transfer=transfers[sender];index=tonumber(index)
    if not transfer or token~=transfer.token or not M.number(index,1,transfer.count)
        or #part > 180 or transfer.parts[index] then return nil end
    local expected=index==transfer.count and transfer.bytes-(transfer.count-1)*180 or 180
    if #part~=expected then transfers[sender]=nil;return nil end
    transfer.parts[index]=part;transfer.got=transfer.got+1;transfer.size=transfer.size+#part;transfer.lastProgress=now
    if transfer.got==transfer.count then
        transfers[sender]=nil
        if transfer.size==transfer.bytes then return table.concat(transfer.parts) end
    end
end
