local _, S = ...
local M,C,W = S.Model,S.Client,S.Wire
local G={prefix="SALON1",calendarPrefix="SALONCAL",roster={},activity={},transfers={},calendarTransfers={},queue={},queueIndex=1,calendarQueue={},calendarIndex=1,counter=0,requestTimes={}}
S.Guild=G
local fullRefreshInterval=3600

-- Spread the hourly request across clients; receiving a full guild query
-- postpones our own request because all online peers already respond to it.
function G.deferFullRefresh(now)
    G.hourlyAt=now+fullRefreshInterval-math.random(0,30)
end

function G.context()
    if S.Workshop then S.Workshop.invalidateCategories(false) end
    local guild,_,_,guildRealm=C.call(GetGuildInfo,"player")
    G.guildName=guild
    local key=guild and ((C.call(GetCurrentRegion) or "EU") .. "@" .. guild)
    if key~=G.key then
        G.key=key;G.queue={};G.queueIndex=1;G.transfers={};G.roster={};G.activity={};G.requestTimes={}
        G.sendAt=nil;G.calendarAt=nil;G.calendarQueue={};G.calendarIndex=1;G.calendarTransfers={}
        G.retryAt=nil;G.sendFailures=0;G.repairRequests={};G.repairAt=nil;G.lastRequest=nil;G.rosterRequestAt=nil;G.bulkWorkshopNext=nil;G.hourlyAt=nil
        if key then
            G.deferFullRefresh(GetTime())
            S.db.guilds[key]=S.db.guilds[key] or {members={}}
            S.character.guildData[key]=S.character.guildData[key] or {events={},signups={}}
            local data=S.character.guildData[key];data.signupTimes=data.signupTimes or {};data.reminders=data.reminders or {};data.calendarRevision=data.calendarRevision or 0
            S.db.guilds[key].calendars=S.db.guilds[key].calendars or {}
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
        local name,rankName,rankIndex,level,className,_,_,_,online,_,classFile=C.call(GetGuildRosterInfo,i)
        if issecretvalue and issecretvalue(className) then className=nil end
        if issecretvalue and issecretvalue(classFile) then classFile=nil end
        name=M.character(name,S.realm)
        if name then
            local years,months,days,hours=C.call(GetGuildRosterLastOnline,i)
            local age=type(years)=="number" and type(months)=="number" and type(days)=="number" and type(hours)=="number"
                and (years*365+months*30.5+days+hours/24) or nil
            G.roster[name]={online=online==true or online==1,level=level,rankName=rankName,rankIndex=rankIndex,
                className=type(className)=="string" and M.clean(className,40) or nil,
                classFile=type(classFile)=="string" and M.clean(classFile,24) or nil,
                offlineDays=age,lastOnline=age and string.format("%d J · %d M · %d T · %d Std",years,months,days,hours) or nil}
        end
    end
    if key and not G.roster[S.me] then
        local _,rankName,rankIndex=C.call(GetGuildInfo,"player")
        local className,classFile=C.call(UnitClass,"player")
        if issecretvalue and issecretvalue(className) then className=nil end
        if issecretvalue and issecretvalue(classFile) then classFile=nil end
        G.roster[S.me]={online=true,rankName=rankName,rankIndex=rankIndex,className=className,classFile=classFile}
    end
    if showOffline==false then C.call(SetGuildRosterShowOffline,false) end
    for name in pairs(G.activity) do if not G.roster[name] then G.activity[name]=nil end end
end

-- Forever's cached guild roster can say offline while the member is sending
-- guild addon packets. Keep brief, session-only evidence of that activity.
function G.requestRoster(now)
    now=now or GetTime()
    if not G.rosterRequestAt or now-G.rosterRequestAt>=30 then
        G.rosterRequestAt=now;C.call(C_GuildInfo and C_GuildInfo.GuildRoster)
    end
end

function G.noteActivity(name)
    local now=GetTime()
    if not G.isOnline(name,now) then
        if S.UI then S.UI.dirty=true end
        G.requestRoster(now)
    end
    G.activity[name]=now
end

function G.isOnline(name,now)
    local member=G.roster[name]
    if not member then return false end
    local activity=G.activity[name]
    return member.online==true or (activity~=nil and (now or GetTime())-activity<90)
end

function G.own()
    local data=G.key and S.character.guildData[G.key] or {events={},signups={}}
    return {professions=S.character.professions,events=data.events,signups=data.signups,signupTimes=data.signupTimes or {},calendarRevision=data.calendarRevision or 0}
