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
        local row=CreateFrame("Frame",nil,child);row:SetPoint("TOPLEFT",0,-(i-1)*36);row:SetSize(width-10,34)
        U.itemIcon(row,0,1,32);row.label=text(row,42,1,width-62,33,"",white,13);row:Hide();out.rows[i]=row
    end
    function out:set(materials,inventory)
        for i,row in ipairs(self.rows) do
            local material=materials and materials[i];row:SetShown(material~=nil)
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
    page.workshop=true;page.mode="CRAFT";page.listPage=1;page.crafterIndex=1
    local modes={{"CRAFT","Herstellen lassen"},{"RECIPES","Rezepte anbieten"},{"MATERIALS","Materialbedarf"},{"SKILL","Beruf skillen"}}
    for i,mode in ipairs(modes) do
        button(page,8+(i-1)*164,5,156,34,mode[2],function()
            page.mode=mode[1];page.selected=nil;page.listPage=1;page.crafterIndex=1;page.search:SetText("");U.dirty=true
        end)
    end
    button(page,670,5,158,34,"Gilde abgleichen",function() G.request() end)
    button(page,836,5,162,34,"Beruf erfassen",function() S.scan() end)
    page.search=searchBox(page,12,70,410,"Gegenstand / Rezept suchen oder Link hineinziehen")
    page.hint=text(page,445,60,550,48,"",muted,12)
    page.list=U.createRecipeTree(page,8,113,420,365,9,function(row)
        page.selected=row.id or row.itemID;page.crafterIndex=1;U.dirty=true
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
    if mode=="CRAFT" then
        rows=T.findCrafts(query);key=function(r)return r.id end
        label=function(r)return r.name.."\n"..#r.crafters.." Hersteller · "..r.professionName end
        page.hint:SetText("Beruf und Kategorie öffnen, Produkt und Hersteller wählen und gewünschte Stückzahl angeben. Die Materialliste stammt aus seinem erfassten Beruf.")
    elseif mode=="RECIPES" then
        rows=T.recipeOffers(query);key=function(r)return r.id end
        label=function(r)return r.name.."\n"..#r.members.." mögliche Empfänger · "..r.ownLabel end
        page.hint:SetText("Beruf und Kategorie öffnen oder eine Rezeptrolle ins Suchfeld ziehen. Angezeigt werden Charaktere, denen das Rezept laut Berufsdaten fehlt.")
    elseif mode=="SKILL" then
        rows=T.skillRecipes(query);key=function(r)return r.id end
        label=function(r)return r.name.."\n"..r.professionName end
        page.hint:SetText("Eigene Rezepte, die noch Fertigkeitspunkte bringen können. Wähle eine geplante Anzahl an Herstellungen und melde die fehlenden Materialien als Gesuch.")
    else
        rows=T.materialNeeds(query);key=function(r)return r.itemID end
        label=function(r)local n=0;for _ in pairs(r.people) do n=n+1 end;return r.name.."\n"..n.." Charaktere" end
        local exact=itemFromQuery(query)
        if #rows==0 and exact then rows[1]={itemID=exact,name=C.itemName(exact),people={}} end
        page.hint:SetText("Beruf und Kategorie öffnen, Material auswählen: rechts stehen Gesuche und mögliche Skill-Rezepte. Eigenes Gesuch mit Menge veröffentlichen; 0 entfernt es.")
    end
    local categories=T.categoryIndex()
    local function paths(row)
        if mode=="MATERIALS" then return U.materialPaths(row,categories) end
        return {U.recipePath(row,categories)}
    end
    page.list:set(rows,paths,label,key,page.selected,mode,query)
    local item=selected(rows,page.selected,key)
    if not item and mode=="MATERIALS" and #rows==1 and itemFromQuery(query) then item=rows[1];page.selected=item.itemID end
    page.product:SetShown(item~=nil);page.materials.scroll:Hide();page.materialTitle:Hide();page.crafterPrev:Hide();page.crafterNext:Hide();page.crafter:Hide()
    -- Keep active EditBoxes shown across every recalculation. Hiding an
    -- EditBox even briefly removes its keyboard focus in the game client.
    local quantityVisible=item~=nil and mode~="RECIPES"
    local noteVisible=item~=nil and mode=="MATERIALS"
    page.quantity:SetShown(quantityVisible);page.quantity.hint:SetShown(quantityVisible)
    page.note:SetShown(noteVisible);page.note.hint:SetShown(noteVisible)
    page.action:Hide();page.activeCrafter=nil
    page.info.scroll:SetHeight(300);page.info.scroll:Show()
    if not item then
        local empty=mode=="RECIPES" and "Kein erfasstes Rezept gefunden. Ziehe die konkrete Rezeptrolle aus deiner Tasche hinein oder gib ihren Namen ohne Präfix (z. B. Formel:) ein. Hat noch kein Gildenmitglied den entsprechenden Beruf erfasst, fehlen die Vergleichsdaten." or "Keine passenden Daten. Öffnet eure Berufe und gleicht die Gildendaten ab."
        page.info:set(#rows==0 and empty or "Wähle links einen Eintrag aus.")
        return
    end
    U.setItem(page.product,mode=="RECIPES" and itemFromQuery(query) or item.output or item.itemID);page.product.title:SetText(item.name)
    if mode=="RECIPES" then
        local counts=item.counts
        local lines={"Dein Charakter: "..item.ownLabel,
            counts.known.." weitere kennen es · "..counts.missing.." fehlt es",
            counts.stale.." veraltet · "..counts.unknown.." ohne Rezeptdaten","", "Mögliche Empfänger:"}
        for _,p in ipairs(item.members) do lines[#lines+1]=p.name.." · "..p.rank.."/"..p.maximum.." · "..online(p.name) end
        if #item.members==0 then lines[#lines+1]="Noch kein Empfänger mit nachgewiesen fehlendem Rezept. Gildenabgleich starten." end
        lines[#lines+1]="";lines[#lines+1]="Zusätzliche Lernvoraussetzungen wie Ruf und Spezialisierung bitte vor dem Versenden prüfen."
        page.info:set(table.concat(lines,"\n"));return
    elseif mode=="SKILL" then
        local crafts=tonumber(page.quantity:GetText()) or 1
        if not M.number(crafts,1,10000) then crafts=1 end
        local planned={};for _,r in ipairs(item.reagents or {}) do planned[#planned+1]={itemID=r.itemID,count=r.count*crafts} end
        page.info.scroll:SetHeight(66);page.info:set("Beruf: "..item.professionName.."\nMögliche Fertigkeitspunkte, tatsächlichen Fortschritt im Spiel prüfen.")
        page.materialTitle:SetText("Benötigte Materialien für den Skillplan");page.materialTitle:Show();page.materials.scroll:Show();page.materials:set(planned,true)
        page.quantity.hint:SetText("Geplante Herstellungen");page.quantity:Show();page.quantity.hint:Show();page.action:Show();page.action.label:SetText("Fehlende Materialien melden")
        return
    elseif mode=="MATERIALS" then
        local people={};for _,p in pairs(item.people) do people[#people+1]=p end
        table.sort(people,function(a,b) if (a.amount~=nil)~=(b.amount~=nil) then return a.amount~=nil end;return a.name<b.name end)
        local lines={}
        for _,p in ipairs(people) do
            lines[#lines+1]=p.name.." · "..online(p.name)
            if p.amount then lines[#lines+1]="Gesucht: "..p.amount.." Stück"..(p.note~="" and " · "..p.note or "") end
            if #p.examples>0 then lines[#lines+1]="Möglicher Skillbedarf:";for _,example in ipairs(p.examples) do lines[#lines+1]=example end end
            lines[#lines+1]=""
        end
        if #lines==0 then lines[1]="Aktuell keine passenden Gesuche erfasst." end
        page.info.scroll:SetHeight(216);page.info:set(table.concat(lines,"\n"))
        page.quantity.hint:SetText("Gesuchte Menge (0 = löschen)");page.quantity:Show();page.quantity.hint:Show();page.note:Show();page.note.hint:Show();page.action:Show();page.action.label:SetText("Eigenen Materialbedarf melden")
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
    local rows={};local all=T.orders();local incoming=0
    for _,row in ipairs(all) do
        if row.incoming and row.state=="OPEN" then incoming=incoming+1 end
        if page.mode=="ALL" or (page.mode=="IN" and row.incoming) or (page.mode=="OUT" and not row.incoming) then rows[#rows+1]=row end
    end
    if U.tabs and U.tabs[3] then U.tabs[3].label:SetText(incoming>0 and "Aufträge ("..incoming..")" or "Aufträge") end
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

function U.workshopNotify(sender,order,change)
    local detail=change and change.." · "..sender or sender.." benötigt "..order.quantity.." × "..order.name
    S.status(detail)
    if not U.orderNotice then
        local f=CreateFrame("Frame",nil,UIParent,"BackdropTemplate");f:SetPoint("TOP",UIParent,"TOP",0,-140);f:SetSize(420,118);f:SetFrameStrata("DIALOG")
        w.paint(f,.04,.06,.10);U.orderNotice=f
        f.heading=text(f,12,10,394,25,"Salon Addon · Neuer Auftrag",gold,16)
        f.detail=text(f,12,39,394,40,"",white,13)
        button(f,12,82,250,27,"Aufträge öffnen",function() f:Hide();U.create();U.frame:Show();U.select(3) end)
        button(f,274,82,134,27,"Schließen",function() f:Hide() end)
    end
    U.orderNotice.heading:SetText(change and "Salon Addon · Auftragsänderung" or "Salon Addon · Neuer Auftrag")
    U.orderNotice.detail:SetText(detail)
    U.orderNotice:Show()
end

function U.refreshOrderBadge()
    local incoming=0
    for _,row in ipairs(T.orders()) do if row.incoming and row.state=="OPEN" then incoming=incoming+1 end end
    if U.tabs and U.tabs[3] then U.tabs[3].label:SetText(incoming>0 and "Aufträge ("..incoming..")" or "Aufträge") end
    if U.mapButton then
        if not U.mapButton.orderCount then U.mapButton.orderCount=text(U.mapButton,17,0,11,15,"",{1,.35,.32},11) end
        U.mapButton.orderCount:SetText(incoming>0 and tostring(incoming) or "")
    end
end
