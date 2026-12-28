local _, S = ...
local M,C,W = S.Model,S.Client,S.Wire
local G={prefix="SALON1",roster={},transfers={},queue={},queueIndex=1,counter=0,requestTimes={}}
S.Guild=G

function G.context()
    if S.Workshop then S.Workshop.invalidateCategories(false) end
    local guild,_,_,guildRealm=C.call(GetGuildInfo,"player")
    G.guildName=guild
    local key=guild and ((C.call(GetCurrentRegion) or "EU") .. "@" .. guild)
    if key~=G.key then
        G.key=key;G.queue={};G.queueIndex=1;G.transfers={};G.roster={};G.requestTimes={}
        G.sendAt=nil
        if key then
            S.db.guilds[key]=S.db.guilds[key] or {members={}}
            S.character.guildData[key]=S.character.guildData[key] or {events={},signups={}}
        end
        if S.Workshop then S.Workshop.context(key) end
    end
    G.roster={}
    if not key then return end
    -- Read the cached complete roster, then restore the player's native filter.
    -- Only rebuild on a real roster-content event (Core ignores filter-only events).
    local showOffline=C.call(GetGuildRosterShowOffline)
    if showOffline==false then C.call(SetGuildRosterShowOffline,true) end
    local count=C.call(GetNumGuildMembers) or 0
    for i=1,count do
        local name,rankName,rankIndex,level,_,_,_,_,online=C.call(GetGuildRosterInfo,i)
        name=M.character(name,S.realm)
        if name then
            local years,months,days,hours=C.call(GetGuildRosterLastOnline,i)
            local age=type(years)=="number" and type(months)=="number" and type(days)=="number" and type(hours)=="number"
                and (years*365+months*30.5+days+hours/24) or nil
            G.roster[name]={online=online==true,level=level,rankName=rankName,rankIndex=rankIndex,
                offlineDays=age,lastOnline=age and string.format("%d J · %d M · %d T · %d Std",years,months,days,hours) or nil}
        end
    end
    if key and not G.roster[S.me] then
        local _,rankName,rankIndex=C.call(GetGuildInfo,"player")
        G.roster[S.me]={online=true,rankName=rankName,rankIndex=rankIndex}
    end
    if showOffline==false then C.call(SetGuildRosterShowOffline,false) end
end

function G.own()
    local data=G.key and S.character.guildData[G.key] or {events={},signups={}}
    return {professions=S.character.professions,events=data.events,signups=data.signups}
end

function G.profiles()
    local result={[S.me]=G.own()}
    local members=G.key and S.db.guilds[G.key].members or {}
    for name in pairs(G.roster) do
        if name~=S.me and members[name] then result[name]=members[name] end
    end
    return result
end

function G.schedule(delay)
    if G.key and S.db.settings.share then G.sendAt=GetTime()+(delay or 3) end
    if S.Workshop then S.Workshop.scheduleCatalog(delay) end
end

function G.publish()
    if not G.key or not S.db.settings.share or not G.registered then return end
    local own=G.own();local now=time()
    for id,event in pairs(own.events) do
        if event.startAt < now-86400 then own.events[id]=nil end
    end
    local live={}
    for _,event in ipairs(M.events(G.profiles(),now)) do live[event.id]=true end
    for id in pairs(own.signups) do if not live[id] then own.signups[id]=nil end end
    local outbound={professions=S.Access.can("recipesWrite") and own.professions or {},
        events=S.Access.can("calendarWrite") and own.events or {},signups=S.Access.can("calendarWrite") and own.signups or {}}
    local policy=S.Access.policy()
    if S.Access.can("managePermissions") and policy.revision>0 then outbound.policy=policy end
    local payload,err=W.encode(outbound,G.key,S.me,now)
    if not payload then S.status(err);return end
    G.counter=G.counter+1
    local token=tostring(now)..tostring(G.counter)
    -- A new complete snapshot supersedes queued, unsent data. Receivers commit
    -- only a complete matching transfer, never a partial recipe list.
    G.queue=W.chunks(payload,token) or {};G.queueIndex=1
end

function G.request()
    if not G.key then S.status("Du bist derzeit in keiner Gilde.");return end
    if not S.db.settings.share then S.status("Datenaustausch ist in den Einstellungen ausgeschaltet.");return end
    if not G.registered then S.status("Addon-Nachrichten sind auf diesem Client nicht verfügbar.");return end
    local now=GetTime()
    if G.lastRequest and now-G.lastRequest<60 then S.status("Neue Gildenabfrage ist nach 60 Sekunden möglich.");return end
    G.lastRequest=now
    -- The addon channel is invisible. Never use SendChatMessage or chat output.
    C.call(C_ChatInfo.SendAddonMessage,G.prefix,"Q","GUILD")
    if S.Workshop then S.Workshop.request() end
    G.schedule(2+math.random()*8)
    S.status("Gildendaten angefragt. Größere Rezeptlisten brauchen etwas Zeit.")
end

