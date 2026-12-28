local _,S=...
local U,T,C,G,M=S.UI,S.Workshop,S.Client,S.Guild,S.Model
local w=U.widgets
local text,button,edit,panel,scrollText=w.text,w.button,w.edit,w.panel,w.scrollText
local gold,muted,white=w.gold,w.muted,w.white

local actionLabels={ACCEPTED="Auftrag annehmen",DECLINED="Ablehnen",MATERIALS_SENT="Material verschickt",MATERIALS_RECEIVED="Material erhalten",CRAFTED="Hergestellt",SHIPPED="Ware zurückgeschickt",RECEIVED="Ware erhalten",CANCELLED="Stornieren",ARCHIVE="Archivieren"}

function U.itemIcon(parent,x,y,size)
    if parent.itemIcon then return parent.itemIcon end
    local icon=CreateFrame("Button",nil,parent,"BackdropTemplate")
    icon:SetPoint("TOPLEFT",x,-y);icon:SetSize(size,size)
    icon.texture=icon:CreateTexture(nil,"ARTWORK");icon.texture:SetAllPoints(icon)
    icon:SetScript("OnEnter",function(self)
        if self.itemID then
            GameTooltip:SetOwner(self,"ANCHOR_RIGHT");GameTooltip:SetHyperlink("item:"..self.itemID);GameTooltip:Show()
        end
    end)
    icon:SetScript("OnLeave",function() GameTooltip:Hide() end)
    parent.itemIcon=icon;return icon
end
function U.setItem(parent,itemID)
    local icon=parent.itemIcon;if not icon then return end
    icon.itemID=itemID
    local texture=itemID and C.call(C_Item and C_Item.GetItemIconByID,itemID)
    if not texture and itemID then local _,_,_,_,_,_,_,_,_,fallback=C.call(C_Item and C_Item.GetItemInfo,itemID);texture=fallback end
    icon.texture:SetTexture(texture or "Interface\\Icons\\INV_Misc_QuestionMark")
    icon:SetShown(itemID~=nil)
end

local function searchBox(page,x,y,width,hint)
    local field=edit(page,x,y,width,hint,240)
    field:SetScript("OnTextChanged",function() page.listPage=1;page.selected=nil;page.crafterIndex=1;U.dirty=true end)
    field:SetScript("OnEnterPressed",function(self) self:ClearFocus();U.dirty=true end)
    field:SetScript("OnReceiveDrag",function(self)
        local kind,id,link=GetCursorInfo()
        if kind=="item" and id then self:SetText(link or "item:"..id);ClearCursor() end
    end)
    return field
end
local function list(parent,x,y,width,height,number,onSelect)
    local container=panel(parent,x,y,width,height);container.rows={}
    local h=math.floor((height-2)/number)
    for i=1,number do
        local b=button(container,1,1+(i-1)*h,width-2,h-1,"",function(self) onSelect(self.data) end)
        U.itemIcon(b,6,5,math.min(30,h-10));b.label:ClearAllPoints();b.label:SetPoint("TOPLEFT",44,-7)
        b.label:SetSize(width-56,h-10);b.label:SetJustifyH("LEFT");container.rows[i]=b
    end
    return container
end
local function populate(container,rows,page,labelFn,idFn,selected)
    local size=#container.rows;local maxPage=math.max(1,math.ceil(#rows/size));local index=math.max(1,math.min(maxPage,page))
    for i,b in ipairs(container.rows) do
        local row=rows[(index-1)*size+i];b.data=row;b:SetShown(row~=nil)
        if row then
            b.label:SetText(labelFn(row));U.setItem(b,row.itemID or row.output or row.order and row.order.output)
            b:SetBackdropBorderColor(unpack(idFn(row)==selected and gold or {.20,.24,.31}))
        end
    end
    return index,maxPage
