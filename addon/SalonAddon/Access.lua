local _,S=...
local A={defaults={revision=0,recipesRead=99,recipesWrite=99,calendarRead=99,calendarWrite=99,adminRead=0}}
S.Access=A
function A.owner(name)
    return S.ruleset==S.ownerRuleset and S.owners and S.owners[name or S.me]==true
end
function A.policy()
    local G=S.Guild
    local cached=G.key and S.db.guilds[G.key].policy
    local author=cached and G.roster[cached.author]
    if cached and (A.owner(cached.author) or not author or author.rankIndex==0) then return cached end
    return A.defaults
end

function A.can(permission,name)
    local G=S.Guild;name=name or S.me
    if not G.key then return false end
    if A.owner(name) then return true end
    local member=G.roster[name]
    if not G.key or not member or type(member.rankIndex)~="number" then return false end
    if member.rankIndex==0 then return true end
    if permission=="managePermissions" then return false end
    local threshold=A.policy()[permission]
    return type(threshold)=="number" and member.rankIndex<=threshold
end

function A.canReadTab(index)
    if index==2 or index==3 or index==4 or index==5 then return A.can("recipesRead") end
    if index==6 then return A.can("calendarRead") end
    if index==7 then return A.can("adminRead") end
    return true
end

function A.set(permission,rank)
    if not A.can("managePermissions") then return false,"Nur Gildenleitung und feste Projektadmins können Rechte vergeben." end
    local valid=false;for _,key in ipairs(S.Model.permissionKeys) do if key==permission then valid=true end end
    if not valid or not S.Model.number(rank,0,99) then return false,"Ungültiger Rang." end
    local current=A.policy();local policy={author=S.me,revision=current.revision+1}
    for _,key in ipairs(S.Model.permissionKeys) do policy[key]=key==permission and rank or current[key] end
    if policy.recipesWrite>policy.recipesRead or policy.calendarWrite>policy.calendarRead then
        return false,"Schreibrechte müssen innerhalb der Ränge mit Leserecht liegen. Zuerst passende Schreib- bzw. Leserechte setzen."
    end
    S.db.guilds[S.Guild.key].policy=policy
    if S.Workshop then S.Workshop.invalidateCategories(false) end
    S.Guild.queue={};S.Guild.queueIndex=1;S.Guild.schedule(1);S.refresh()
    return true,"Rangrechte gespeichert; werden an die Gilde verteilt."
end