function G.message(prefix,message,channel,sender)
    if S.Workshop and S.Workshop.message(prefix,message,channel,sender) then return end
    if prefix~=G.prefix or channel~="GUILD" or not G.key or not S.db.settings.share
        or type(message)~="string" or #message>240 then return end
    sender=M.character(sender,S.realm)
    if sender==S.me or not G.roster[sender] then return end
    local now=GetTime()
    if message=="Q" then
        if not G.requestTimes[sender] or now-G.requestTimes[sender]>=60 then
            G.requestTimes[sender]=now
            -- Spread replies. The receive buffer permits a full 40-player guild
            -- simultaneously while bounding aggregate in-flight memory below.
            G.schedule(3+math.random()*40)
        end
        return
    end
    local payload=W.receive(G.transfers,sender,message,now)
    if payload then
        local profile=W.decode(payload,G.key,sender,time())
        if profile then
            if profile.policy and S.Access.can("managePermissions",sender) then
                local previous=S.db.guilds[G.key].policy
                if not previous or profile.policy.revision>previous.revision
                    or (profile.policy.revision==previous.revision and sender>(previous.author or "")) then
                    S.db.guilds[G.key].policy=profile.policy;G.queue={};G.queueIndex=1;G.schedule(3)
                    S.Workshop.invalidateCategories(false)
                end
            end
            profile.policy=nil
            if not S.Access.can("recipesWrite",sender) then profile.professions={} end
            if not S.Access.can("calendarWrite",sender) then profile.events={};profile.signups={} end
            S.db.guilds[G.key].members[sender]=profile
            S.Workshop.scheduleCategoryLookup()
            if profile.version and M.newer(profile.version,S.version) then
                S.status("Neuere Addon-Version "..profile.version.." in der Gilde erkannt. Bitte Salon Addon über CurseForge aktualisieren.")
            end
            S.refresh()
        end
    end
end

function G.tick(elapsed)
    if G.sendAt and GetTime()>=G.sendAt then G.sendAt=nil;G.publish() end
    G.elapsed=(G.elapsed or 0)+elapsed
    if G.elapsed<0.18 then return end
    G.elapsed=0
    if S.Workshop and S.Workshop.tick(true) then return end
    local message=G.queue[G.queueIndex]
    if not message or not G.key or not S.db.settings.share then
        if S.Workshop then S.Workshop.tick(false) end
        return
    end
    local result=C.call(C_ChatInfo and C_ChatInfo.SendAddonMessage,G.prefix,message,"GUILD")
    -- Modern clients return a result enum, not a boolean. Retry throttled sends;
    -- nil is used by clients with no explicit return value.
    local success=Enum and Enum.SendAddonMessageResult and Enum.SendAddonMessageResult.Success
    if result==nil or result==true or result==success or result==0 then
        G.queueIndex=G.queueIndex+1
        if G.queueIndex>#G.queue then G.queue={};G.queueIndex=1;S.refresh() end
    end
end

function G.createEvent(title,startAt,note,kind)
    if not G.key then return false,"Für Gildentermine musst du in einer Gilde sein." end
    if not S.Access.can("calendarWrite") then return false,"Dein Gildenrang hat kein Schreibrecht für Termine." end
    title=M.clean(title,80);note=M.clean(note,180)
    kind=kind or "DUNGEON"
    if not M.kinds[kind] or title:match("^%s*$") or not M.number(startAt,time(),time()+90*86400) then
        return false,"Dungeon und gültigen zukünftigen Termin eintragen."
    end
    local own=G.own();local count=0
    for id,event in pairs(own.events) do
        if event.startAt<time()-86400 then own.events[id]=nil else count=count+1 end
    end
    if count>=12 then return false,"Maximal 12 eigene aktive Termine." end
    S.character.eventCounter=(S.character.eventCounter or 0)+1
    local id=M.eventID(S.me,time(),S.character.eventCounter)
    own.events[id]={title=title,startAt=startAt,note=note,kind=kind}
    G.schedule();S.refresh()
    return true,"Termin gespeichert. Gildenmitglieder sehen ihn nach der Synchronisierung."
end

function G.updateEvent(id,title,startAt,note,kind)
    if not S.Access.can("calendarWrite") then return false,"Dein Gildenrang hat kein Schreibrecht für Termine." end
    if not G.key or not G.own().events[id] or not M.kinds[kind] then return false,"Nur eigene Termine können bearbeitet werden." end
    title=M.clean(title,80)
    if title:match("^%s*$") or not M.number(startAt,time(),time()+90*86400) then return false,"Titel und zukünftigen Zeitpunkt prüfen." end
    G.own().events[id]={title=title,startAt=startAt,note=M.clean(note,180),kind=kind}
    G.schedule();S.refresh();return true,"Termin aktualisiert. Bestehende Anmeldungen bleiben erhalten."
end

function G.removeEvent(id)
    if not S.Access.can("calendarWrite") then S.status("Dein Gildenrang hat kein Schreibrecht für Termine.");return false end
    local own=G.own()
    if not own.events[id] then return false end
    own.events[id]=nil;own.signups[id]=nil;G.schedule();S.refresh();return true
end

function G.signup(id,role)
    if not G.key or not S.Access.can("calendarWrite") or (role and not ({TANK=true,HEALER=true,DAMAGER=true})[role]) then return false end
    local exists=false
    for _,event in ipairs(M.events(G.profiles(),time())) do if event.id==id then exists=true end end
    if not exists then return false end
    G.own().signups[id]=role;G.schedule();S.refresh();return true
end