end
local function pager(page,x,y,width,field)
    button(page,x,y,55,30,"<",function() page[field]=math.max(1,page[field]-1);U.dirty=true end)
    local label=text(page,x+65,y+7,width-130,24,"",muted,12)
    button(page,x+width-55,y,55,30,">",function() page[field]=page[field]+1;U.dirty=true end)
    return label
end
local function materialList(parent,x,y,width,height)
    local scroll=CreateFrame("ScrollFrame",nil,parent,"UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT",x,-y);scroll:SetSize(width,height)
    local child=CreateFrame("Frame",nil,scroll);child:SetSize(width,height);scroll:SetScrollChild(child)
    local out={scroll=scroll,child=child,rows={}}
    for i=1,24 do
        local row=CreateFrame("Button",nil,child);row:SetPoint("TOPLEFT",0,-(i-1)*36);row:SetSize(width-10,34)
        U.itemIcon(row,0,1,32);row.label=text(row,42,1,width-62,33,"",white,13);row:Hide();out.rows[i]=row
        local function openMaterial()
            if out.onSelect and row.materialID then out.onSelect(row.materialID) end
        end
        row:SetScript("OnClick",openMaterial);row.itemIcon:SetScript("OnClick",openMaterial)
    end
    function out:set(materials,inventory)
        for i,row in ipairs(self.rows) do
            local material=materials and materials[i];row.materialID=material and material.itemID;row:SetShown(material~=nil)
            if material then
                U.setItem(row,material.itemID)
                local label=material.count.." × "..C.itemName(material.itemID)
                if inventory then
                    local bags,total=C.count(material.itemID)
                    local state="|cffe7bd65Bankstand unbekannt|r"
                    if bags and bags>=material.count or total and total>=material.count then state="|cff63d78cVorhanden|r"
                    elseif total then state="|cfff08b83Fehlen: "..math.max(0,material.count-total).."|r" end
                    label=label.."\nTaschen: "..(bags or "?").." · Bank: "..(bags and total and math.max(0,total-bags) or "?").." · "..state
                end
                row.label:SetText(label)
            end
        end
        self.child:SetHeight(math.max(height,(materials and #materials or 0)*36))
    end
    return out
end
U.makeMaterialList=materialList
local function selected(rows,id,key)
    for _,row in ipairs(rows) do if key(row)==id then return row end end
end
local function status(ok,msg) S.status(msg);U.dirty=true end
local function online(name) return G.roster[name] and G.roster[name].online and "online" or "offline" end
local function itemFromQuery(query)
    local exact=tonumber(query:match("item:(%d+)") or query:match("^%s*(%d+)%s*$"))
    if exact then return exact end
    local _,link=C.call(C_Item and C_Item.GetItemInfo,query)
    return type(link)=="string" and tonumber(link:match("item:(%d+)")) or nil
end

function U.workshopPage(page)
    page.workshop=true;page.mode="CRAFT";page.recipeMode="OWN";page.listPage=1;page.crafterIndex=1
    local modes={{"CRAFT","Herstellen lassen"},{"RECIPES","Rezepte anbieten"},{"MATERIALS","Wer braucht Material?"},{"SKILL","Meinen Beruf skillen"}}
    page.modeButtons={}
    for i,mode in ipairs(modes) do
        local b=button(page,8+(i-1)*164,5,156,34,mode[2],function()
            page.mode=mode[1];page.selected=nil;page.listPage=1;page.crafterIndex=1;page.search:SetText("");U.dirty=true
        end)
        b.label:SetFont(STANDARD_TEXT_FONT,12);page.modeButtons[mode[1]]=b
    end
    button(page,670,5,158,34,"Gilde abgleichen",function() G.request() end)
    page.scanButton=button(page,836,5,162,34,"Beruf erfassen",function()
        if page.mode=="RECIPES" then
            C.captureBagRecipes();C.scheduleBankRecipes();S.status("Bestand aktualisiert. Bankdaten werden beim Bankbesuch erfasst.")
        else S.scan() end
    end)
    page.search=searchBox(page,12,70,410,"Gegenstand / Rezept suchen oder Link hineinziehen")
    page.hint=text(page,445,60,550,48,"",white,13)
    page.offerOwn=button(page,445,62,254,32,"Meine Rezeptgegenstände",function()
        page.recipeMode="OWN";page.selected=nil;U.dirty=true
    end)
    page.offerGuild=button(page,710,62,280,32,"Angebote der Gilde",function()
        page.recipeMode="GUILD";page.selected=nil;U.dirty=true
    end)
    page.list=U.createRecipeTree(page,8,113,420,365,9,function(row)
        page.selected=row.id or row.itemID;page.crafterIndex=1
        if page.mode=="RECIPES" and page.recipeMode=="OWN" then page.quantity:SetText(tostring(row.published and row.published.amount or 1)) end
        U.dirty=true
    end)
    page.product=CreateFrame("Frame",nil,page);page.product:SetPoint("TOPLEFT",445,-112);page.product:SetSize(550,55)
    U.itemIcon(page.product,0,0,44)
    page.product.title=text(page.product,56,0,493,52,"",gold,17)
    page.info=scrollText(page,450,176,530,145)
    page.materials=materialList(page,450,286,530,174)
    page.materialTitle=text(page,450,263,530,24,"Material zum Versenden",gold,13)
    page.crafterPrev=button(page,450,207,42,30,"<",function() page.crafterIndex=math.max(1,page.crafterIndex-1);U.dirty=true end)
    page.crafterNext=button(page,948,207,42,30,">",function() page.crafterIndex=page.crafterIndex+1;U.dirty=true end)
    page.crafter=text(page,502,210,436,45,"",gold,14)
    page.quantity=edit(page,450,489,210,"Gewünschte Stückzahl",5);page.quantity:SetNumeric(true);page.quantity:SetText("1")
    page.quantity.hint:SetWidth(242)
    page.quantity:SetScript("OnTextChanged",function() U.dirty=true end)
    page.quantity:SetScript("OnEnterPressed",function(self) self:ClearFocus() end)
    page.note=edit(page,450,410,530,"Optional: Beruf / Rezept / Hinweis",120)
    page.withdraw=button(page,688,441,302,34,"Angebot zurückziehen",function()
        status(T.withdrawRecipeOffer(page.selected))
    end)
    page.withdrawNeed=button(page,450,350,260,32,"Eigenes Gesuch zurückziehen",function()
        page.materialSelection=nil;status(T.withdrawMaterialNeed(page.selected))
    end)
    page.withdrawNeedPlan=button(page,720,350,270,32,"Skillplan zurückziehen",function()
        page.materialSelection=nil;status(T.withdrawSkillPlanNeeds(page.needPlanKey))
    end)
    page.withdrawSkill=button(page,688,441,302,34,"Skillplan zurückziehen",function()
        status(T.withdrawSkillPlanNeeds(page.needPlanKey))
    end)
    page.action=button(page,688,487,302,34,"Bestellen",function()
        local qty=tonumber(page.quantity:GetText())
        if page.mode=="CRAFT" and page.activeCrafter and page.selected then
            local crafter=page.activeCrafter;local ok,msg,orderID
            if not T.quote(crafter.recipe,1) or time()-crafter.recipe.scannedAt>M.STALE then
                if crafter.name==S.me then S.scan() end
                return
            elseif not M.number(qty,1,10000) then
                S.status("Bitte eine Stückzahl zwischen 1 und 10000 eingeben.");return
            elseif crafter.name==S.me then ok,msg,orderID=T.testOrder(page.selected,qty)
            else ok,msg,orderID=T.order(page.selected,crafter.name,qty) end
            status(ok,msg)
            if ok then
                local orders=U.pages[3];orders.mode="ALL";orders.selected=orderID;orders.listPage=1;U.select(3)
            end
        elseif page.mode=="RECIPES" and page.recipeMode=="OWN" then
            status(T.publishRecipeOffer(page.selected,qty))
        elseif page.mode=="MATERIALS" then
            local id=page.selected or itemFromQuery(page.search:GetText())
            status(T.setNeed(id,qty,page.note:GetText()))
        elseif page.mode=="SKILL" then
            status(T.skillPlan(page.selected,qty))
        end
    end)
end

function U.updateWorkshop(page)
    local mode=page.mode;local query=page.search:GetText();local rows,key,label
    local offers=mode=="RECIPES"
    local ownOffers=offers and page.recipeMode=="OWN"
    page.offerOwn:SetShown(offers);page.offerGuild:SetShown(offers);page.hint:SetShown(not offers)
    for key,b in pairs(page.modeButtons) do
        b:SetBackdropColor(unpack(key==mode and {.20,.19,.12,1} or {.07,.11,.18,1}))
        b:SetBackdropBorderColor(unpack(key==mode and gold or {.30,.29,.26}))
    end
    page.materials.onSelect=nil
    page.offerOwn:SetBackdropBorderColor(unpack(ownOffers and gold or {.30,.29,.26}))
    page.offerGuild:SetBackdropBorderColor(unpack(offers and not ownOffers and gold or {.30,.29,.26}))
    page.scanButton.label:SetText(offers and "Bestand prüfen" or "Beruf erfassen")
    if mode=="CRAFT" then
        rows=T.findCrafts(query);key=function(r)return r.id end
        label=function(r)return r.name.."\n"..#r.crafters.." Hersteller · "..r.professionName end
        page.hint:SetText("Beruf und Kategorie öffnen, Produkt und Hersteller wählen und gewünschte Stückzahl angeben. Die Materialliste stammt aus seinem erfassten Beruf.")
    elseif mode=="RECIPES" then
        rows=ownOffers and T.recipeOffers(query) or T.guildRecipeOffers(query)
        key=function(r)return r.itemID end
        label=function(r)
            if ownOffers then return r.name.."\nTasche: "..r.bags.." · Bank: "..(r.bank or "?")..(r.published and " · Angeboten" or "") end
            return r.name.."\n"..#r.providers.." Anbieter · "..r.ownLabel
        end
    elseif mode=="SKILL" then
        rows=T.skillRecipes(query);key=function(r)return r.id end
        label=function(r)return r.name.."\n"..r.professionName end
        page.hint:SetText("Dein eigener Skillplan: Rezept und Anzahl auswählen. Material anklicken, um den Bedarf der Gilde zu sehen.")
    else
        rows=T.materialNeeds(query);key=function(r)return r.itemID end
        label=function(r)local n=0;for _ in pairs(r.people) do n=n+1 end;return r.name.."\n"..n.." "..(n==1 and "Gesuch" or "Gesuche") end
        local exact=itemFromQuery(query)
        if #rows==0 and exact then rows[1]={itemID=exact,name=C.itemName(exact),people={}} end
        page.hint:SetText("Nur veröffentlichte Gesuche. Material auswählen, um eigenen Bedarf zu melden oder zurückzuziehen.")
    end
    local categories=T.categoryIndex()
    local function paths(row)
        if mode=="MATERIALS" then return U.materialPaths(row,categories) end
        return {U.recipePath(row.recipe or row,categories)}
    end
    page.list:set(rows,paths,label,key,page.selected,offers and (mode..page.recipeMode) or mode,query)
    local item=selected(rows,page.selected,key)
    if not item and mode=="MATERIALS" and #rows==1 and itemFromQuery(query) then item=rows[1];page.selected=item.itemID end
    page.product:SetShown(item~=nil);page.materials.scroll:Hide();page.materialTitle:Hide();page.crafterPrev:Hide();page.crafterNext:Hide();page.crafter:Hide()
    -- Keep active EditBoxes shown across every recalculation. Hiding an
    -- EditBox even briefly removes its keyboard focus in the game client.
    local quantityVisible=item~=nil and (not offers or ownOffers)
    local noteVisible=item~=nil and mode=="MATERIALS"
    page.quantity:SetShown(quantityVisible);page.quantity.hint:SetShown(quantityVisible)
    page.note:SetShown(noteVisible);page.note.hint:SetShown(noteVisible)
    page.action:Hide();page.withdraw:Hide();page.withdrawNeed:Hide();page.withdrawNeedPlan:Hide();page.withdrawSkill:Hide()
    page.needPlanKey=nil;page.activeCrafter=nil
    page.materials.scroll:SetHeight(174)
    page.info.scroll:SetHeight(300);page.info.scroll:Show()
    if not item then
        if mode=="MATERIALS" then page.materialSelection=nil end
        local empty="Keine passenden Daten. Öffnet eure Berufe und gleicht die Gildendaten ab."
        if mode=="MATERIALS" then empty="Keine passenden Materialgesuche vorhanden. Suche einen Gegenstand, um eigenen Bedarf zu melden."
        elseif mode=="SKILL" then empty="Keine geprüften Skill-Rezepte verfügbar. Öffne dein Berufsfenster, während Salon geöffnet ist." end
        if offers then
            if ownOffers then
                empty="Keine passenden ungebundenen Rezeptgegenstände in deinen erfassten Taschen oder deiner persönlichen Bank. Beim Öffnen des Addons werden die Taschen geprüft. Bankbestand beim Bankbesuch erfassen."
            else empty="Keine passenden veröffentlichten Rezeptangebote empfangen. Gildenabgleich starten." end
        end
        page.info:set(#rows==0 and empty or mode=="MATERIALS" and "Material links auswählen. Dort kannst du auch eigene Gesuche einzeln oder als Skillplan zurückziehen." or mode=="SKILL" and "Eigenes Skill-Rezept links auswählen." or "Wähle links einen Eintrag aus.")
        return
    end
    U.setItem(page.product,item.itemID or item.output);page.product.title:SetText(item.name)
    if mode=="RECIPES" then
        local lines={}
        if ownOffers then
            lines[#lines+1]="Taschen: "..item.bags.." · Bank: "..(item.bank or "?")
            lines[#lines+1]=item.bankScannedAt and ("Bank erfasst: "..date("%d.%m.%Y %H:%M",item.bankScannedAt)) or "Bank noch nicht erfasst."
            if item.published then lines[#lines+1]="Veröffentlicht: "..item.published.amount.." Stück" end
            page.quantity.hint:SetText("Anzahl (max. "..(item.bags+(item.bank or 0))..")")
            page.action.label:SetText(item.published and "Angebot aktualisieren" or "In Gilde anbieten")
            page.action:Show()
        else
            lines[#lines+1]="Anbieter:"
            for _,provider in ipairs(item.providers) do
                lines[#lines+1]=provider.name..(provider.name==S.me and " (Du)" or "").." · "..provider.amount.." Stück · "..online(provider.name)
                lines[#lines+1]="Angeboten: "..date("%d.%m.%Y %H:%M",provider.publishedAt)..(time()-provider.publishedAt>M.STALE and " · alter Stand" or "")
            end
        end
        local requirement,ownRank=T.offerEligibility(item)
        if requirement then
            lines[#lines+1]="";lines[#lines+1]="Benötigt: "..requirement.name.." "..requirement.rank
            if ownRank then lines[#lines+1]="Deine Fertigkeit: "..ownRank..(ownRank>=requirement.rank and " · ausreichend" or " · noch zu niedrig") end
        else lines[#lines+1]="Fertigkeitsanforderung noch nicht erfasst." end
        if item.recipe then
            local counts=item.counts
            lines[#lines+1]="";lines[#lines+1]="Dein Charakter: "..item.ownLabel
            lines[#lines+1]=counts.known.." weitere kennen es · "..counts.missing.." fehlt es"
            lines[#lines+1]=counts.stale.." veraltet · "..counts.unknown.." ohne Rezeptdaten"
            if ownOffers then
                lines[#lines+1]=""
                lines[#lines+1]="Mögliche Empfänger:"
                for _,p in ipairs(item.members) do
                    local eligibility=p.skillReady==true and " · |cff63d78cFertigkeit erfüllt|r" or p.skillReady==false and (" · |cffffb050Noch "..(requirement.rank-p.rank).." Punkte|r") or ""
                    lines[#lines+1]=p.name.." · "..p.rank.."/"..p.maximum.." · "..online(p.name)..eligibility
                end
                if #item.members==0 then lines[#lines+1]="Noch kein Empfänger mit nachgewiesen fehlendem Rezept." end
            end
        else
            lines[#lines+1]="";lines[#lines+1]=item.matchCount>1 and "Mehrere passende Rezepte gefunden. Lernstatus bitte im Spiel prüfen." or "Noch kein eindeutig passendes Gildenrezept erfasst."
        end
        lines[#lines+1]="";lines[#lines+1]="Lernvoraussetzungen beim Empfänger prüfen. Weitergabe erfolgt per WoW-Post oder Handel."
        page.withdraw:SetShown(item.published~=nil)
        page.info.scroll:SetHeight(248)
        page.info:set(table.concat(lines,"\n"));return
    elseif mode=="SKILL" then
        local crafts=tonumber(page.quantity:GetText()) or 1
        if not M.number(crafts,1,10000) then crafts=1 end
        local planned={};for _,r in ipairs(item.reagents or {}) do planned[#planned+1]={itemID=r.itemID,count=r.count*crafts} end
        page.info.scroll:SetHeight(66);page.info:set("Beruf: "..item.professionName.."\nMögliche Fertigkeitspunkte, tatsächlichen Fortschritt im Spiel prüfen.")
        page.materialTitle:SetText("Material für deinen Skillplan · Anklicken für Gildenbedarf");page.materialTitle:Show();page.materials.scroll:Show();page.materials:set(planned,true)
        page.materials.onSelect=function(id)
            page.mode="MATERIALS";page.search:SetText("item:"..id);page.selected=id;U.dirty=true
        end
        page.quantity.hint:SetText("Geplante Herstellungen");page.quantity:Show();page.quantity.hint:Show();page.action:Show();page.action.label:SetText("Fehlende Materialien melden")
        local key=T.skillPlanKey(item);local n=T.skillPlanNeedCount(key)
        if n>0 then
            page.needPlanKey=key;page.withdrawSkill.label:SetText("Skillplan zurückziehen ("..n..")")
            page.materials.scroll:SetHeight(142);page.withdrawSkill:Show()
        end
        return
    elseif mode=="MATERIALS" then
        local people={};for _,p in pairs(item.people) do people[#people+1]=p end
        table.sort(people,function(a,b) return a.name<b.name end)
        local lines={"Gemeldete Materialgesuche",""}
        for _,p in ipairs(people) do
            lines[#lines+1]=p.name..(p.name==S.me and " (Du)" or "").." · "..online(p.name)
            lines[#lines+1]="|cff63d78cGesucht: "..p.amount.." Stück|r"..(p.note~="" and " · "..p.note or "")
            lines[#lines+1]=""
        end
        if #people==0 then lines[#lines+1]="Niemand hat dieses Material angefragt." end
        local own=item.people[S.me]
        if page.materialSelection~=item.itemID then
            page.materialSelection=item.itemID
            page.quantity:SetText(own and tostring(own.amount) or "")
            page.note:SetText(own and own.note or "")
        end
        if own then
            page.withdrawNeed:Show()
            local key,n=T.needSkillPlan(item.itemID)
            if n>1 then
                page.needPlanKey=key;page.withdrawNeedPlan.label:SetText("Skillplan zurückziehen ("..n..")");page.withdrawNeedPlan:Show()
            end
        end
        page.info.scroll:SetHeight(own and 165 or 216);page.info:set(table.concat(lines,"\n"))
        page.quantity.hint:SetText("Gesuchte Menge");page.quantity:Show();page.quantity.hint:Show();page.note:Show();page.note.hint:Show();page.action:Show()
        page.action.label:SetText(own and "Gesuch aktualisieren" or "Eigenen Materialbedarf melden")
        return
    end
    page.crafterIndex=math.max(1,math.min(#item.crafters,page.crafterIndex));local crafter=item.crafters[page.crafterIndex]
    page.activeCrafter=crafter
    page.crafterPrev:Show();page.crafterNext:Show();page.crafter:Show()
    page.crafter:SetText(crafter.name.." · "..online(crafter.name).." ("..page.crafterIndex.."/"..#item.crafters..")")
    local amount=tonumber(page.quantity:GetText())
    local amountValid=M.number(amount,1,10000)
    local recipeAvailable=T.quote(crafter.recipe,1)~=nil
    local quote=T.quote(crafter.recipe,amount)
    local stale=time()-crafter.recipe.scannedAt>M.STALE
    page.info.scroll:SetHeight(32)
    if stale then page.info:set("Veralteter Berufsdatenstand. Neu erfassen lassen.")
    elseif crafter.name==S.me then page.info:set(recipeAvailable and "Dein eigenes Rezept. Ein lokaler Testauftrag ist möglich." or "Dein eigenes Rezept. Die Materialdaten fehlen noch.")
    else page.info:set("Hersteller kennt dieses Rezept.") end
    page.quantity.hint:SetText("Gewünschte Stückzahl");page.quantity:Show();page.quantity.hint:Show()
    page.materialTitle:Show();page.materials.scroll:Show()
    page.materialTitle:SetText(quote and ("Material für "..quote.crafts.." Herstellungen (Ertrag "..quote.min..(quote.max~=quote.min and "–"..quote.max or "")..")") or "Materialdaten noch nicht vollständig erfasst")
    page.materials:set(quote and quote.materials or {},true)
    if not recipeAvailable or stale then
        page.materials.scroll:Hide()
        page.materialTitle:SetText(crafter.name==S.me and ("Öffne deinen Beruf "..crafter.recipe.professionName.." und erfasse ihn erneut.") or "Der Hersteller muss seinen Beruf erneut erfassen.")
        if crafter.name==S.me then page.action:Show();page.action.label:SetText("Eigenen Beruf erneut erfassen") end
    elseif not amountValid then page.materialTitle:SetText("Bitte gewünschte Stückzahl zwischen 1 und 10000 eingeben.")
    elseif not quote then page.materialTitle:SetText("Für diese Menge kann keine Materialliste berechnet werden.")
    elseif crafter.name==S.me then page.action:Show();page.action.label:SetText("Lokalen Testauftrag anlegen")
    else page.action:Show();page.action.label:SetText("Bei diesem Hersteller bestellen") end
end

-- Unread order notices are local to the character and guild. Existing open
-- incoming orders receive a marker on the first load after upgrading.
local function unreadOrders(all)
    local own=T.own()
    if not own then return {} end
    if not own.unreadOrders then
        own.unreadOrders={}
        for _,row in ipairs(all or T.orders()) do
            if row.incoming and row.state=="OPEN" then own.unreadOrders[row.id]=true end
        end
    end
    return own.unreadOrders
end

function U.ordersPage(page)
    page.listPage=1;page.mode="ALL"
    for i,mode in ipairs({{"ALL","Alle Aufträge"},{"IN","Eingehend"},{"OUT","Meine Bestellungen"}}) do
        button(page,8+(i-1)*190,5,178,34,mode[2],function() page.mode=mode[1];page.listPage=1;page.selected=nil;U.dirty=true end)
    end
    button(page,590,5,190,34,"Aufträge abgleichen",function() T.request();S.status("Auftragsdaten angefragt.") end)
    text(page,8,56,995,40,"Du kannst Material und fertige Ware per WoW-Post oder Handel versenden. Bestätige jeden Schritt, sobald er tatsächlich erfolgt ist.",muted,13)
    page.list=list(page,8,102,420,377,9,function(row) page.selected=row.id;U.dirty=true end)
    page.listLabel=pager(page,8,492,420,"listPage")
    page.product=CreateFrame("Frame",nil,page);page.product:SetPoint("TOPLEFT",445,-102);page.product:SetSize(550,55);U.itemIcon(page.product,0,0,44)
    page.product.title=text(page.product,54,0,480,53,"",gold,17)
    page.info=scrollText(page,450,161,530,105)
    text(page,450,272,530,24,"Materialliste",gold,13)
    page.materials=materialList(page,450,302,530,150)
    page.buttons={}
    for i=1,2 do
        local b=button(page,450+(i-1)*274,487,260,34,"",function(self) status(T.transition(page.selected,self.state)) end)
        page.buttons[i]=b
    end
end

function U.updateOrders(page)
    local rows={};local all=T.orders();local unread=unreadOrders(all)
    for _,row in ipairs(all) do
        if page.mode=="ALL" or (page.mode=="IN" and row.incoming) or (page.mode=="OUT" and not row.incoming) then
            rows[#rows+1]=row;unread[row.id]=nil
        end
    end
    if page.mode=="ALL" then for id in pairs(unread) do unread[id]=nil end end
    U.refreshOrderBadge(all)
    local maxPage;page.listPage,maxPage=populate(page.list,rows,page.listPage,function(row)
        return (row.test and "[TEST] " or "")..row.order.quantity.." × "..row.order.name.."\n"..T.labels[row.state]
    end,function(row)return row.id end,page.selected)
    page.listLabel:SetText(#rows.." Aufträge · Seite "..page.listPage.." / "..maxPage)
    local row=selected(rows,page.selected,function(r)return r.id end)
    page.product:SetShown(row~=nil);for _,b in ipairs(page.buttons) do b:Hide() end
    if not row then page.info:set("Wähle einen Auftrag oder bestelle in Berufe & Material. Neue Aufträge erscheinen nach dem Gildenabgleich.");page.materials:set({});return end
    local o=row.order;U.setItem(page.product,o.output);page.product.title:SetText((row.test and "[TEST] " or "")..o.quantity.." × "..o.name)
    local lines={T.labels[row.state],"Besteller: "..row.requester,"Hersteller: "..o.crafter,
        o.crafts.." Herstellungen · Ertrag "..o.min..(o.min~=o.max and "–"..o.max or "")}
    if row.test then lines[#lines+1]="Nur lokal: Alle Schritte können ohne Postversand simuliert werden."
    elseif row.state=="ACCEPTED" and not row.incoming then lines[#lines+1]="Sende die Materialien an "..o.crafter.."." end
    if row.state=="CRAFTED" and row.incoming then lines[#lines+1]="Sende die fertige Ware an "..row.requester.." zurück." end
    page.info:set(table.concat(lines,"\n"));page.materials:set(o.materials,not row.incoming)
    for i,action in ipairs(T.actions(row)) do local b=page.buttons[i];b.state=action;b.label:SetText(actionLabels[action]);b:Show() end
end

function U.workshopNotify(id,sender,order,change)
    unreadOrders()[id]=true
    local detail=change and change.." · "..sender or sender.." benötigt "..order.quantity.." × "..order.name
    S.status(detail);U.badgeDirty=true
end

function U.refreshOrderBadge(all)
    all=all or T.orders()
    local unread=unreadOrders(all)
    local incoming,notifications=0,0
    for _,row in ipairs(all) do
        if row.incoming and row.state=="OPEN" then incoming=incoming+1 end
        if unread[row.id] and not row.test then notifications=notifications+1 end
    end
    if not S.Access.canReadTab(3) then notifications=0;incoming=0 end
    U.unreadOrderCount=notifications
    if U.tabs and U.tabs[3] then U.tabs[3].label:SetText(incoming>0 and "Aufträge ("..incoming..")" or "Aufträge") end
    if U.mapButton and U.mapButton.orderBadge then
        U.mapButton.orderCount:SetText(notifications>9 and "9+" or tostring(notifications))
        U.mapButton.orderBadge:SetShown(notifications>0)
    end
end
