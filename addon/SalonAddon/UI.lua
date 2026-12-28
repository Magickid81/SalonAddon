local _, S = ...
local M,C,G=S.Model,S.Client,S.Guild
local U={pages={},tab=1,dirty=true}
S.UI=U
local gold={.88,.70,.34};local muted={.65,.71,.80};local white={.93,.94,.97}
local logo="Interface\\AddOns\\SalonAddon\\Media\\GuildLogo"
local labels={"Start","Berufe & Material","Vergleichen","Gildenrezepte","Dungeons","Kalender","Admin","Einstellungen"}
local roleNames={TANK="Tank",HEALER="Heiler",DAMAGER="Schaden"}
local function paint(frame,r,g,b,a)
    frame:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
    frame:SetBackdropColor(r,g,b,a or 1);frame:SetBackdropBorderColor(.30,.29,.26,1)
end
local function panel(parent,x,y,w,h)
    local f=CreateFrame("Frame",nil,parent,"BackdropTemplate")
    f:SetPoint("TOPLEFT",x,-y);f:SetSize(w,h);paint(f,.035,.055,.09)
    return f
end
local function text(parent,x,y,w,h,value,color,size)
    local f=parent:CreateFontString(nil,"OVERLAY","GameFontNormal")
    f:SetPoint("TOPLEFT",x,-y);f:SetSize(w,h);f:SetJustifyH("LEFT");f:SetJustifyV("TOP")
    f:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF",size or 13)
    f:SetTextColor(unpack(color or white));f:SetText(value or "")
    return f
end
local function button(parent,x,y,w,h,label,callback)
    local b=CreateFrame("Button",nil,parent,"BackdropTemplate")
    b:SetPoint("TOPLEFT",x,-y);b:SetSize(w,h);paint(b,.07,.11,.18)
    b.label=text(b,8,7,w-16,h-10,label,gold,13);b.label:SetJustifyH("CENTER")
    b:SetScript("OnClick",callback)
    b:SetScript("OnEnter",function(self) self:SetBackdropBorderColor(unpack(gold)) end)
    b:SetScript("OnLeave",function(self) self:SetBackdropBorderColor(.30,.29,.26,1) end)
    return b
end
local function edit(parent,x,y,w,placeholder,max)
    local f=CreateFrame("EditBox",nil,parent,"InputBoxTemplate")
    f:SetPoint("TOPLEFT",x,-y);f:SetSize(w,28);f:SetAutoFocus(false);f:SetMaxLetters(max or 160)
    f:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
    f.hint=text(parent,x,y-19,w,17,placeholder,muted,12)
    return f
end
local function tooltip(widget,link)
    widget.link=link
    widget:SetScript("OnEnter",function(self)
        if self.link then GameTooltip:SetOwner(self,"ANCHOR_RIGHT");GameTooltip:SetHyperlink(self.link);GameTooltip:Show() end
    end)
    widget:SetScript("OnLeave",function() GameTooltip:Hide() end)
end
local function image(parent,x,y,w,h)
    local t=parent:CreateTexture(nil,"ARTWORK")
    t:SetPoint("TOPLEFT",x,-y);t:SetSize(w,h);t:SetTexture(logo)
    return t