end

function G.profiles()
    local result={[S.me]=G.own()}
    local guild=G.key and S.db.guilds[G.key]
    local members=guild and guild.members or {}
    local calendars=guild and guild.calendars or {}
    for name in pairs(G.roster) do
        if name~=S.me then
            local member=members[name];local calendar=calendars[name]
            -- Current clients send a compact calendar before the large recipe
            -- profile. A newer legacy-only profile still works after a downgrade.
            local legacy=member and not calendar or member and calendar and member.sentAt and member.sentAt>calendar.sentAt
                and member.version and M.newer("0.6.0",member.version)
            local calendarAllowed=S.Access.can("calendarWrite",name)
            if member or calendar and calendarAllowed then
                local schedule=calendarAllowed and (calendar and not legacy and calendar or member) or nil
                result[name]={professions=member and S.Access.can("recipesWrite",name) and member.professions or {},
                    events=schedule and schedule.events or {},signups=schedule and schedule.signups or {},
                    signupTimes=schedule and schedule.signupTimes or {},version=member and member.version,
                    sentAt=member and member.sentAt,receivedAt=member and member.receivedAt}
            end
        end
    end
    return result
end

-- Called by the visible status panel only; count each completed snapshot once.
function G.syncReport()
    local report={members={},online=0,onlineProfiles=0,profiles=0,catalogs=0,outgoing=0}
    if not G.key then return report end
    local guild=S.db.guilds[G.key]
    local workshop=guild.workshop or {}
    local now=GetTime();local catalogs=workshop.catalogs or {}
    local pendingCatalogs=S.Workshop and S.Workshop.transfers[S.Workshop.catalogPrefix] or {}
    local function count(rows) local n=0;for _ in pairs(rows or {}) do n=n+1 end;return n end
    local function progress(transfer)
        if transfer then return transfer.got.."/"..transfer.count end
    end
    for name,member in pairs(G.roster) do
        if name~=S.me then
            local profile=guild.members[name];local catalog=catalogs[name]
            local incoming=G.transfers[name];local crafting=pendingCatalogs[name]
            local online=G.isOnline(name,now)
            if online then report.online=report.online+1 end
            if profile then
                report.profiles=report.profiles+1
                if online then report.onlineProfiles=report.onlineProfiles+1 end
                if profile.recipeCount==nil then
                    profile.recipeCount=0
                    for _,profession in pairs(profile.professions or {}) do profile.recipeCount=profile.recipeCount+count(profession.recipes) end
                end
            end
            if catalog then report.catalogs=report.catalogs+1;catalog.entryCount=catalog.entryCount or count(catalog.entries) end
            if online or profile or catalog or incoming or crafting then
                report.members[#report.members+1]={name=name,online=online,version=profile and profile.version,
                    professions=profile and count(profile.professions),recipes=profile and profile.recipeCount,
                    catalog=catalog and catalog.entryCount,profileAt=profile and (profile.receivedAt or profile.sentAt),
                    catalogAt=catalog and (catalog.receivedAt or catalog.sentAt),
                    profileProgress=progress(incoming),catalogProgress=progress(crafting),
                    stalled=(incoming and now-(incoming.lastProgress or incoming.started)>=30) or (crafting and now-(crafting.lastProgress or crafting.started)>=30)}
            end
        end
    end
    report.outgoing=math.max(0,#G.queue-G.queueIndex+1)+math.max(0,#G.calendarQueue-G.calendarIndex+1)
    for _,queue in pairs(S.Workshop and S.Workshop.queues or {}) do
        report.outgoing=report.outgoing+math.max(0,#(queue.messages or {})-queue.index+1)
    end
    report.planned=G.sendAt~=nil or G.calendarAt~=nil or S.Workshop and (S.Workshop.catalogAt~=nil or S.Workshop.ordersAt~=nil or S.Workshop.offersAt~=nil or S.Workshop.categoryAt~=nil)
    table.sort(report.members,function(a,b) if a.online~=b.online then return a.online==true end;return a.name<b.name end)
    return report
end

function G.scheduleCalendar(delay)
    if not G.key then return end
    local data=S.character.guildData[G.key];data.calendarRevision=(data.calendarRevision or 0)+1
    if not S.db.settings.share then return end
    local at=GetTime()+(delay or 1)
    G.calendarAt=math.min(G.calendarAt or at,at)
    -- Only send a large legacy profile for this small change if an online
    -- peer is still on an older (or unknown) version.
    local legacy=not G.calendarRegistered
    for name,member in pairs(G.roster) do
        if name~=S.me and G.isOnline(name) then
            local profile=S.db.guilds[G.key].members[name]
            if not profile or not profile.version or M.newer("0.6.0",profile.version) then legacy=true;break end
        end
    end
    if legacy then
        local legacyAt=GetTime()+5;G.sendAt=math.min(G.sendAt or legacyAt,legacyAt)
    end
end

function G.publishCalendar()
    if not G.key or not S.db.settings.share or not G.calendarRegistered then return end
    local own=G.own();local now=time()
    for id,event in pairs(own.events) do if event.startAt<now-86400 then own.events[id]=nil end end
    local live={}
    for _,event in ipairs(M.events(G.profiles(),now)) do live[event.id]=true end
    for id in pairs(own.signups) do if not live[id] then own.signups[id]=nil;own.signupTimes[id]=nil end end
    local profile=S.Access.can("calendarWrite") and own or {events={},signups={},signupTimes={},calendarRevision=own.calendarRevision}
    local payload=W.encodeCalendar(profile,G.key,S.me,now)
    G.counter=G.counter+1
    G.calendarQueue=W.chunks(payload,tostring(now)..tostring(G.counter)) or {};G.calendarIndex=1
end

function G.schedule(delay)
    if G.key and S.db.settings.share then
        local at=GetTime()+(delay or 3)
        G.sendAt=math.min(G.sendAt or at,at);G.calendarAt=math.min(G.calendarAt or at,at)
    end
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
    for id in pairs(own.signups) do if not live[id] then own.signups[id]=nil;own.signupTimes[id]=nil end end
    local outbound={professions=S.Access.can("recipesWrite") and own.professions or {},
        events=S.Access.can("calendarWrite") and own.events or {},signups=S.Access.can("calendarWrite") and own.signups or {}}
    local policy=S.Access.policy()
    if S.Access.can("managePermissions") and policy.revision>0 then outbound.policy=policy end
    local payload,err=W.encode(outbound,G.key,S.me,now)
    if not payload then S.status(err);return end
    G.counter=G.counter+1
    local token=tostring(now)..tostring(G.counter)
    -- The regular sender starts this snapshot only after the previous queue
    -- completes. Receivers commit only a complete matching transfer.
    G.queue=W.chunks(payload,token) or {};G.queueIndex=1
end

function G.request(background)
    if not G.key then if not background then S.status("Du bist derzeit in keiner Gilde.") end;return false end
    if not S.db.settings.share then if not background then S.status("Datenaustausch ist in den Einstellungen ausgeschaltet.") end;return false end
    if not G.registered then if not background then S.status("Addon-Nachrichten sind auf diesem Client nicht verfügbar.") end;return false end
    local now=GetTime()
    if G.lastRequest and now-G.lastRequest<60 then
        if background then G.hourlyAt=G.lastRequest+60 else S.status("Neue Gildenabfrage ist nach 60 Sekunden möglich.") end
        return false
    end
    G.lastRequest=now
    G.deferFullRefresh(now)
    G.requestRoster(now)
    -- The addon channel is invisible. Never use SendChatMessage or chat output.
    C.call(C_ChatInfo.SendAddonMessage,G.prefix,"Q","GUILD")
    if G.calendarRegistered then C.call(C_ChatInfo.SendAddonMessage,G.calendarPrefix,"Q","GUILD") end
    if S.Workshop then S.Workshop.request() end
    G.schedule(2+math.random()*8)
    if not background then S.status("Gildendaten angefragt. Den Fortschritt siehst du unter Einstellungen.") end
    return true
end

-- Targeted repair queries stay in the guild addon channel, so only the
-- named sender repeats its snapshot. Older clients safely ignore Q:<name>.
function G.queryKind(message)
    if message=="Q" then return "all" end
    if message:sub(1,2)=="Q:" then return message:sub(3)==S.me and "target" or false end
end

function G.clearRecovery(prefix,sender)
    local requests=G.repairRequests and G.repairRequests[prefix]
    if requests then requests[sender]=nil end
end

function G.checkStalledTransfers(now)
    if not G.key or not S.db.settings.share or G.repairAt and now<G.repairAt then return false end
    G.repairAt=now+10
    local streams={[G.prefix]=G.transfers,[G.calendarPrefix]=G.calendarTransfers}
    for prefix,transfers in pairs(S.Workshop and S.Workshop.transfers or {}) do streams[prefix]=transfers end
    G.repairRequests=G.repairRequests or {}
    for prefix,transfers in pairs(streams) do
        for sender,transfer in pairs(transfers) do
            if G.isOnline(sender,now) and now-(transfer.lastProgress or transfer.started)>=30 then
                local requests=G.repairRequests[prefix] or {};G.repairRequests[prefix]=requests
                local record=requests[sender] or {attempts=0,at=0}
                if record.attempts<2 and (record.attempts==0 or now-record.at>=60) then
                    if G.sendPacket(prefix,"Q:"..sender) then
                        record.attempts=record.attempts+1;record.at=now;requests[sender]=record
                    end
                    return true
                end
            end
        end
    end
    return false
end

function G.message(prefix,message,channel,sender)
    if S.Workshop and S.Workshop.message(prefix,message,channel,sender) then return end
    if (prefix~=G.prefix and prefix~=G.calendarPrefix) or channel~="GUILD" or not G.key or not S.db.settings.share
        or type(message)~="string" or #message>240 then return end
    sender=M.character(sender,S.realm)
    if sender==S.me or not G.roster[sender] then return end
    G.noteActivity(sender)
    local now=GetTime();local query=G.queryKind(message)
    if query==false then return end
    if prefix==G.calendarPrefix then
        if query then
            local key="cal:"..query..":"..sender
            if not G.requestTimes[key] or now-G.requestTimes[key]>=60 then
                G.requestTimes[key]=now
                local at=now+2+math.random()*8;G.calendarAt=math.min(G.calendarAt or at,at)
            end
        elseif S.Access.can("calendarWrite",sender) then
            local payload=W.receive(G.calendarTransfers,sender,message,now)
            if payload then
                local snapshot=W.decodeCalendar(payload,G.key,sender,time())
                local collection=S.db.guilds[G.key].calendars
                local previous=collection[sender]
                if snapshot and (not previous or snapshot.revision>=previous.revision and snapshot.sentAt>=previous.sentAt) then
                    collection[sender]=snapshot;G.clearRecovery(prefix,sender);G.reconcileSignups();S.refresh()
                    if S.checkLoginReminders then S.checkLoginReminders() end
                end
            end
        end
        return
    end
    if query then
        local key="profile:"..query..":"..sender
        if not G.requestTimes[key] or now-G.requestTimes[key]>=60 then
            G.requestTimes[key]=now
            if query=="all" then G.deferFullRefresh(now) end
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
            if not S.Access.can("recipesWrite",sender) then profile.professions={};profile.recipeCount=0 end
            if not S.Access.can("calendarWrite",sender) then profile.events={};profile.signups={} end
            local members=S.db.guilds[G.key].members
            local previous=members[sender]
            if previous and previous.sentAt and previous.sentAt>profile.sentAt then return end
            members[sender]=profile;G.clearRecovery(prefix,sender)
            S.Workshop.scheduleCategoryLookup()
            if S.checkLoginReminders then S.checkLoginReminders() end
            if profile.version and M.newer(profile.version,S.version) then
                S.status("Neuere Addon-Version "..profile.version.." in der Gilde erkannt. Bitte Salon Addon über CurseForge aktualisieren.")
            end
            S.refresh()
        end
    end
end

-- A thrown API error is different from a successful call returning no result.
-- Keep the packet queued and slow down retries instead of skipping a fragment.
function G.sendPacket(prefix,message)
    local now=GetTime()
    if G.retryAt and now<G.retryAt then return false end
    local ok,result=pcall(C_ChatInfo and C_ChatInfo.SendAddonMessage,prefix,message,"GUILD")
    if issecretvalue and issecretvalue(result) then ok=false;result=nil end
    local success=Enum and Enum.SendAddonMessageResult and Enum.SendAddonMessageResult.Success or 0
    if ok and (result==nil or result==true or result==success or result==0) then
        G.retryAt=nil;G.sendFailures=0;return true
    end
    G.sendFailures=(G.sendFailures or 0)+1
    G.retryAt=now+math.min(30,G.sendFailures)
    if G.sendFailures==3 then
        S.status("Gildendatenaustausch verzögert. Übertragung wird erneut versucht.")
    end
    return false
end

function G.tick(elapsed)
    if G.calendarAt and GetTime()>=G.calendarAt and not G.calendarQueue[G.calendarIndex] then G.calendarAt=nil;G.publishCalendar() end
    -- Finish the current snapshot before starting an updated one. Repeated
    -- guild queries must not replace its header halfway through the transfer.
    if G.sendAt and GetTime()>=G.sendAt and not G.queue[G.queueIndex] then G.sendAt=nil;G.publish() end
    G.elapsed=(G.elapsed or 0)+elapsed
    if G.elapsed<0.18 then return end
    G.elapsed=0
    local now=GetTime()
    if G.retryAt and now<G.retryAt then return end
    if G.checkStalledTransfers(now) then return end
    if G.key and S.db.settings.share and G.registered and G.hourlyAt and now>=G.hourlyAt then
        if G.request(true) then return end
    end
    if S.Workshop and S.Workshop.tick(true) then return end
    if G.key and S.db.settings.share and G.calendarQueue[G.calendarIndex] then
        if G.sendPacket(G.calendarPrefix,G.calendarQueue[G.calendarIndex]) then
            G.calendarIndex=G.calendarIndex+1
            if G.calendarIndex>#G.calendarQueue then G.calendarQueue={};G.calendarIndex=1 end
        end
        return
    end
    local message=G.queue[G.queueIndex]
    if not message or not G.key or not S.db.settings.share then
        if S.Workshop then S.Workshop.tick(false) end
        return
    end
    if G.bulkWorkshopNext and S.Workshop and S.Workshop.tick(false) then
        G.bulkWorkshopNext=false;return
    end
    if G.sendPacket(G.prefix,message) then
        G.bulkWorkshopNext=true
        G.queueIndex=G.queueIndex+1
        if G.queueIndex>#G.queue then G.queue={};G.queueIndex=1;S.refresh() end
    end
end

function G.createEvent(title,startAt,note,kind,instanceID,capacity)
    if not G.key then return false,"Für Gildentermine musst du in einer Gilde sein." end
    if not S.Access.can("calendarWrite") then return false,"Dein Gildenrang hat kein Schreibrecht für Termine." end
    title=M.clean(title,80);note=M.clean(note,180)
    kind=kind or "DUNGEON"
    if not M.kinds[kind] or title:match("^%s*$") or not M.number(startAt,time(),time()+90*86400) then
        return false,"Titel oder Instanz und einen gültigen zukünftigen Termin wählen."
    end
    local own=G.own();local count=0
    for id,event in pairs(own.events) do
        if event.startAt<time()-86400 then own.events[id]=nil else count=count+1 end
    end
    if count>=12 then return false,"Maximal 12 eigene aktive Termine." end
    S.character.eventCounter=(S.character.eventCounter or 0)+1
    local id=M.eventID(S.me,time(),S.character.eventCounter)
    local size=M.eventCapacity(kind,instanceID,title,capacity)
    own.events[id]={title=title,startAt=startAt,note=note,kind=kind,instanceID=instanceID,capacity=size}
    G.scheduleCalendar();S.refresh()
    return true,"Termin gespeichert. Gildenmitglieder sehen ihn nach der Synchronisierung."
end

function G.updateEvent(id,title,startAt,note,kind,instanceID,capacity)
    if not S.Access.can("calendarWrite") then return false,"Dein Gildenrang hat kein Schreibrecht für Termine." end
    if not G.key or not G.own().events[id] or not M.kinds[kind] then return false,"Nur eigene Termine können bearbeitet werden." end
    title=M.clean(title,80)
    if title:match("^%s*$") or not M.number(startAt,time(),time()+90*86400) then return false,"Titel und zukünftigen Zeitpunkt prüfen." end
    local size=M.eventCapacity(kind,instanceID,title,capacity)
    G.own().events[id]={title=title,startAt=startAt,note=M.clean(note,180),kind=kind,instanceID=instanceID,capacity=size}
    G.scheduleCalendar();S.refresh();return true,"Termin aktualisiert. Bestehende Anmeldungen bleiben erhalten."
end

function G.removeEvent(id)
    if not S.Access.can("calendarWrite") then S.status("Dein Gildenrang hat kein Schreibrecht für Termine.");return false end
    local own=G.own()
    if not own.events[id] then return false end
    own.events[id]=nil;own.signups[id]=nil;own.signupTimes[id]=nil;G.scheduleCalendar();S.refresh();return true
end

function G.signup(id,role)
    if not G.key or not S.Access.can("calendarWrite") then return false,"Kein Schreibrecht für Kalendertermine." end
    if role and not ({TANK=true,HEALER=true,DAMAGER=true})[role] then return false,"Bitte eine gültige Rolle wählen." end
    local selected
    for _,event in ipairs(M.events(G.profiles(),time())) do if event.id==id then selected=event;break end end
    if not selected then return false,"Zuerst einen aktuellen Gildentermin auswählen." end
    local own=G.own()
    if not role then
        own.signups[id]=nil;own.signupTimes[id]=nil;G.scheduleCalendar();S.refresh()
        return true,"Abmeldung gespeichert."
    end
    if selected.startAt<time() then return false,"Der Termin hat bereits begonnen." end
    if not own.signups[id] and selected.capacity and selected.mainCount+selected.reserveCount>=selected.capacity+selected.reserveLimit then
        return false,"Alle regulären Plätze und Reserveplätze sind belegt."
    end
    local at=own.signupTimes[id] or (own.signups[id] and 0 or time())
    local participants={}
    for _,signup in ipairs(selected.signups) do if signup.name~=S.me then participants[#participants+1]=signup end end
    participants[#participants+1]={name=S.me,role=role,at=at}
    selected.signups=participants;M.assignParticipants(selected)
    for _,signup in ipairs(selected.signups) do
        if signup.name==S.me then
            if signup.status=="overflow" then return false,"Alle passenden Plätze und Reserveplätze sind belegt." end
            own.signups[id]=role;own.signupTimes[id]=at;G.scheduleCalendar();S.refresh()
            return true,signup.status=="reserve" and "Als Reserve angemeldet." or "Für einen regulären Platz angemeldet."
        end
    end
    return false,"Anmeldung konnte nicht zugeordnet werden."
end

function G.inviteEvent(id)
    if not G.key or not S.Access.can("calendarRead") then return false,"Kein Leserecht für Kalendertermine." end
    local selected
    for _,event in ipairs(M.events(G.profiles(),time())) do if event.id==id then selected=event;break end end
    if not selected then return false,"Zuerst einen aktuellen Gildentermin auswählen." end
    local party=C_PartyInfo or {}
    local invite=party.InviteUnit or InviteUnit
    if type(invite)~="function" then return false,"Gruppeneinladungen sind auf diesem Client nicht verfügbar." end
    if C.call(party.CanInvite)==false then return false,"Du hast gerade kein Einladungsrecht in deiner Gruppe." end
    local category=LE_PARTY_CATEGORY_HOME or 1
    local occupied=math.max(1,C.call(GetNumGroupMembers,category) or 0)
    local free=math.max(0,(selected.capacity or 40)-occupied)
    local requested,offline,already,blocked=0,0,0,0
    for _,signup in ipairs(selected.signups) do
        if signup.status=="main" and signup.name~=S.me then
            local name=signup.name;local member=G.roster[name]
            local raidIndex=C.call(UnitInRaid,name)
            if C.call(UnitInParty,name)==true or raidIndex==true or type(raidIndex)=="number" and raidIndex>0 then
                already=already+1
            elseif not member or not G.isOnline(name) then offline=offline+1
            elseif requested>=free or C.call(party.CanInvite)==false then blocked=blocked+1
            else
                -- InviteUnit is a player-requested native action. WoW handles
                -- any confirmation required to turn a party into a raid.
                local ok,result=pcall(invite,name)
                if ok and result~=false then requested=requested+1 else blocked=blocked+1 end
            end
        end
    end
    local notice=requested.." Einladungen ausgelöst"
    if already>0 then notice=notice.." · "..already.." bereits in Gruppe" end
    if offline>0 then notice=notice.." · "..offline.." offline" end
    if blocked>0 then notice=notice.." · "..blocked.." derzeit nicht einladbar" end
    return requested>0,notice..". Reserve bleibt unberücksichtigt."
end

function G.reconcileSignups()
    local own=G.own()
    if not next(own.signups) then return end
    local changed=false
    for _,event in ipairs(M.events(G.profiles(),time())) do
        for _,signup in ipairs(event.signups) do
            if signup.name==S.me and signup.status=="overflow" then
                own.signups[event.id]=nil;own.signupTimes[event.id]=nil
                S.status("Anmeldung für "..event.title.." zurückgewiesen: alle Plätze sind belegt.");changed=true
            end
        end
    end
    if changed then G.scheduleCalendar();S.refresh() end
end
