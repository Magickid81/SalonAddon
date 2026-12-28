local _, S = ...
local M,C,W,G,A=S.Model,S.Client,S.Wire,S.Guild,S.Access
local T={catalogPrefix="SALONCAT",orderPrefix="SALONORDER",categoryPrefix="SALONCLASS",offerPrefix="SALONOFFER",queues={},transfers={},registered={}}
S.Workshop=T
local customerStates={OPEN=true,MATERIALS_SENT=true,RECEIVED=true,CANCELLED=true}
local crafterStates={ACCEPTED=true,DECLINED=true,MATERIALS_RECEIVED=true,CRAFTED=true,SHIPPED=true}
T.labels={OPEN="Angefragt",ACCEPTED="Angenommen – Material senden",DECLINED="Abgelehnt",MATERIALS_SENT="Material verschickt",MATERIALS_RECEIVED="Material erhalten",CRAFTED="Hergestellt",SHIPPED="Zurückgeschickt",RECEIVED="Abgeschlossen",CANCELLED="Storniert"}

local function number(value,low,high) return M.number(value,low,high) end
local function count(t) local n=0;for _ in pairs(t) do n=n+1 end;return n end
local function validName(name) return type(name)=="string" and #name>0 and #name<=80 and M.clean(name,80)==name end
local function validID(id,owner) return type(id)=="string" and #id<=150 and id:sub(1,#owner+1)==owner..":" and id:sub(#owner+2):match("^%d+:%d+$")~=nil end
local function copyMaterials(reagents,multiplier)
    local result={}
    for _,r in ipairs(reagents or {}) do result[#result+1]={itemID=r.itemID,count=r.count*multiplier} end
    return result
end
local function materialsString(materials)
    if not materials then return "?" end
    local rows={}
    for _,r in ipairs(materials) do rows[#rows+1]=r.itemID..":"..r.count end
    return table.concat(rows,",")
end
local function parseMaterials(value)
    if value=="?" then return nil,true end
    local rows,seen={},{}
    if value=="" then return rows,true end
    if #value>1600 then return nil,false end
    for part in (value..","):gmatch("(.-),") do
        local id,n=part:match("^(%d+):(%d+)$");id,n=tonumber(id),tonumber(n)
        if not number(id,1,10000000) or not number(n,1,10000000) or seen[id] or #rows>=24 then return nil,false end
        seen[id]=true;rows[#rows+1]={itemID=id,count=n}
    end
    table.sort(rows,function(a,b) return a.itemID<b.itemID end)
    return rows,true
end

function T.context(key)
    T.invalidateCrafts()
    T.queues={};T.transfers={};T.catalogAt=nil;T.ordersAt=nil;T.categoryAt=nil;T.offersAt=nil;T.requestAt=nil;T.requestTimes={};T.lastRequest=nil;T.repeatAt=nil;T.bulkCategoryNext=nil
    T.categoryLookup=nil;T.categoryLookupAt=nil;T.categoryAttempts={}
    T.scheduleCategoryLookup()
    if not key then return end
    local own=S.character.guildData[key]
    own.workshop=own.workshop or {needs={},orders={},replies={},counter=0,revision=0}
    own.workshop.tests=own.workshop.tests or {};own.workshop.recipeOffers=own.workshop.recipeOffers or {}
    local guild=S.db.guilds[key]
    guild.workshop=guild.workshop or {catalogs={},orders={}}
    guild.workshop.categories=guild.workshop.categories or {};guild.workshop.offers=guild.workshop.offers or {}
    T.requestAt=GetTime()+8+math.random()*10
    T.repeatAt=GetTime()+180
    T.scheduleCatalog(12);T.scheduleOrders(3);T.scheduleOffers(4)
end

function T.login()
    for _,prefix in ipairs({T.catalogPrefix,T.orderPrefix,T.categoryPrefix,T.offerPrefix}) do
        local registration=C.call(C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix,prefix)
        T.registered[prefix]=registration==true or registration==0 or registration==1
    end
end
function T.own() return G.key and S.character.guildData[G.key].workshop end
function T.cache() return G.key and S.db.guilds[G.key].workshop end
function T.enabled() return G.key and S.db.settings.share and A.can("recipesWrite") end
function T.scheduleCatalog(delay)
    if G.key then
        local at=GetTime()+(delay or 3)
        T.catalogAt=math.min(T.catalogAt or at,at);T.categoryAt=math.min(T.categoryAt or at,at)
    end
    T.scheduleCategoryLookup()
end
function T.scheduleOrders(delay)
    if G.key then local at=GetTime()+(delay or 1);T.ordersAt=math.min(T.ordersAt or at,at) end
end
function T.scheduleOffers(delay)
    if G.key then local at=GetTime()+(delay or 1);T.offersAt=math.min(T.offersAt or at,at) end
end
function T.changed()
    local own=T.own();own.revision=own.revision+1;T.scheduleOrders();S.refresh()
end

function T.localCatalog()
    local result={}
    for professionID,p in pairs(S.character.professions or {}) do
        for id,r in pairs(p.recipes) do
            if r.learned and (r.reagents or r.output or professionID==333) then
                local min,max=r.quantityMin,r.quantityMax
                if not number(min,1,10000) or not number(max,min,10000) then min,max=0,0 end
                result[id]={id=id,professionID=professionID,professionName=p.name,name=r.name,output=r.output,
                    min=min,max=max,skillUp=r.skillUp==true and r.skillVerified==true and p.rank<p.maximum,reagents=r.reagents,scannedAt=p.scannedAt or 0}
            end
        end
    end
    return result
end
function T.catalogs()
    local result={[S.me]=T.localCatalog()}
    local cache=T.cache()
    if cache then
        for name,profile in pairs(cache.catalogs) do
            if name~=S.me and G.roster[name] and A.can("recipesWrite",name) then result[name]=profile.entries end
        end
    end
    return result
end
-- Category metadata describes the recipe itself and is independent of who
-- knows it. Reuse native metadata from this account across its characters.
local function addCategory(result,pid,id,path,stamp)
    if type(path)~="table" or #path==0 then return end
    local byRecipe=result[pid] or {};result[pid]=byRecipe
    if not byRecipe[id] or stamp>byRecipe[id].stamp then byRecipe[id]={path=path,stamp=stamp} end
end

function T.invalidateCrafts() T.craftIndex=nil end

function T.invalidateCategories(localChanged)
    T.invalidateCrafts()
    if localChanged then T.localCategories=nil end
    T.allCategories=nil
end

function T.localCategoryIndex()
    if T.localCategories then return T.localCategories end
    local result={}
    for _,character in pairs(S.db.characters or {}) do
        for pid,p in pairs(character.professions or {}) do
            for id,r in pairs(p.recipes or {}) do addCategory(result,pid,id,r.category,p.scannedAt or 0) end
        end
    end
    for pid,entries in pairs(S.db.nativeRecipeCategories or {}) do
        for id,entry in pairs(entries) do addCategory(result,pid,id,entry.path,entry.stamp or 0) end
    end
    T.localCategories=result
    return result
end

function T.categoryIndex()
    if T.allCategories then return T.allCategories end
    local result={}
    for pid,entries in pairs(T.localCategoryIndex()) do
        for id,entry in pairs(entries) do addCategory(result,pid,id,entry.path,entry.stamp) end
    end
    local cache=T.cache()
    for name,p in pairs(cache and cache.categories or {}) do
        if G.roster[name] and A.can("recipesWrite",name) then
            for id,r in pairs(p.entries) do addCategory(result,r.professionID,id,r.path,r.scannedAt) end
        end
    end
    T.allCategories=result
    return result
end

function T.scheduleCategoryLookup()
    local now=GetTime()
    local at=math.max(now+1,(T.lastCategoryLookup or 0)+5)
    T.categoryLookupAt=math.min(T.categoryLookupAt or at,at)
end

local function categoryCandidates(now)
    local known=T.categoryIndex()
    local pending,seen={},{}
    T.categoryAttempts=T.categoryAttempts or {}
    local function add(pid,id)
        local key=pid..":"..id
        if seen[key] or known[pid] and known[pid][id] then return end
        seen[key]=true
        if T.categoryAttempts[key] and now-T.categoryAttempts[key]<60 then return end
        pending[#pending+1]={pid=pid,id=id,key=key}
    end
    for name,profile in pairs(G.profiles()) do
        if name==S.me or A.can("recipesWrite",name) then
            for pid,p in pairs(profile.professions or {}) do
                for id in pairs(p.recipes or {}) do add(pid,id) end
            end
        end
    end
    for _,catalog in pairs(T.catalogs()) do
        for id,r in pairs(catalog) do add(r.professionID,id) end
    end
    return pending
end

function T.tickCategoryLookup()
    local now=GetTime()
    if not T.categoryLookup and T.categoryLookupAt and now>=T.categoryLookupAt then
        T.categoryLookupAt=nil;T.lastCategoryLookup=now
        local pending=categoryCandidates(now)
        if #pending>0 then T.categoryLookup={rows=pending,index=1,nextAt=now,found=false} end
    end
    local job=T.categoryLookup
    if not job or now<job.nextAt then return end
    S.db.nativeRecipeCategories=S.db.nativeRecipeCategories or {}
    -- Keep native calls out of the rendering path and avoid a long frame.
    local cache={}
    local deadline=debugprofilestop and debugprofilestop()+1.5
    local last=job.index-1
    for i=job.index,math.min(#job.rows,job.index+11) do
        last=i
        local entry=job.rows[i]
        T.categoryAttempts[entry.key]=now
        local path=C.lookupRecipeCategory(entry.id,cache)
        if path then
            local byRecipe=S.db.nativeRecipeCategories[entry.pid] or {}
            S.db.nativeRecipeCategories[entry.pid]=byRecipe
            byRecipe[entry.id]={path=path,stamp=time()}
            job.found=true
        end
        if deadline and debugprofilestop()>=deadline then break end
    end
    job.index=last+1;job.nextAt=now+.1
    if job.index>#job.rows then
        T.categoryLookup=nil
        if job.found then
            T.invalidateCategories(true)
            if G.key then
                local at=GetTime()+2
                T.categoryAt=math.min(T.categoryAt or at,at)
            end
            S.refresh()
        end
    end
end

local function craftIndex()
    if T.craftIndex then return T.craftIndex end
    local grouped={}
    for name,catalog in pairs(T.catalogs()) do
        for id,recipe in pairs(catalog) do
            if recipe.output then
                local group=grouped[id]
                if not group then
                    group={id=id,name=recipe.name,output=recipe.output,professionID=recipe.professionID,
                        professionName=recipe.professionName,crafters={},searchNames={}}
                    grouped[id]=group
                end
                group.crafters[#group.crafters+1]={name=name,recipe=recipe}
                group.searchNames[recipe.name.." "..recipe.professionName]=true
            end
        end
    end
    local rows={}
    for _,group in pairs(grouped) do
        local aliases={};for name in pairs(group.searchNames) do aliases[name:lower()]=true end
        group.searchNames=aliases
        table.sort(group.crafters,function(a,b)
            local onlineA=G.isOnline(a.name)
            local onlineB=G.isOnline(b.name)
            if onlineA~=onlineB then return onlineA end
            return a.name<b.name
        end)
        rows[#rows+1]=group
    end
    table.sort(rows,function(a,b) return a.name<b.name end)
    T.craftIndex=rows
    return rows
end

function T.findCrafts(query)
    local catalog=craftIndex()
    local itemID=tonumber(query:match("item:(%d+)"))
    local spellID=tonumber(query:match("enchant:(%d+)") or query:match("spell:(%d+)"))
    local needle=query:lower();local rows={}
    for _,group in ipairs(catalog) do
        local match=needle=="" or itemID and group.output==itemID or spellID and group.id==spellID
        if not match and not itemID and not spellID then
            for name in pairs(group.searchNames) do if name:find(needle,1,true) then match=true;break end end
            if not match then
                local itemName=group.itemName or C.itemName(group.output)
                if not itemName:find("Gegenstand #",1,true) then group.itemName=itemName end
                match=itemName:lower():find(needle,1,true)~=nil
            end
        end
        if match then rows[#rows+1]=group end
    end
    return rows
end

function T.skillRecipes(query)
    local rows={};local needle=query:lower();local now=time()
    for _,r in pairs(T.localCatalog()) do
        if r.skillUp and r.reagents and now-r.scannedAt<=M.STALE and (r.name.." "..r.professionName):lower():find(needle,1,true) then rows[#rows+1]=r end
    end
    table.sort(rows,function(a,b) return a.name<b.name end)
    return rows
end

-- A material may be requested manually and by several skill plans. Keep
-- their local contributions separate while publishing the largest requested
-- quantity (the existing wire format carries a single amount per material).
local function needSources(need)
    local sources={}
    if not need then return sources end
    if type(need.sources)=="table" then
        for key,source in pairs(need.sources) do sources[key]=source end
    else
        local note=need.note or ""
        local key=note:match("%(Skillen%)$") and "plan:"..note or "manual"
        sources[key]={amount=need.amount,note=note}
    end
    return sources
end

local function aggregateNeed(sources)
    local selected,selectedKey
    for key,source in pairs(sources) do
        if not selected or source.amount>selected.amount
            or source.amount==selected.amount and (key=="manual" or selectedKey~="manual" and key<selectedKey) then
            selected,selectedKey=source,key
        end
    end
    if not selected then return nil end
    return {amount=selected.amount,note=selected.note,sources=sources,sourceKey=selectedKey}
end

local function skillPlanNote(recipe)
    return M.clean(recipe.professionName..": "..recipe.name.." (Skillen)",120)
end

function T.skillPlanKey(recipe)
    return "plan:"..skillPlanNote(recipe)
end

function T.skillPlanNeedCount(key)
    local own=T.own();local n=0
    if type(key)~="string" or key:sub(1,5)~="plan:" or not own then return 0 end
    for _,need in pairs(own.needs) do if needSources(need)[key] then n=n+1 end end
    return n
end

function T.needSkillPlan(itemID)
    local own=T.own()
    local need=own and own.needs[itemID]
    if not need then return nil,0 end
    local aggregate=aggregateNeed(needSources(need))
    local key=aggregate and aggregate.sourceKey
    if key and key:sub(1,5)=="plan:" then return key,T.skillPlanNeedCount(key) end
    return nil,0
end

function T.withdrawMaterialNeed(itemID)
    local own=T.own()
    if not own or not own.needs[itemID] then return false,"Kein eigenes Materialgesuch vorhanden." end
    own.needs[itemID]=nil;T.changed()
    return true,"Eigenes Materialgesuch zurückgezogen."
end

function T.withdrawSkillPlanNeeds(key)
    local own=T.own()
    if not own or T.skillPlanNeedCount(key)==0 then return false,"Keine offenen Gesuche dieses Skillplans." end
    local removed=0
    for itemID,need in pairs(own.needs) do
        local sources=needSources(need)
        if sources[key] then
            sources[key]=nil;own.needs[itemID]=aggregateNeed(sources);removed=removed+1
        end
    end
    T.changed()
    return true,removed.." Materialgesuche dieses Skillplans zurückgezogen."
end

function T.skillPlan(id,crafts)
    if not T.enabled() or not number(crafts,1,10000) then return false,"Gildenaustausch, Schreibrecht und gültige Herstellungsanzahl werden benötigt." end
    local r=T.localCatalog()[id]
    if not r or not r.skillUp or not r.reagents or time()-r.scannedAt>M.STALE then return false,"Dieses Rezept ist aktuell nicht als Skill-Rezept erfasst." end
    local own=T.own();local rows,missing,unknown=M.materials(r.reagents,crafts,C.count)
    if unknown>0 then return false,"Für den fehlenden Bestand bitte zuerst deine persönliche Bank öffnen. Alternativ ein konkretes Materialgesuch anlegen." end
    local note=skillPlanNote(r);local key=T.skillPlanKey(r);local updates={}
    for itemID,need in pairs(own.needs) do
        local sources=needSources(need)
        if sources[key] then sources[key]=nil;updates[itemID]=aggregateNeed(sources) or false end
    end
    for _,row in ipairs(rows) do
        if row.short>0 then
            local prior=updates[row.itemID]
            if prior==nil then prior=own.needs[row.itemID] end
            local sources=needSources(prior)
            sources[key]={amount=row.short,note=note}
            updates[row.itemID]=aggregateNeed(sources)
        end
    end
    local total=count(own.needs)
    for itemID,need in pairs(updates) do
        if need and not own.needs[itemID] then total=total+1
        elseif not need and own.needs[itemID] then total=total-1 end
    end
    if total>50 then return false,"Zu viele Materialgesuche. Entferne zuerst nicht mehr benötigte Einträge." end
    if next(updates) then
        for itemID,need in pairs(updates) do own.needs[itemID]=need or nil end
        T.changed()
    end
    if missing==0 then return true,"Du hast bereits alle Materialien für diesen Skillplan." end
    return true,"Fehlende Materialien wurden als Gesuche übernommen. Prüfe deinen Bedarf nach Erhalt erneut."
end

local function offerMatches(item,query)
    local id=query:match("item:(%d+)") or query:match("^%s*(%d+)%s*$")
    if id then return item.itemID==tonumber(id) end
    return (item.name.." "..(item.professionName or "")):lower():find(query:lower(),1,true)~=nil
end

local function identifyRecipe(item,catalog)
    local name=item.name:gsub("^[^:]+:%s*",""):lower()
    local match,count=nil,0
    for _,r in ipairs(catalog) do
        if (not item.professionID or r.professionID==item.professionID) and r.name:lower()==name then
            match=r;count=count+1
        end
    end
    item.matchCount=count
    if count==1 then item.recipe=match end
end

local function describeOffer(item,profiles,now)
    local r=item.recipe
    item.members={};item.counts={known=0,missing=0,stale=0,unknown=0}
    if not r then item.ownLabel="Rezept nicht eindeutig zugeordnet";return end
    for name in pairs(G.roster) do
        if name~=S.me then
            local p=profiles[name];local state=M.recipeStatus(r,p,now);item.counts[state]=item.counts[state]+1
            if state=="missing" then
                local profession=p.professions[r.professionID]
                item.members[#item.members+1]={name=name,rank=profession.rank,maximum=profession.maximum}
            end
        end
    end
    table.sort(item.members,function(a,b) return a.name<b.name end)
    item.ownState,item.ownLabel=M.recipeStatus(r,profiles[S.me],now)
end

function T.offerEligibility(item)
    local requirement=C.recipeRequirement(item)
    if not requirement then return nil end
    for _,member in ipairs(item.members or {}) do
        member.skillReady=member.rank>=requirement.rank
    end
    table.sort(item.members or {},function(a,b)
        if a.skillReady~=b.skillReady then return a.skillReady end
        return a.name<b.name
    end)
    local professionID=item.recipe and item.recipe.professionID or item.professionID
    local own=S.character.professions[professionID]
    return requirement,own and own.rank or nil
end

function T.recipeOffers(query)
    local results={}
    for _,item in pairs(C.recipeInventory()) do
        if offerMatches(item,query) then results[#results+1]=item end
    end
    if #results==0 then return results end
    local profiles=G.profiles();local catalog=M.catalog(profiles);local now=time()
    local own=T.own()
    for _,item in ipairs(results) do
        identifyRecipe(item,catalog);describeOffer(item,profiles,now)
        item.published=own and own.recipeOffers[item.itemID]
    end
    table.sort(results,function(a,b) return a.name<b.name end)
    return results
end

function T.guildRecipeOffers(query)
    local grouped={}
    local function add(name,offers)
        for id,offer in pairs(offers or {}) do
            local row=grouped[id]
            if not row then
                row={itemID=id,name=offer.name,professionID=offer.professionID,
                    professionName=offer.professionName,providers={}}
                grouped[id]=row
            end
            row.providers[#row.providers+1]={name=name,amount=offer.amount,publishedAt=offer.publishedAt}
            if name==S.me then row.published=offer end
        end
    end
    local own,cache=T.own(),T.cache()
    if own then add(S.me,own.recipeOffers) end
    for name,p in pairs(cache and cache.offers or {}) do
        if name~=S.me and G.roster[name] and A.can("recipesWrite",name) then add(name,p.offers) end
    end
    local rows={}
    for _,row in pairs(grouped) do
        if offerMatches(row,query) then rows[#rows+1]=row end
    end
    if #rows==0 then return rows end
    local profiles=G.profiles();local catalog=M.catalog(profiles);local now=time()
    for _,row in ipairs(rows) do
        identifyRecipe(row,catalog);describeOffer(row,profiles,now)
        table.sort(row.providers,function(a,b) return a.name<b.name end)
    end
    table.sort(rows,function(a,b) return a.name<b.name end)
    return rows
end

function T.publishRecipeOffer(id,amount)
    if not T.enabled() then return false,"Gildenaustausch und Schreibrecht werden benötigt." end
    local item=C.recipeInventory()[id]
    if not item or not number(amount,1,math.min(100000,(item.bags or 0)+(item.bank or 0))) then
        return false,"Bitte eine verfügbare Stückzahl aus Taschen oder Bank angeben."
    end
    local own=T.own()
    if not own.recipeOffers[id] and count(own.recipeOffers)>=50 then return false,"Maximal 50 Rezeptangebote." end
    own.recipeOffers[id]={amount=amount,name=item.name,professionID=item.professionID,professionName=item.professionName,publishedAt=time()}
    own.revision=own.revision+1;T.scheduleOffers();S.refresh()
    return true,"Rezeptangebot gespeichert. Es wird unsichtbar an die Gilde übertragen."
end

function T.withdrawRecipeOffer(id)
    local own=T.own()
    if not own or not own.recipeOffers[id] then return false,"Kein eigenes Angebot vorhanden." end
    own.recipeOffers[id]=nil
    own.revision=own.revision+1;T.scheduleOffers();S.refresh()
    return true,"Rezeptangebot zurückgezogen."
end

function T.materialNeeds(query)
    local rows,names,plans={},{},{};local cache=T.cache()
    local exact=query:match("item:(%d+)") or query:match("^%s*(%d+)%s*$")
    local needle=query:lower()
    local catalogs
    local function confirmed(name,needs)
        for itemID,need in pairs(needs or {}) do
            if number(need.amount,1,100000) and (not exact or tonumber(exact)==itemID) then
                local row=rows[itemID]
                local itemName=names[itemID] or C.itemName(itemID);names[itemID]=itemName
                if exact or itemName:lower():find(needle,1,true) then
                    if not row then
                        row={itemID=itemID,name=itemName,people={},uses={}}
                        rows[itemID]=row
                    end
                    row.people[name]={name=name,amount=need.amount,note=need.note or ""}
                    -- A published skill plan may supply a category. Ordinary
                    -- recipe knowledge never creates a request.
                    if type(need.note)=="string" and need.note:match("%(Skillen%)$") then
                        if not plans[name] then
                            catalogs=catalogs or T.catalogs()
                            local byNote={}
                            for _,r in pairs(catalogs[name] or {}) do
                                local note=M.clean(r.professionName..": "..r.name.." (Skillen)",120)
                                byNote[note]=byNote[note] or {};byNote[note][#byNote[note]+1]=r
                            end
                            plans[name]=byNote
                        end
                        for _,r in ipairs(plans[name][need.note] or {}) do
                            for _,reagent in ipairs(r.reagents or {}) do
                                if reagent.itemID==itemID then
                                    row.uses[r.id]={id=r.id,professionID=r.professionID,professionName=r.professionName}
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    if T.own() then confirmed(S.me,T.own().needs) end
    if cache then
        for name,profile in pairs(cache.orders) do
            if G.roster[name] and name~=S.me and A.can("recipesWrite",name) then confirmed(name,profile.needs) end
        end
    end
    local list={};for _,row in pairs(rows) do list[#list+1]=row end
    table.sort(list,function(a,b) return a.name<b.name end)
    return list
end

function T.setNeed(itemID,amount,note)
    if not number(itemID,1,10000000) or not number(amount,0,100000) then return false,"Gültigen Gegenstand und Menge angeben." end
    if amount==0 then return T.withdrawMaterialNeed(itemID) end
    if not T.enabled() then return false,"Gildenaustausch und Schreibrecht werden benötigt." end
    local own=T.own()
    if not own.needs[itemID] and count(own.needs)>=50 then return false,"Maximal 50 Materialgesuche." end
    local cleanNote=M.clean(note,120)
    local sources=needSources(own.needs[itemID])
    local previous=aggregateNeed(sources)
    if previous and previous.sourceKey:sub(1,5)=="plan:" and previous.note==cleanNote then
        sources[previous.sourceKey]={amount=amount,note=cleanNote}
    else sources={manual={amount=amount,note=cleanNote}} end
    own.needs[itemID]=aggregateNeed(sources)
    T.changed();return true,"Materialgesuch in der Gilde gespeichert."
end

function T.quote(r,amount)
    if not r or not r.output or not r.reagents or not number(r.min,1,10000) or not number(r.max,r.min,10000)
        or not number(amount,1,10000) then return nil end
    local crafts=math.ceil(amount/r.min)
    local materials=copyMaterials(r.reagents,crafts)
    if #materials>24 then return nil end
    for _,material in ipairs(materials) do if material.count>10000000 then return nil end end
    return {crafts=crafts,min=crafts*r.min,max=crafts*r.max,materials=materials}
end

function T.order(id,crafter,amount)
    if not T.enabled() or crafter==S.me or not G.roster[crafter] or not A.can("recipesWrite",crafter) then return false,"Wähle einen berechtigten Hersteller aus der Gilde." end
    local r=(T.catalogs()[crafter] or {})[id]
    if not r or time()-r.scannedAt>M.STALE then return false,"Der Hersteller muss seinen Beruf aktuell erfassen." end
    local quote=T.quote(r,amount);if not quote then return false,"Material- oder Ausgabedaten fehlen. Bitte Hersteller neu erfassen lassen." end
    local own=T.own()
    if count(own.orders)>=100 then return false,"Auftragslimit erreicht. Abgeschlossene Aufträge archivieren." end
    own.counter=own.counter+1
    local orderID=M.eventID(S.me,time(),own.counter)
    own.orders[orderID]={crafter=crafter,recipeID=id,name=r.name,output=r.output,quantity=amount,crafts=quote.crafts,
        min=quote.min,max=quote.max,materials=quote.materials,state="OPEN"}
    T.changed();return true,"Bestellung gespeichert. Warte auf die Annahme durch den Hersteller.",orderID
end

function T.testOrder(id,amount)
    local own=T.own()
    if not own then return false,"Ein Gildencharakter wird benötigt." end
    local recipe=T.localCatalog()[id]
    local quote=T.quote(recipe,amount)
    if not quote or time()-recipe.scannedAt>M.STALE then
        return false,"Öffne deinen passenden Beruf und erfasse das Rezept erneut."
    end
    if count(own.tests)>=20 then return false,"Bitte zuerst alte Testaufträge archivieren." end
    own.counter=own.counter+1
    local orderID="TEST:"..M.eventID(S.me,time(),own.counter)
    own.tests[orderID]={crafter=S.me,recipeID=id,name=recipe.name,output=recipe.output,quantity=amount,crafts=quote.crafts,
        min=quote.min,max=quote.max,materials=quote.materials,state="OPEN"}
    S.refresh()
    return true,"Lokaler Testauftrag erstellt. Du kannst beide Rollen ausprobieren.",orderID
end

function T.orders()
    local rows={};local cache=T.cache();local own=T.own()
    if not own then return rows end
    local function add(requester,orders)
        for id,order in pairs(orders) do
            if requester==S.me or order.crafter==S.me then
                local remoteReply
                if order.crafter==S.me then remoteReply=own.replies[id]
                elseif G.roster[order.crafter] and A.can("recipesWrite",order.crafter) and cache.orders[order.crafter] then
                    remoteReply=cache.orders[order.crafter].replies[id]
                end
                local reply=remoteReply and remoteReply.requester==requester and remoteReply.state or nil
                local state=order.state
                if state=="OPEN" and (reply=="ACCEPTED" or reply=="DECLINED") then state=reply end
                if state=="MATERIALS_SENT" and (reply=="MATERIALS_RECEIVED" or reply=="CRAFTED" or reply=="SHIPPED") then state=reply end
                rows[#rows+1]={id=id,requester=requester,order=order,reply=reply,state=state,incoming=requester~=S.me}
            end
        end
    end
    add(S.me,own.orders)
    for id,order in pairs(own.tests or {}) do
        rows[#rows+1]={id=id,requester=S.me,order=order,state=order.state,incoming=false,test=true}
    end
    if cache then for name,p in pairs(cache.orders) do
        if name~=S.me and G.roster[name] and A.can("recipesWrite",name) then add(name,p.orders) end
    end end
    table.sort(rows,function(a,b)
        local terminalA=a.state=="RECEIVED" or a.state=="CANCELLED" or a.state=="DECLINED"
        local terminalB=b.state=="RECEIVED" or b.state=="CANCELLED" or b.state=="DECLINED"
        if terminalA~=terminalB then return not terminalA end
        return a.id>b.id
    end)
    return rows
end

function T.actions(row)
    if not row then return {} end
    local state=row.state
    if row.test then
        local nextActions={OPEN={"ACCEPTED","DECLINED"},ACCEPTED={"MATERIALS_SENT","CANCELLED"},
            MATERIALS_SENT={"MATERIALS_RECEIVED"},MATERIALS_RECEIVED={"CRAFTED"},CRAFTED={"SHIPPED"},
            SHIPPED={"RECEIVED"},RECEIVED={"ARCHIVE"},DECLINED={"ARCHIVE"},CANCELLED={"ARCHIVE"}}
        return nextActions[state] or {}
    end
    if not T.enabled() then return {} end
    if row.incoming then
        if state=="OPEN" then return {"ACCEPTED","DECLINED"} end
        if state=="MATERIALS_SENT" then return {"MATERIALS_RECEIVED"} end
        if state=="MATERIALS_RECEIVED" then return {"CRAFTED"} end
        if state=="CRAFTED" then return {"SHIPPED"} end
    else
        if state=="OPEN" then return {"CANCELLED"} end
        if state=="ACCEPTED" then return {"MATERIALS_SENT","CANCELLED"} end
        if state=="SHIPPED" then return {"RECEIVED"} end
        if state=="RECEIVED" or state=="DECLINED" or state=="CANCELLED" then return {"ARCHIVE"} end
    end
    return {}
end

function T.transition(id,state)
    local row
    for _,r in ipairs(T.orders()) do if r.id==id then row=r;break end end
    local allowed=false;for _,action in ipairs(T.actions(row)) do if action==state then allowed=true end end
    if not allowed then return false,"Diese Änderung ist für den aktuellen Auftragsstand nicht möglich." end
    local own=T.own()
    if row.test then
        if state=="ARCHIVE" then own.tests[id]=nil else own.tests[id].state=state end
        S.refresh();return true,"Testauftrag: Schritt bestätigt."
    end
    if state=="ACCEPTED" then
        local r=T.localCatalog()[row.order.recipeID];local quote=T.quote(r,row.order.quantity)
        if not quote or time()-r.scannedAt>M.STALE or r.output~=row.order.output or quote.crafts~=row.order.crafts
            or quote.min~=row.order.min or quote.max~=row.order.max or materialsString(quote.materials)~=materialsString(row.order.materials) then
            return false,"Rezept oder Materialien stimmen nicht mit deinem aktuellen Beruf überein. Neu erfassen oder ablehnen."
        end
    end
    if row.incoming then
        if not own.replies[id] and count(own.replies)>=200 then return false,"Zu viele gespeicherte Auftragsantworten." end
        own.replies[id]={requester=row.requester,state=state}
    elseif state=="ARCHIVE" then
        own.orders[id]=nil
        if own.unreadOrders then own.unreadOrders[id]=nil end
    else own.orders[id].state=state end
    T.changed();return true,"Auftragsstand gespeichert."
end

function T.encode(kind,now)
    local lines={};local own=T.own()
    if not own then return nil end
    W.row(lines,"H",2,G.key,S.me,now,kind,own.revision)
    if T.enabled() then
        if kind=="C" then
            for _,r in pairs(T.localCatalog()) do
                W.row(lines,"C",r.id,r.professionID,r.professionName,r.name,r.output or 0,r.min,r.max,r.skillUp and 1 or 0,r.scannedAt,materialsString(r.reagents))
            end
        elseif kind=="K" then
            local categories=T.localCategoryIndex()
            for pid,p in pairs(S.character.professions) do
                for id in pairs(p.recipes) do
                    local entry=categories[pid] and categories[pid][id]
                    if entry and #entry.path<=6 then
                        W.row(lines,"K",id,pid,entry.stamp,unpack(entry.path))
                    end
                end
            end
        elseif kind=="F" then
            for id,offer in pairs(own.recipeOffers) do
                W.row(lines,"F",id,offer.amount,offer.name,offer.professionID or 0,offer.professionName or "Rezeptrollen",offer.publishedAt)
            end
        else
            for id,need in pairs(own.needs) do W.row(lines,"N",id,need.amount,need.note) end
            for id,o in pairs(own.orders) do
                W.row(lines,"O",id,o.crafter,o.recipeID,o.name,o.output,o.quantity,o.crafts,o.min,o.max,o.state,materialsString(o.materials))
            end
            for id,r in pairs(own.replies) do W.row(lines,"R",id,r.requester,r.state) end
        end
    end
    W.row(lines,"Z",#lines+1)
    local payload=table.concat(lines,"\n")
    if #payload<=W.MAX_BYTES then return payload end
end

function T.decode(payload,sender,kind,now)
    if type(payload)~="string" or #payload>W.MAX_BYTES then return nil end
    local p={entries={},orders={},replies={},needs={},offers={}};local i,ended=0,false
    for line in (payload.."\n"):gmatch("(.-)\n") do
        i=i+1;if ended or i>15000 then return nil end
        local f=W.fields(line)
        if i==1 then
            if #f~=7 or f[1]~="H" or f[2]~="2" or f[3]~=G.key or f[4]~=sender or f[6]~=kind
                or not number(tonumber(f[5]),1,now+300) or not number(tonumber(f[7]),0,1000000000) then return nil end
            p.sentAt=tonumber(f[5]);p.revision=tonumber(f[7])
        elseif f[1]=="Z" then
            if #f~=2 or tonumber(f[2])~=i then return nil end;ended=true
        elseif kind=="C" and f[1]=="C" then
            local id,pid,output,min,max,stamp=tonumber(f[2]),tonumber(f[3]),tonumber(f[6]),tonumber(f[7]),tonumber(f[8]),tonumber(f[10])
            if #f~=11 or not number(id,1,10000000) or not number(pid,1,100000) or #f[4]>100 or #f[5]>160
                or not number(output,0,10000000) or not number(min,0,10000) or not number(max,min,10000)
                or (f[9]~="0" and f[9]~="1") or not number(stamp,0,now+300) or p.entries[id] then return nil end
            local reagents,valid=parseMaterials(f[11]);if not valid then return nil end
            p.entries[id]={id=id,professionID=pid,professionName=M.clean(f[4],100),name=M.clean(f[5],160),output=output>0 and output or nil,
                min=min,max=max,skillUp=f[9]=="1",scannedAt=stamp,reagents=reagents}
        elseif kind=="K" and f[1]=="K" then
            local id,pid,stamp=tonumber(f[2]),tonumber(f[3]),tonumber(f[4])
            if #f<5 or #f>10 or not number(id,1,10000000) or not number(pid,1,100000)
                or not number(stamp,0,now+300) or p.entries[id] then return nil end
            local path={}
            for n=5,#f do
                if #f[n]==0 or #f[n]>100 then return nil end
                path[#path+1]=M.clean(f[n],100)
                if path[#path]=="" then return nil end
            end
            p.entries[id]={professionID=pid,scannedAt=stamp,path=path}
        elseif kind=="F" and f[1]=="F" then
            local id,amount,pid,stamp=tonumber(f[2]),tonumber(f[3]),tonumber(f[5]),tonumber(f[7])
            if #f~=7 or not number(id,1,10000000) or not number(amount,1,100000)
                or not number(pid,0,100000) or not number(stamp,1,now+300) or #f[4]==0 or #f[4]>160
                or #f[6]==0 or #f[6]>100 or p.offers[id] or count(p.offers)>=50 then return nil end
            p.offers[id]={amount=amount,name=M.clean(f[4],160),professionID=pid>0 and pid or nil,
                professionName=M.clean(f[6],100),publishedAt=stamp}
        elseif kind=="O" and f[1]=="N" then
            local id,amount=tonumber(f[2]),tonumber(f[3])
            if #f~=4 or not number(id,1,10000000) or not number(amount,1,100000) or #f[4]>120 or p.needs[id] or count(p.needs)>=50 then return nil end
            p.needs[id]={amount=amount,note=M.clean(f[4],120)}
        elseif kind=="O" and f[1]=="O" then
            local id,crafter,rid,output,qty,crafts,min,max=f[2],f[3],tonumber(f[4]),tonumber(f[6]),tonumber(f[7]),tonumber(f[8]),tonumber(f[9]),tonumber(f[10])
            if #f~=12 or not validID(id,sender) or not validName(crafter) or crafter==sender or not number(rid,1,10000000)
                or #f[5]>160 or not number(output,1,10000000) or not number(qty,1,10000) or not number(crafts,1,10000)
                or not number(min,qty,100000000) or not number(max,min,100000000) or not customerStates[f[11]] or p.orders[id] or count(p.orders)>=100 then return nil end
            local materials,valid=parseMaterials(f[12]);if not valid or not materials then return nil end
            p.orders[id]={crafter=crafter,recipeID=rid,name=M.clean(f[5],160),output=output,quantity=qty,crafts=crafts,min=min,max=max,state=f[11],materials=materials}
        elseif kind=="O" and f[1]=="R" then
            if #f~=4 or not validName(f[3]) or not validID(f[2],f[3]) or not crafterStates[f[4]] or p.replies[f[2]] or count(p.replies)>=200 then return nil end
            p.replies[f[2]]={requester=f[3],state=f[4]}
        else return nil end
    end
    if ended then
        if kind=="C" then p.entryCount=count(p.entries) end
        return p
    end
end

function T.request()
    if not G.key or not S.db.settings.share then return end
    local now=GetTime()
    if T.lastRequest and now-T.lastRequest<30 then return end
    T.lastRequest=now
    if T.registered[T.orderPrefix] then C.call(C_ChatInfo.SendAddonMessage,T.orderPrefix,"Q","GUILD") end
    if T.registered[T.catalogPrefix] then C.call(C_ChatInfo.SendAddonMessage,T.catalogPrefix,"Q","GUILD") end
    if T.registered[T.offerPrefix] then C.call(C_ChatInfo.SendAddonMessage,T.offerPrefix,"Q","GUILD") end
    T.scheduleOrders(2);T.scheduleCatalog(5);T.scheduleOffers(3)
end

function T.message(prefix,message,channel,sender)
    if prefix~=T.catalogPrefix and prefix~=T.orderPrefix and prefix~=T.categoryPrefix and prefix~=T.offerPrefix then return false end
    local cache=T.cache();sender=M.character(sender,S.realm)
    if not cache or not S.db.settings.share or channel~="GUILD" or not sender or sender==S.me or not G.roster[sender]
        or type(message)~="string" or #message>240 then return true end
    G.noteActivity(sender)
    local kind=prefix==T.catalogPrefix and "C" or prefix==T.categoryPrefix and "K" or prefix==T.offerPrefix and "F" or "O"
    local query=G.queryKind(message)
    if query==false then return true end
    if query then
        if not A.can("recipesRead",sender) then return true end
        local key=prefix..query..sender;local now=GetTime()
        if not T.requestTimes[key] or now-T.requestTimes[key]>60 then
            T.requestTimes[key]=now
            if kind=="C" or kind=="K" then T.scheduleCatalog(5+math.random()*15) elseif kind=="F" then T.scheduleOffers(2+math.random()*4) else T.scheduleOrders(2+math.random()*4) end
        end
        return true
    end
    if not A.can("recipesWrite",sender) then return true end
    T.transfers[prefix]=T.transfers[prefix] or {}
    local payload=W.receive(T.transfers[prefix],sender,message,GetTime())
    if payload then
        local profile=T.decode(payload,sender,kind,time());local collection=kind=="C" and cache.catalogs or kind=="K" and cache.categories or kind=="F" and cache.offers or cache.orders
        local before=collection[sender]
        if profile and (not before or profile.sentAt>=before.sentAt and (kind=="C" or kind=="K" or profile.revision>=before.revision)) then
            profile.receivedAt=time();collection[sender]=profile;G.clearRecovery(prefix,sender)
            if kind=="C" then T.invalidateCrafts();T.scheduleCategoryLookup() elseif kind=="K" then T.invalidateCategories(false) end
            if kind=="O" and S.UI and S.UI.workshopNotify then
                for id,order in pairs(profile.orders) do
                    local previous=before and before.orders[id]
                    if order.crafter==S.me and (not previous or previous.state~=order.state) then
                        S.UI.workshopNotify(id,sender,order,order.state~="OPEN" and T.labels[order.state] or nil)
                    end
                end
                local own=T.own()
                if own.unreadOrders and before then
                    for id,order in pairs(before.orders) do
                        if order.crafter==S.me and not profile.orders[id] then own.unreadOrders[id]=nil end
                    end
                end
                local removed=false
                for id,reply in pairs(own.replies) do
                    if reply.requester==sender and not profile.orders[id] and before and before.orders[id] then own.replies[id]=nil;removed=true end
                end
                if removed then T.changed() end
                for id,reply in pairs(profile.replies) do
                    local order=own.orders[id];local previous=before and before.replies[id]
                    if order and order.crafter==sender and reply.requester==S.me and (not previous or previous.state~=reply.state) then
                        S.UI.workshopNotify(id,sender,order,T.labels[reply.state])
                    end
                end
            end
            S.refresh()
        end
    end
    return true
end

function T.tick(ordersOnly)
    if not G.key or not S.db.settings.share then return false end
    local now=GetTime()
    if T.requestAt and now>=T.requestAt then T.requestAt=nil;G.request() end
    if T.repeatAt and now>=T.repeatAt then
        T.repeatAt=now+180+math.random()*30
        local own=T.own()
        if next(own.orders) or next(own.replies) or next(own.needs) then T.scheduleOrders(1) end
        if next(own.recipeOffers) then T.scheduleOffers(1) end
    end
    local prefix=ordersOnly and T.orderPrefix or T.catalogPrefix
    local field=ordersOnly and "ordersAt" or "catalogAt"
    if ordersOnly and (not T.registered[prefix] or not T.queues[prefix] and (not T[field] or now<T[field])) then
        prefix=T.offerPrefix;field="offersAt"
    end
    if not ordersOnly then
        local function ready(stream,scheduled)
            return T.registered[stream] and (T.queues[stream] or T[scheduled] and now>=T[scheduled])
        end
        if not ready(prefix,field) or T.bulkCategoryNext and ready(T.categoryPrefix,"categoryAt") then
            prefix=T.categoryPrefix;field="categoryAt"
        end
    end
    if not T.registered[prefix] then return false end
    local q=T.queues[prefix]
    if not q and T[field] and now>=T[field] then
        T[field]=nil
        local payload=T.encode(prefix==T.offerPrefix and "F" or ordersOnly and "O" or prefix==T.categoryPrefix and "K" or "C",time())
        if payload then
            T.counter=(T.counter or 0)+1
            q={messages=W.chunks(payload,tostring(time())..tostring(T.counter)),index=1};T.queues[prefix]=q
        else S.status("Handwerksdaten zu groß oder nicht verfügbar.") end
    end
    if not q or not q.messages then return false end
    if G.sendPacket(prefix,q.messages[q.index]) then
        if not ordersOnly then T.bulkCategoryNext=prefix==T.catalogPrefix end
        q.index=q.index+1
        if q.index>#q.messages then T.queues[prefix]=nil;S.refresh() end
    end
    return true
end