end
local function dropdown(parent,x,y,w,onSelect)
    local b=button(parent,x,y,w,30,"Alle Berufe  v",function(self)
        self.menu:SetShown(not self.menu:IsShown())
    end)
    b.menu=CreateFrame("Frame",nil,b,"BackdropTemplate");b.menu:SetPoint("TOPLEFT",b,"BOTTOMLEFT",0,-2)
    b.menu:SetSize(w,30);paint(b.menu,.04,.06,.10);b.menu:SetFrameStrata("DIALOG");b.menu:Hide()
    b.menu:SetClampedToScreen(true)
    b.options={}
    for i=1,16 do
        local option=button(b.menu,1,1+(i-1)*28,w-2,28,"",function(self)
            b.value=self.value;b.label:SetText(self.label:GetText().."  v");b.menu:Hide();onSelect(self.value)
        end)
        b.options[i]=option
    end
    function b:setOptions(options)
        self.menu:SetHeight(#options*28+2)
        for i,option in ipairs(self.options) do
            local data=options[i];option:SetShown(data~=nil)
            if data then option.value=data.value;option.label:SetText(data.label) end
        end
    end
    return b
end
local function scrollText(parent,x,y,w,h)
    local scroll=CreateFrame("ScrollFrame",nil,parent,"UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT",x,-y);scroll:SetSize(w,h)
    local child=CreateFrame("Frame",nil,scroll);child:SetSize(w, h);scroll:SetScrollChild(child)
    local label=text(child,0,0,w-10,h,"",white,13)
    return {set=function(_,value)
        label:SetText(value);label:SetHeight(math.max(h,label:GetStringHeight()+15));child:SetHeight(label:GetHeight())
    end,scroll=scroll}
end
local function stamp(value)
    return value and value>0 and date("%d.%m.%Y %H:%M",value) or "noch nicht erfasst"
end
local function colored(value,color) return "|c"..color..value.."|r" end
local function chosen(page)
    for _,recipe in ipairs(page.filtered or {}) do if recipe.id==page.selected then return recipe end end
end

function U.select(index)
    if not S.Access.canReadTab(index) then S.status("Dein Gildenrang hat für diesen Bereich kein Leserecht.");return end
    U.tab=index
    for i,page in ipairs(U.pages) do page:SetShown(i==index) end
    for i,b in ipairs(U.tabs) do b:SetBackdropBorderColor(unpack(i==index and gold or {.30,.29,.26})) end
    for _,page in ipairs(U.pages) do if page.profession then page.profession.menu:Hide() end end
    U.dirty=true;U.update()
end

local function home(page)
    image(page,42,45,210,227)
    text(page,294,42,650,40,"Salon der Schwarzen Rose",gold,26)
    text(page,294,96,650,66,"Gemeinsam wissen, wer was kann.\nRezepte teilen, Materialien planen und Gildenabende verabreden.",white,16)
    local cards={{"Berufe & Material","Rezepte suchen und Materialmengen prüfen",2},
        {"Gildenrezepte","Wer kennt es? Wem fehlt es noch?",4},
        {"Ausrüstungsvergleich","Herstellbare Gegenstände mit deiner Ausrüstung vergleichen",3},
        {"Termine & Kalender","Dungeons, Raids und Events gemeinsam planen",6}}
    for i,card in ipairs(cards) do
        local x=294+((i-1)%2)*355;local y=192+math.floor((i-1)/2)*112
        local b=button(page,x,y,335,96,card[1],function() U.select(card[3]) end)
        b.label:ClearAllPoints();b.label:SetPoint("TOPLEFT",14,-15);b.label:SetSize(307,24);b.label:SetJustifyH("LEFT")
        text(b,14,44,307,42,card[2],muted,13)
    end
    page.summary=text(page,42,444,946,90,"",muted,13)
end

local function recipePage(page,guild,comparison)
    page.guild=guild;page.comparison=comparison;page.page=1
    page.profession=dropdown(page,8,29,220,function(value) page.professionID=value;page.page=1;U.dirty=true end)
    page.search=edit(page,252,31,340,"Suche: Name, Rezept-ID oder Rezeptlink",240)
    page.search:SetScript("OnTextChanged",function() page.page=1;U.dirty=true end)
    page.search:SetScript("OnEnterPressed",function(self)
        local query,notice=C.query(self:GetText())
        if query then self:SetText(query) end
        if notice then S.status(notice) end
        self:ClearFocus();U.dirty=true
    end)
    page.search:SetScript("OnReceiveDrag",function(self)
        local kind,id,link=GetCursorInfo()
        if kind=="item" then
            local query,notice=C.query(link or ("item:"..id))
            if query then self:SetText(query) end
            if notice then S.status(notice) end
            ClearCursor()
        end
    end)
    button(page,614,29,180,30,guild and "Gildendaten abfragen" or "Beruf erfassen",function()
        if guild then G.request() else S.scan() end
    end)
    text(page,8,73,992,36,guild and "Rezept auswählen: Rechts siehst du den erfassten Stand jedes Gildencharakters."
        or "Eigenes Berufsfenster einmal öffnen. Rezept auswählen; Bank zählt erst nach einem Bankbesuch.",muted,12)
    page.list=panel(page,8,112,440,378);page.rows={}
    for i=1,12 do
        local row=button(page.list,1,1+(i-1)*31,438,31,"",function(self)
            page.selected=self.recipe.id;U.dirty=true
        end)
        row.label:SetJustifyH("LEFT");page.rows[i]=row
    end
    button(page,8,501,70,30,"<",function() page.page=math.max(1,page.page-1);U.dirty=true end)
    page.pagination=text(page,92,510,260,24,"",muted,12)
    button(page,378,501,70,30,">",function()
        page.page=math.min(math.max(1,math.ceil(#(page.filtered or {})/12)),page.page+1);U.dirty=true
    end)
    page.title=text(page,474,114,514,48,"Rezept auswählen",gold,18)
    page.details=scrollText(page,474,174,496,285)
    if not guild and not comparison then
        page.quantity=edit(page,582,498,70,"Anzahl Herstellungen",4);page.quantity:SetText("1")
        page.quantity:SetNumeric(true);page.quantity:SetScript("OnTextChanged",function() U.dirty=true end)
        page.result=text(page,686,500,310,40,"",gold,13)
    elseif guild then
        page.memberPage=1
        button(page,474,501,70,30,"<",function() page.memberPage=math.max(1,page.memberPage-1);U.dirty=true end)
        page.memberCount=text(page,557,510,330,24,"",muted,12)
        button(page,900,501,70,30,">",function() page.memberPage=page.memberPage+1;U.dirty=true end)
    end
    if comparison then
        -- Separate hover targets for the candidate and both possible equipment slots.
        page.itemButtons={}
        for i=1,3 do page.itemButtons[i]=button(page,474+(i-1)*171,498,162,32,"",function() end) end
    end
end

local function dungeonPage(page)
    page.page=1
    text(page,8,8,970,28,"Gilden-Dungeons",gold,20)
    text(page,8,43,990,38,"Freiwillige Anmeldung. Termine zeigen lokale PC-Zeit; alle sehen denselben Zeitpunkt. Es wird keine Gruppe automatisch gebildet.",muted,12)
    page.titleInput=edit(page,15,111,270,"Dungeon / Titel",80)
    page.dateInput=edit(page,307,111,220,"TT.MM.JJJJ HH:MM (lokale Zeit)",16)
    page.noteInput=edit(page,550,111,290,"Hinweis (optional)",180)
    button(page,860,110,130,30,"Termin anlegen",function()
        local when=C.parseDate(page.dateInput:GetText(),time())
        if not when then S.status("Datum als TT.MM.JJJJ HH:MM, in den nächsten 90 Tagen, eintragen.");return end
        local ok,notice=G.createEvent(page.titleInput:GetText(),when,page.noteInput:GetText())
        S.status(notice)
        if ok then page.titleInput:SetText("");page.noteInput:SetText("") end
    end)
    page.rows={}
    for i=1,6 do
        local b=button(page,8,164+(i-1)*51,440,48,"",function(self) page.selected=self.event.id;U.dirty=true end)
        b.label:SetJustifyH("LEFT");page.rows[i]=b
    end
    button(page,8,489,70,30,"<",function() page.page=math.max(1,page.page-1);U.dirty=true end)
    page.pagination=text(page,94,497,260,24,"",muted,12)
    button(page,378,489,70,30,">",function() page.page=page.page+1;U.dirty=true end)
    page.details=scrollText(page,475,168,495,268)
    for i,role in ipairs({"TANK","HEALER","DAMAGER"}) do
        button(page,475+(i-1)*171,451,160,30,roleNames[role],function()
            if not G.signup(page.selected,role) then S.status("Zuerst einen aktuellen Gildentermin auswählen.") end
        end)
    end
    button(page,475,493,235,30,"Eigene Anmeldung zurückziehen",function() G.signup(page.selected,nil) end)
    page.remove=button(page,728,493,245,30,"Eigenen Termin löschen",function() G.removeEvent(page.selected) end)
end

local function settingsPage(page)
    text(page,25,20,920,30,"Darstellung & Gildendaten",gold,22)
    text(page,25,76,880,56,"Die Fensterhelligkeit verändert den Hintergrund. Schrift und Bedienelemente bleiben gut lesbar.",muted,14)
    for i,value in ipairs({.025,.075,.15}) do
        button(page,25+(i-1)*210,145,192,34,({"Dunkel","Mittel","Hell"})[i],function()
            S.db.settings.brightness=value;U.style()
        end)
    end
    page.share=button(page,25,217,612,36,"",function()
        S.db.settings.share=not S.db.settings.share
        if S.db.settings.share then G.request() else G.queue={};G.queueIndex=1;G.transfers={};G.sendAt=nil end
        U.dirty=true
    end)
    text(page,25,272,930,84,"Geteilt werden: Charaktername, erfasste Berufe, bekannte und unbekannte Rezepte, Dungeon-Termine und eigene Anmeldungen. Der Austausch erfolgt unsichtbar und ausschließlich innerhalb der aktuellen Gilde. Taschen, Bankinhalte, Ausrüstung, Gold und Chattexte werden nicht übertragen.",muted,14)
    button(page,25,383,295,34,"Fensterposition zurücksetzen",function()
        S.db.settings.position=nil;U.frame:ClearAllPoints();U.frame:SetPoint("CENTER")
    end)
    button(page,342,383,295,34,"Empfangene Gildendaten löschen",function()
        if G.key then S.db.guilds[G.key].members={} end
        S.status("Empfangene Daten dieser Gilde lokal gelöscht.");U.dirty=true
    end)
    text(page,25,449,920,70,"Salon Addon 0.1.0 · WoW Forever\nÖffnen: Minimap-Knopf oder /salon · Keine sichtbaren Chatnachrichten.\nRezeptstände älter als sieben Tage werden als veraltet markiert.",muted,13)
end

function U.style()
    if not U.frame then return end
    local value=S.db.settings.brightness
    paint(U.frame,value,value+.018,value+.045,.98)
end

function U.create()
    if U.frame then return end
    local f=CreateFrame("Frame","SalonAddonFrame",UIParent,"BackdropTemplate")
    U.frame=f;f:SetSize(1060,730);f:SetFrameStrata("HIGH");f:SetClampedToScreen(true)
    local scale=math.min(1,(UIParent:GetWidth()-30)/1060,(UIParent:GetHeight()-30)/730)
    f:SetScale(scale);f:SetMovable(true);f:EnableMouse(true);f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart",function(self) self:StartMoving() end)
    f:SetScript("OnDragStop",function(self)
        self:StopMovingOrSizing()
        local point,_,relative,x,y=self:GetPoint()
        S.db.settings.position={point=point,relative=relative,x=x,y=y}
    end)
    local pos=S.db.settings.position
    if pos then f:SetPoint(pos.point,UIParent,pos.relative,pos.x,pos.y) else f:SetPoint("CENTER") end
    image(f,20,10,57,62)
    text(f,94,17,520,34,"SALON ADDON",gold,24)
    U.guildLabel=text(f,94,52,800,24,"",muted,12)
    button(f,1007,16,30,30,"X",function() f:Hide() end)
    U.tabs={}
    local widths={78,170,126,150,119,108,90,154};local x=20
    for i,label in ipairs(labels) do
        U.tabs[i]=button(f,x,94,widths[i]-6,36,label,function() U.select(i) end);x=x+widths[i]
        local page=CreateFrame("Frame",nil,f);page:SetPoint("TOPLEFT",20,-148);page:SetSize(1020,540);page:Hide();U.pages[i]=page
    end
    home(U.pages[1]);recipePage(U.pages[2],false,false);recipePage(U.pages[3],false,true)
    recipePage(U.pages[4],true,false);dungeonPage(U.pages[5]);U.calendarPage(U.pages[6]);U.adminPage(U.pages[7]);settingsPage(U.pages[8])
    U.statusLabel=text(f,24,701,1010,23,"",muted,12)
    f:SetScript("OnShow",function() U.dirty=true end)
    f:SetScript("OnHide",function()
        if U.editor then U.editor:Hide() end
        for _,page in ipairs(U.pages) do
            if page.profession then page.profession.menu:Hide();page.search:ClearFocus() end
        end
        for _,field in ipairs({U.pages[5].titleInput,U.pages[5].dateInput,U.pages[5].noteInput}) do field:ClearFocus() end
    end)
    UISpecialFrames=UISpecialFrames or {};table.insert(UISpecialFrames,"SalonAddonFrame")
    U.style();f:Hide();U.select(1)
end

function U.minimap()
    if not Minimap or U.mapButton then return end
    local b=CreateFrame("Button","SalonAddonMinimapButton",Minimap,"BackdropTemplate")
    U.mapButton=b;b:SetSize(34,34);b:SetPoint("TOPLEFT",Minimap,"TOPLEFT",-12,-2)
    b:SetFrameStrata("MEDIUM");paint(b,.03,.05,.10)
    image(b,3,2,28,30)
    b:SetScript("OnClick",function() U.toggle() end)
    b:SetScript("OnEnter",function(self)
        GameTooltip:SetOwner(self,"ANCHOR_LEFT");GameTooltip:SetText("Salon Addon")
        GameTooltip:AddLine("Gildenfenster öffnen",.88,.70,.34);GameTooltip:Show()
    end)
    b:SetScript("OnLeave",function() GameTooltip:Hide() end)
end

function U.toggle()
    U.create();U.frame:SetShown(not U.frame:IsShown());U.dirty=true;U.update()
end

local function fillList(page)
    local profiles=page.guild and G.profiles() or {[S.me]=G.own()}
    local catalog=M.catalog(profiles)
    local options={{label="Alle Berufe",value=false}};local professions={}
    for _,recipe in ipairs(catalog) do professions[recipe.professionID]=recipe.professionName end
    local sorted={};for id,name in pairs(professions) do sorted[#sorted+1]={label=name,value=id} end
    table.sort(sorted,function(a,b) return a.label<b.label end)
    for _,item in ipairs(sorted) do options[#options+1]=item end
    page.profession:setOptions(options)
    if page.professionID and not professions[page.professionID] then page.professionID=nil end
    page.profession.label:SetText((professions[page.professionID] or "Alle Berufe").."  v")
    local list={};local query=page.search:GetText()
    -- Directly pasted item links are resolved on Enter, so no wrong ID match.
    for _,recipe in ipairs(catalog) do
        if (not page.professionID or recipe.professionID==page.professionID) and M.matches(recipe,query) then
            list[#list+1]=recipe
        end
    end
    page.filtered=list;page.page=math.min(page.page,math.max(1,math.ceil(#list/12)))
    for i,row in ipairs(page.rows) do
        local recipe=list[(page.page-1)*12+i];row:SetShown(recipe~=nil);row.recipe=recipe
        if recipe then
            local own=S.character.professions[recipe.professionID]
            local known=own and own.recipes[recipe.id]
            row.label:SetText((known and known.learned and "[+] " or "")..recipe.name)
            row:SetBackdropBorderColor(unpack(recipe.id==page.selected and gold or {.20,.24,.31}))
        end
    end
    page.pagination:SetText(#list.." Rezepte · "..page.page.." / "..math.max(1,math.ceil(#list/12)))
    local recipe=chosen(page)
    if recipe then page.title:SetText(recipe.name) else
        page.title:SetText(#list==0 and "Noch keine passenden Rezepte" or "Rezept auswählen")
        page.details:set("Öffne dein Berufsfenster zum Erfassen. Andere Gildencharaktere müssen ihre Berufe ebenfalls öffnen.\n\nRezeptgegenstand ins Suchfeld ziehen oder seinen Link einfügen und Enter drücken. Das Addon sucht nach dem Namen; den passenden Eintrag anschließend auswählen.")
        if page.result then page.result:SetText("") end
        if page.memberCount then page.memberCount:SetText("") end
        if page.itemButtons then for _,b in ipairs(page.itemButtons) do b:Hide() end end
    end
    return recipe
end

local function guildDetails(page,recipe)
    local profiles=G.profiles();local names={}
    for name in pairs(G.roster) do names[#names+1]=name end
    if #names==0 then names[1]=S.me end
    table.sort(names)
    page.memberPage=math.min(page.memberPage,math.max(1,math.ceil(#names/8)))
    local lines={recipe.professionName.." · Rezept-ID "..recipe.id,
        "Fehlt = möglicher Bedarf. Ruf, Spezialisierung und weitere Lernvoraussetzungen bitte prüfen.",""}
    for i=(page.memberPage-1)*8+1,math.min(#names,page.memberPage*8) do
        local name=names[i];local profile=profiles[name]
        local status,label=M.recipeStatus(recipe,profile,time())
        local color=({known="ff63d78c",missing="fff08b83",stale="ffe7bd65",unknown="ff9caabd"})[status]
        local p=profile and profile.professions[recipe.professionID]
        local online=G.roster[name] and G.roster[name].online
        lines[#lines+1]=name..(online and " · online" or " · offline")
        lines[#lines+1]=colored(label,color)..(p and (" · "..p.rank.."/"..p.maximum) or "")
        if p then lines[#lines+1]="Beruf erfasst: "..stamp(p.scannedAt) end
        lines[#lines+1]=""
    end
    page.details:set(table.concat(lines,"\n"))
    page.memberCount:SetText(#names.." Charaktere · "..page.memberPage.." / "..math.max(1,math.ceil(#names/8)))
end

local function materialDetails(page,recipe)
    local quantity=tonumber(page.quantity:GetText()) or 1;quantity=math.min(9999,math.max(1,quantity))
    local reagents,notice=C.reagents(recipe.id)
    local lines={recipe.professionName.." · Rezept-ID "..recipe.id,
        "Geplant: "..quantity.." Herstellungen (nicht Stück des Endprodukts)",""}
    if not reagents then lines[#lines+1]=notice or "Materialdaten noch nicht verfügbar. Berufsfenster öffnen."
        page.result:SetText("Materialstand unbekannt")
    else
        local rows,missing,unknown=M.materials(reagents,quantity,C.count)
        for _,r in ipairs(rows) do
            local marker=r.enough and colored("[OK]","ff63d78c") or r.known and colored("[X]","fff08b83") or colored("[?]","ffe7bd65")
            lines[#lines+1]=marker.." "..C.itemName(r.itemID)
            lines[#lines+1]="Benötigt: "..r.need.." · Taschen: "..(r.bags or "?").." · Bank: "..(r.bank or "?")
            if r.short and r.short>0 then lines[#lines+1]="Es fehlen "..r.short.." Stück." end
            lines[#lines+1]=""
        end
        page.result:SetText(unknown>0 and (unknown.." Materialien unklar") or ("Es fehlt bei "..missing.." von "..#rows.." Materialien."))
    end
    lines[#lines+1]="Bankstand: "..stamp(S.character.lastBank)..". Bei Bedarf Bank erneut öffnen."
    lines[#lines+1]="Gezählt wird die persönliche Bank dieses Charakters."
    page.details:set(table.concat(lines,"\n"))
end

local function gearDetails(page,recipe)
    for _,b in ipairs(page.itemButtons) do b:Hide() end
    local candidate=recipe.output and C.item("item:"..recipe.output)
    if not candidate then page.details:set("Gegenstandsdaten werden geladen oder dieses Rezept erzeugt keinen ausrüstbaren Gegenstand. Eigenes Berufsfenster öffnen und einen Gegenstand auswählen.");return end
    local slots=M.slots[candidate.equipLoc]
    local lines={"Herstellbar: "..candidate.name,"Benötigte Stufe: "..(candidate.minLevel or "?").." · Gegenstandsstufe: "..(candidate.level or "?"),""}
    if not slots then page.details:set(table.concat(lines,"\n").."\nDieser Gegenstand hat keinen unterstützten Ausrüstungsplatz.");return end
    page.itemButtons[1]:Show();page.itemButtons[1].label:SetText("Herstellbarer Gegenstand");tooltip(page.itemButtons[1],candidate.link)
    for i,slot in ipairs(slots) do
        local link=C.call(GetInventoryItemLink,"player",slot)
        local worn=link and C.item(link)
        lines[#lines+1]="Platz "..slot..": "..(worn and worn.name or link and "Daten werden geladen" or "Leer")
        if worn then
            lines[#lines+1]="Getragen: Stufe "..(worn.minLevel or "?").." · Gegenstandsstufe "..(worn.level or "?")
        end
        if not link then worn={stats={}} end
        local deltas=M.compare(candidate,worn)
        if deltas then
            if #deltas==0 then lines[#lines+1]="Keine Unterschiede in den verfügbaren Grundwerten." end
            for _,delta in ipairs(deltas) do
                local label=_G[delta.key] or delta.key
                lines[#lines+1]=colored(string.format("%+g %s",delta.delta,label),delta.delta>0 and "ff63d78c" or "fff08b83")
            end
        else lines[#lines+1]="Werte noch nicht vollständig verfügbar." end
        local b=page.itemButtons[i+1];b:SetShown(link~=nil);b.label:SetText("Getragen · Platz "..slot);tooltip(b,link)
        lines[#lines+1]=""
    end
    if candidate.equipLoc=="INVTYPE_2HWEAPON" then lines[#lines+1]="Zweihandwaffe: Die zusätzliche Änderung am Nebenhandplatz ist nicht eingerechnet." end
    lines[#lines+1]="Grün/Rot zeigt höhere/niedrigere Grundwerte. Das ist keine Bewertung für Klasse oder Spielweise. Effekte und Sets bitte im Tooltip vergleichen."
    page.details:set(table.concat(lines,"\n"))
end

local function updateDungeons(page)
    local events={}
    for _,event in ipairs(M.events(G.profiles(),time())) do if event.kind=="DUNGEON" then events[#events+1]=event end end
    page.page=math.min(page.page,math.max(1,math.ceil(#events/6)))
    local selected
    for i,row in ipairs(page.rows) do
        local event=events[(page.page-1)*6+i];row:SetShown(event~=nil);row.event=event
        if event then row.label:SetText(stamp(event.startAt).." · "..event.title) end
    end
    for _,event in ipairs(events) do if event.id==page.selected then selected=event end end
    page.pagination:SetText(#events.." Termine · "..page.page.." / "..math.max(1,math.ceil(#events/6)))
    page.remove:SetShown(selected~=nil and selected.owner==S.me)
    if not selected then page.details:set("Termin links auswählen oder oben einen neuen anlegen.\n\nJeder Charakter meldet sich selbst mit seiner Rolle an. Der Ersteller kann seinen Termin löschen. Änderungen werden über das Addon verteilt, solange die Beteiligten online sind.");return end
    local lines={selected.title,stamp(selected.startAt).." (lokale Zeit)","Erstellt von: "..selected.owner,selected.note,"","Anmeldungen:"}
    local count={TANK=0,HEALER=0,DAMAGER=0}
    for _,signup in ipairs(selected.signups) do
        count[signup.role]=count[signup.role]+1;lines[#lines+1]=roleNames[signup.role].." · "..signup.name
    end
    lines[#lines+1]="";lines[#lines+1]=count.TANK.." Tank · "..count.HEALER.." Heiler · "..count.DAMAGER.." Schaden"
    lines[#lines+1]="Anmeldungen sind unverbindlich und können die Gruppengröße überschreiten."
    page.details:set(table.concat(lines,"\n"))
end

function U.update()
    if not U.frame or not U.frame:IsShown() or not U.dirty then return end
    U.dirty=false
    if not S.Access.canReadTab(U.tab) then U.select(1);return end
    U.guildLabel:SetText((G.guildName or "Keine Gilde").." · "..S.me.." · WoW Forever")
    U.statusLabel:SetText(S.notice or "Öffne deine Berufe, damit die Gilde deinen Rezeptstand erhält.")
    local page=U.pages[U.tab]
    if U.tab==1 then
        local count,known=0,0
        for _,p in pairs(S.character.professions) do count=count+1;for _,r in pairs(p.recipes) do if r.learned then known=known+1 end end end
        local peers=0;for name in pairs(G.profiles()) do if name~=S.me then peers=peers+1 end end
        page.summary:SetText(count.." erfasste Berufe · "..known.." bekannte Rezepte · Daten von "..peers.." weiteren Gildencharakteren\n\nAlle Informationen bleiben im Addonfenster. Zum ersten Abgleich die eigenen Berufe öffnen und im Reiter Gildenrezepte „Gildendaten abfragen“ wählen.")
    elseif U.tab>=2 and U.tab<=4 then
        local recipe=fillList(page)
        if recipe then
            if page.guild then guildDetails(page,recipe) elseif page.comparison then gearDetails(page,recipe) else materialDetails(page,recipe) end
        end
    elseif U.tab==5 then updateDungeons(page)
    elseif U.tab==6 then U.updateCalendar(page)
    elseif U.tab==7 then U.updateAdmin(page)
    elseif U.tab==8 then
        page.share.label:SetText("Unsichtbarer Gildendatenaustausch: "..(S.db.settings.share and "AN" or "AUS"))
    end
end

local monthNames={"Januar","Februar","März","April","Mai","Juni","Juli","August","September","Oktober","November","Dezember"}
function U.openEventEditor(day,event)
    if not G.key then S.status("Für Gildentermine musst du in einer Gilde sein.");return end
    if not S.Access.can("calendarWrite") then S.status("Dein Gildenrang hat kein Schreibrecht für Termine.");return end
    if not U.editor then
        local f=CreateFrame("Frame",nil,U.frame,"BackdropTemplate")
        U.editor=f;f:SetSize(650,392);f:SetPoint("CENTER");f:SetFrameStrata("DIALOG");f:EnableMouse(true)
        paint(f,.045,.065,.105)
        f.heading=text(f,24,20,580,30,"Termin anlegen",gold,20)
        f.titleInput=edit(f,30,95,580,"Titel / Dungeon / Raid",80)
        f.dateInput=edit(f,30,164,300,"TT.MM.JJJJ HH:MM (lokale Zeit)",16)
        f.kindInput=dropdown(f,354,163,256,function(value) f.kind=value end)
        f.kindInput:setOptions({{label="Dungeon",value="DUNGEON"},{label="Raid",value="RAID"},{label="Event",value="EVENT"}})
        f.noteInput=edit(f,30,237,580,"Hinweis (optional)",180)
        button(f,30,314,280,36,"Speichern",function()
            local when=C.parseDate(f.dateInput:GetText(),time())
            if not when then S.status("Gültigen zukünftigen Termin als TT.MM.JJJJ HH:MM eintragen.");return end
            local ok,notice
            if f.eventID then ok,notice=G.updateEvent(f.eventID,f.titleInput:GetText(),when,f.noteInput:GetText(),f.kind)
            else ok,notice=G.createEvent(f.titleInput:GetText(),when,f.noteInput:GetText(),f.kind) end
            S.status(notice);if ok then f:Hide() end
        end)
        button(f,330,314,280,36,"Abbrechen",function() f:Hide() end)
        f:SetScript("OnHide",function()
            f.titleInput:ClearFocus();f.dateInput:ClearFocus();f.noteInput:ClearFocus();f.kindInput.menu:Hide()
        end)
    end
    local f=U.editor
    f.eventID=event and event.id;f.kind=event and event.kind or "DUNGEON"
    f.heading:SetText(event and "Eigenen Termin bearbeiten" or "Termin anlegen")
    f.titleInput:SetText(event and event.title or "")
    f.noteInput:SetText(event and event.note or "")
    f.dateInput:SetText(event and date("%d.%m.%Y %H:%M",event.startAt)
        or string.format("%02d.%02d.%04d 20:00",day.day,day.month,day.year))
    f.kindInput.label:SetText(M.kinds[f.kind].."  v")
    U.addEditorDelete();U.deleteEventButton:SetShown(f.eventID~=nil)
    f:Show()
end

function U.calendarPage(page)
    local today=date("*t",time());page.year=today.year;page.month=today.month;page.day=today.day;page.eventPage=1
    local function moveMonth(delta)
        page.month=page.month+delta
        if page.month==0 then page.month=12;page.year=page.year-1 end
        if page.month==13 then page.month=1;page.year=page.year+1 end
        page.day=1;page.selected=nil;page.eventPage=1;U.dirty=true
    end
    button(page,8,7,44,32,"<",function() moveMonth(-1) end)
    page.heading=text(page,70,12,365,30,"",gold,22)
    button(page,446,7,100,32,"Heute",function()
        local now=date("*t",time());page.year=now.year;page.month=now.month;page.day=now.day
        page.selected=nil;page.eventPage=1;U.dirty=true
    end)
    button(page,564,7,44,32,">",function() moveMonth(1) end)
    for i,day in ipairs({"Mo","Di","Mi","Do","Fr","Sa","So"}) do text(page,15+(i-1)*87,57,79,22,day,muted,13) end
    page.cells={}
    for i=1,42 do
        local b=button(page,8+((i-1)%7)*87,87+math.floor((i-1)/7)*66,84,63,"",function(self)
            if self.day then page.day=self.day;page.selected=nil;page.eventPage=1;U.dirty=true end
        end)
        b.label:SetJustifyH("LEFT");b.label:SetJustifyV("TOP");b.label:SetFont(STANDARD_TEXT_FONT,12)
        page.cells[i]=b
    end
    text(page,8,501,600,35,"Dungeon · Raid · Event  |  Alle Zeiten sind lokale PC-Zeit.\nTermine bleiben bis 24 Stunden nach Beginn sichtbar.",muted,12)
    page.dayHeading=text(page,646,10,354,30,"",gold,18)
    page.eventRows={}
    for i=1,3 do
        local b=button(page,646,55+(i-1)*38,350,35,"",function(self) page.selected=self.event.id;U.dirty=true end)
        b.label:SetJustifyH("LEFT");page.eventRows[i]=b
    end
    button(page,646,178,42,28,"<",function() page.eventPage=math.max(1,page.eventPage-1);U.dirty=true end)
    page.eventCount=text(page,706,186,230,22,"",muted,12)
    button(page,954,178,42,28,">",function() page.eventPage=page.eventPage+1;U.dirty=true end)
    page.detail=scrollText(page,646,222,330,215)
    for i,role in ipairs({"TANK","HEALER","DAMAGER"}) do
        button(page,646+(i-1)*119,450,112,30,roleNames[role],function()
            if not G.signup(page.selected,role) then S.status("Zuerst einen aktuellen Gildentermin auswählen.") end
        end)
    end
    button(page,646,492,112,30,"Neu",function()
        U.openEventEditor({year=page.year,month=page.month,day=page.day})
    end)
    page.edit=button(page,765,492,112,30,"Bearbeiten",function()
        if page.selectedEvent and page.selectedEvent.owner==S.me then U.openEventEditor(nil,page.selectedEvent) end
    end)
    button(page,884,492,112,30,"Abmelden",function() G.signup(page.selected,nil) end)
end

function U.updateCalendar(page)
    page.heading:SetText(monthNames[page.month].." "..page.year)
    page.dayHeading:SetText(string.format("%02d.%02d.%04d",page.day,page.month,page.year))
    local monthEvents,dayEvents={},{}
    for _,event in ipairs(M.events(G.profiles(),time())) do
        local d=date("*t",event.startAt)
        if d.year==page.year and d.month==page.month then
            monthEvents[d.day]=monthEvents[d.day] or {};table.insert(monthEvents[d.day],event)
            if d.day==page.day then dayEvents[#dayEvents+1]=event end
        end
    end
    local days,offset=M.month(page.year,page.month)
    for i,b in ipairs(page.cells) do
        local day=i-offset;b.day=day>=1 and day<=days and day or nil
        b:SetShown(b.day~=nil)
        if b.day then
            local count=monthEvents[day] and #monthEvents[day] or 0
            b.label:SetText(day..(count>0 and ("\n"..count.." Termin"..(count==1 and "" or "e")) or ""))
            b:SetBackdropBorderColor(unpack(day==page.day and gold or {.20,.24,.31}))
        end
    end
    page.eventPage=math.min(page.eventPage,math.max(1,math.ceil(#dayEvents/3)))
    page.eventCount:SetText(#dayEvents.." Termine · "..page.eventPage.." / "..math.max(1,math.ceil(#dayEvents/3)))
    local selected
    for _,event in ipairs(dayEvents) do if event.id==page.selected then selected=event end end
    if not selected and #dayEvents>0 then selected=dayEvents[1];page.selected=selected.id end
    page.selectedEvent=selected;page.edit:SetShown(selected~=nil and selected.owner==S.me)
    for i,b in ipairs(page.eventRows) do
        local event=dayEvents[(page.eventPage-1)*3+i];b.event=event;b:SetShown(event~=nil)
        if event then b.label:SetText(date("%H:%M",event.startAt).." · "..M.kinds[event.kind].." · "..event.title) end
    end
    if not selected then page.detail:set("Kein Termin an diesem Tag.\n\nMit „Neu“ einen Dungeon, Raid oder ein anderes Gildenevent eintragen. Im Kalender einen Tag auswählen, um dessen Termine zu sehen.");return end
    local lines={selected.title,M.kinds[selected.kind].." · "..stamp(selected.startAt),"Ersteller: "..selected.owner,selected.note,"","Anmeldungen:"}
    for _,signup in ipairs(selected.signups) do lines[#lines+1]=roleNames[signup.role].." · "..signup.name end
    lines[#lines+1]="";lines[#lines+1]="Zum Löschen eines eigenen Termins „Bearbeiten“ öffnen."
    page.detail:set(table.concat(lines,"\n"))
    -- Editor offers deletion only for the current character's own event.
    if not U.deleteEventButton and U.editor then U.addEditorDelete() end
end

function U.addEditorDelete()
    if U.deleteEventButton or not U.editor then return end
    local b=button(U.editor,425,20,185,28,"Termin löschen",function()
        if U.editor.eventID then G.removeEvent(U.editor.eventID);U.editor:Hide() end
    end)
    U.deleteEventButton=b
    U.editor:HookScript("OnShow",function() b:SetShown(U.editor.eventID~=nil) end)
end

function U.adminPage(page)
    page.mode="inactive";page.page=1
    text(page,15,12,950,30,"Gildenverwaltung",gold,22)
    button(page,15,62,220,32,"Inaktive Charaktere",function() page.mode="inactive";U.dirty=true end)
    button(page,251,62,220,32,"Rangrechte",function() page.mode="permissions";U.dirty=true end)
    page.inactive=CreateFrame("Frame",nil,page);page.inactive:SetPoint("TOPLEFT",0,-116);page.inactive:SetSize(1000,420)
    page.permissions=CreateFrame("Frame",nil,page);page.permissions:SetPoint("TOPLEFT",0,-116);page.permissions:SetSize(1000,420)
    local body=page.inactive
    page.days=edit(body,24,31,90,"Länger offline als (Tage)",4);page.days:SetText("30");page.days:SetNumeric(true)
    page.days:SetScript("OnTextChanged",function() page.page=1;U.dirty=true end)
    button(body,267,29,220,30,"Gildenliste aktualisieren",function()
        C.call(C_GuildInfo and C_GuildInfo.GuildRoster);G.context();U.dirty=true
    end)
    text(body,24,81,940,43,"Die letzte Onlinezeit stammt aus der WoW-Gildenliste, auch ohne Addon beim betroffenen Charakter. Monate werden mit 30,5 Tagen angenähert; fehlende Werte bleiben unbekannt.",muted,12)
    page.inactiveList=scrollText(body,24,139,928,216)
    button(body,24,376,70,30,"<",function() page.page=math.max(1,page.page-1);U.dirty=true end)
    page.inactiveCount=text(body,112,384,720,24,"",muted,12)
    button(body,902,376,70,30,">",function() page.page=page.page+1;U.dirty=true end)
    local rights=page.permissions
    text(rights,24,5,940,55,"Ein ausgewählter Rang und alle höheren Ränge erhalten das Recht. Gildenleitung und fest eingetragene Projektadmins haben immer Zugriff. Die eigentlichen WoW-Gildenränge werden dabei nicht verändert.",muted,13)
    page.permissionInputs={}
    local descriptions={"Gildenrezepte lesen","Eigenen Rezeptstand teilen","Kalender und Dungeons lesen","Eigene Termine und Anmeldungen schreiben","Adminbereich lesen"}
    for i,key in ipairs(M.permissionKeys) do
        text(rights,24,83+(i-1)*53,390,32,descriptions[i],white,14)
        local b=dropdown(rights,435,76+(i-1)*53,480,function(value)
            local _,notice=S.Access.set(key,value);S.status(notice);U.dirty=true
        end)
        page.permissionInputs[key]=b
    end
    page.policyInfo=text(rights,24,352,940,68,"",muted,12)
end

function U.updateAdmin(page)
    page.inactive:SetShown(page.mode=="inactive");page.permissions:SetShown(page.mode=="permissions")
    if page.mode=="inactive" then
        local days=math.max(1,math.min(9999,tonumber(page.days:GetText()) or 30))
        local rows,unknown=M.inactive(G.roster,days)
        page.page=math.min(page.page,math.max(1,math.ceil(#rows/8)))
        local lines={}
        for i=(page.page-1)*8+1,math.min(#rows,page.page*8) do
            local r=rows[i]
            lines[#lines+1]=r.name.." · "..(r.rank or "Rang unbekannt").." · Stufe "..(r.level or "?")
            lines[#lines+1]="Offline: "..r.lastOnline.." (ca. "..math.floor(r.days).." Tage)\n"
        end
        if #rows==0 then lines[1]="Keine passenden Charaktere mit verfügbarer Offlinezeit." end
        page.inactiveList:set(table.concat(lines,"\n"))
        page.inactiveCount:SetText(#rows.." länger als "..days.." Tage offline · "..unknown.." unbekannt · Seite "..page.page.."/"..math.max(1,math.ceil(#rows/8)))
    else
        local count=C.call(GuildControlGetNumRanks) or 0
        local options,names={},{}
        for i=1,math.min(15,count) do
            local name=C.call(GuildControlGetRankName,i) or ("Rang "..(i-1))
            names[i-1]=name;options[#options+1]={label=name.." und höher",value=i-1}
        end
        options[#options+1]={label="Alle Gildenränge",value=99};names[99]="Alle Gildenränge"
        local policy=S.Access.policy();local manager=S.Access.can("managePermissions")
        for _,key in ipairs(M.permissionKeys) do
            local b=page.permissionInputs[key]
            b:setOptions(manager and options or {})
            b.label:SetText(names[policy[key]] or ("Rang "..policy[key].." und höher"))
        end
        page.policyInfo:SetText((manager and "Du kannst die Rechte ändern." or "Nur Gildenleitung und feste Projektadmins können diese Rechte ändern.")
            .." Stand: "..(policy.revision>0 and ("Version "..policy.revision.." von "..policy.author) or "Voreinstellung")
            .."\nDie Rangregeln steuern die Oberfläche und akzeptierte Änderungen. Sie verschlüsseln keine über den Gildenkanal verteilten Daten.")
    end
end
