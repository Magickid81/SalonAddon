local _, S = ...
local M,C,G=S.Model,S.Client,S.Guild
local U={pages={},tab=1,dirty=true}
S.UI=U
local gold={.93,.77,.53};local muted={.66,.68,.74};local white={.94,.94,.96}
local theme={sidebar={.112,.113,.145,1},surface={.155,.157,.19,1},button={.18,.18,.22,1},
    row={.115,.116,.147,1},alternate={.135,.136,.168,1},branch={.18,.162,.205,1},
    selected={.27,.19,.235,1},border={.29,.29,.34,1},separator={.205,.207,.245,1},track={.26,.26,.30,1}}
local windowWidth,windowHeight=1260,690
local pageLeft,pageTop=228,100
local logo="Interface\\AddOns\\SalonAddon\\Media\\GuildLogo"
local roseIcon="Interface\\AddOns\\SalonAddon\\Media\\RoseHeader.blp"
local minimapIcon="Interface\\AddOns\\SalonAddon\\Media\\RoseMinimap.blp"
local labels={"Start","Berufe & Material","Aufträge","Gildenrezepte","Verzauberungen","Kalender","Admin","Einstellungen"}
local navIcons={"INV_Misc_Book_09","Trade_BlackSmithing","INV_Misc_Note_06","INV_Scroll_03","INV_Enchant_DustDream","INV_Misc_PocketWatch_01","INV_Misc_Tournaments_banner_Human","INV_Misc_Gear_01"}
local roleNames={TANK="Tank",HEALER="Heiler",DAMAGER="Schaden"}
local function paint(frame,r,g,b,a)
    frame:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
    frame:SetBackdropColor(r,g,b,a or 1);frame:SetBackdropBorderColor(unpack(theme.border))
end
local function panel(parent,x,y,w,h)
    local f=CreateFrame("Frame",nil,parent,"BackdropTemplate")
    f:SetPoint("TOPLEFT",x,-y);f:SetSize(w,h);paint(f,unpack(theme.surface))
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
    b:SetPoint("TOPLEFT",x,-y);b:SetSize(w,h);paint(b,unpack(theme.button))
    b.label=text(b,8,7,w-16,h-10,label,white,13);b.label:SetJustifyH("CENTER")
    b:SetScript("OnClick",callback)
    b:SetScript("OnEnter",function(self) self:SetBackdropBorderColor(unpack(gold)) end)
    b:SetScript("OnLeave",function(self) self:SetBackdropBorderColor(unpack(self.selectedRow and gold or theme.border)) end)
    return b
end
local function rowStyle(b,selected,branch,alternate)
    b.selectedRow=selected==true
    b:SetBackdropColor(unpack(selected and theme.selected or branch and theme.branch or alternate and theme.alternate or theme.row))
    b:SetBackdropBorderColor(unpack(selected and gold or theme.separator))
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
local function image(parent,x,y,w,h,texture)
    local t=parent:CreateTexture(nil,"ARTWORK")
    t:SetPoint("TOPLEFT",x,-y);t:SetSize(w,h);t:SetTexture(texture or logo,"CLAMP","CLAMP","TRILINEAR")
    return t
end
local function dropdown(parent,x,y,w,onSelect)
    local b=button(parent,x,y,w,30,"Alle Berufe  v",function(self)
        self.menu:SetShown(not self.menu:IsShown())
    end)
    b.menu=CreateFrame("Frame",nil,b,"BackdropTemplate");b.menu:SetPoint("TOPLEFT",b,"BOTTOMLEFT",0,-2)
    b.menu:SetSize(w,30);paint(b.menu,unpack(theme.surface));b.menu:SetFrameStrata("DIALOG");b.menu:Hide()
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
U.widgets={paint=paint,panel=panel,text=text,button=button,edit=edit,tooltip=tooltip,scrollText=scrollText,gold=gold,muted=muted,white=white,theme=theme,rowStyle=rowStyle}
local function chosen(page)
    for _,recipe in ipairs(page.filtered or {}) do if recipe.id==page.selected then return recipe end end
end

function U.select(index)
    if not S.Access.canReadTab(index) then S.status("Dein Gildenrang hat für diesen Bereich kein Leserecht.");return end
    if U.editor and index~=6 then U.editor:Hide() end
    local page=U.pages[index]
    if not page.built then
        if page.buildFailed then S.status("Diese Ansicht konnte nicht aufgebaut werden. Bitte /reload ausführen.");return end
        local ok=pcall(U.builders[index],page)
        if not ok then
            page.buildFailed=true;page:Hide()
            S.status("Diese Ansicht konnte nicht aufgebaut werden. Bitte /reload ausführen.");return
        end
        page.built=true
    end
    if index==3 and (U.unreadOrderCount or 0)>0 then
        local page=U.pages[3];page.mode="ALL";page.listPage=1;page.selected=nil
    end
    U.tab=index
    for i,page in ipairs(U.pages) do page:SetShown(i==index) end
    for i,b in ipairs(U.tabs) do
        local selected=i==index
        b.selectedRow=selected;b:SetBackdropColor(unpack(selected and theme.selected or theme.sidebar))
        b:SetBackdropBorderColor(unpack(selected and gold or theme.sidebar));b.label:SetTextColor(unpack(selected and gold or white))
        b.indicator:SetShown(selected)
    end
    U.pageTitle:SetText(labels[index])
    for _,page in ipairs(U.pages) do
        if page.memberFilter then page.memberFilter.menu:Hide() end
    end
    U.dirty=true;U.update()
end

local professionIcons={[164]="Trade_BlackSmithing",[165]="INV_Misc_ArmorKit_17",[171]="Trade_Alchemy",[182]="Trade_Herbalism",
    [185]="INV_Misc_Food_15",[186]="Trade_Mining",[197]="Trade_Tailoring",[202]="Trade_Engineering",[333]="Trade_Engraving",
    [356]="Trade_Fishing",[393]="INV_Misc_Pelt_Wolf_01",[129]="Spell_Holy_SealOfSacrifice"}
local professionIDs={Angeln=356,Bergbau=186,["Erste Hilfe"]=129,Kochkunst=185,Lederverarbeitung=165,Schmiedekunst=164,
    Schneiderei=197,Verzauberkunst=333,Alchemie=171,Ingenieurskunst=202,["Kräuterkunde"]=182,["Kürschnerei"]=393,
    Fishing=356,Mining=186,["First Aid"]=129,Cooking=185,Leatherworking=165,Blacksmithing=164,Tailoring=197,
    Enchanting=333,Alchemy=171,Engineering=202,Herbalism=182,Skinning=393}
function U.professionIcon(id,name)
    local icon=professionIcons[id] or professionIcons[professionIDs[name]]
    return icon and "Interface\\Icons\\"..icon or nil
end

local function home(page)
    local crest=panel(page,8,2,298,526)
    image(crest,49,22,200,217,logo)
    page.homeName=text(crest,20,255,258,34,"",white,21)
    page.homeGuild=text(crest,20,294,258,45,"",gold,15)
    page.homeClass=text(crest,20,344,258,25,"",muted,13)
    page.homeSync=text(crest,20,382,258,42,"",muted,13)
    button(crest,18,437,262,34,"Gildendaten abgleichen",function() G.request() end)
    button(crest,18,479,262,32,"Meine Verzauberungen",function() U.select(5) end)

    page.metrics={}
    local cards={{"Erfasste Berufe",2,"Trade_BlackSmithing"},{"Bekannte Rezepte",4,"INV_Scroll_03"},
        {"Gildenprofile",4,"INV_Misc_Book_09"},{"Offene Aufträge",3,"INV_Misc_Note_06"}}
    for i,card in ipairs(cards) do
        local b=button(page,320+((i-1)%2)*344,2+math.floor((i-1)/2)*82,336,72,"",function() U.select(card[2]) end)
        b.label:ClearAllPoints();b.label:SetPoint("TOPLEFT",66,-12);b.label:SetSize(254,20);b.label:SetJustifyH("LEFT")
        b.label:SetText(card[1]);b.label:SetTextColor(unpack(muted))
        text(b,16,16,38,40,"|TInterface\\Icons\\"..card[3]..":36:36|t",white,13)
        page.metrics[i]=text(b,66,34,254,30,"",white,22)
    end
    local professions=panel(page,320,166,680,188)
    text(professions,16,12,510,24,"Deine Berufe",gold,17)
    button(professions,535,7,130,28,"Berufe öffnen",function() U.select(2) end)
    page.professionRows={}
    for i=1,6 do
        local x=16+((i-1)%2)*330;local y=48+math.floor((i-1)/2)*41
        local slot=CreateFrame("Frame",nil,professions);slot:SetPoint("TOPLEFT",x,-y);slot:SetSize(322,39)
        slot.icon=text(slot,0,2,28,30,"",white,13)
        slot.label=text(slot,35,0,208,19,"",white,13)
        slot.rank=text(slot,241,0,75,19,"",muted,12);slot.rank:SetJustifyH("RIGHT")
        local track=image(slot,35,23,280,5,"Interface\\Buttons\\WHITE8X8");track:SetVertexColor(unpack(theme.track))
        slot.fill=image(slot,35,23,1,5,"Interface\\Buttons\\WHITE8X8");slot.fill:SetVertexColor(unpack(gold))
        page.professionRows[i]=slot
    end
    page.professionEmpty=text(professions,16,58,640,65,"Öffne deine Berufe, um Rezepte und Fertigkeitsstand zu erfassen.",muted,14)
    local schedule=panel(page,320,366,680,162)
    text(schedule,16,12,510,24,"Nächste Gildentermine",gold,17)
    button(schedule,535,7,130,28,"Kalender öffnen",function() U.select(6) end)
    page.homeEvents=text(schedule,16,45,644,100,"",white,14)
end

local function updateHome(page)
    local professions={};local known=0
    for id,p in pairs(S.character.professions or {}) do
        professions[#professions+1]={id=id,name=p.name,rank=p.rank,maximum=p.maximum}
        for _,r in pairs(p.recipes or {}) do if r.learned then known=known+1 end end
    end
    table.sort(professions,function(a,b)return a.name<b.name end)
    local profiles=G.profiles();local peers=0;for name in pairs(profiles) do if name~=S.me then peers=peers+1 end end
    local orders=0
    if S.Access.canReadTab(3) then
        for _,order in ipairs(S.Workshop.orders()) do
            if order.state~="RECEIVED" and order.state~="CANCELLED" and order.state~="DECLINED" then orders=orders+1 end
        end
    end
    local values={#professions,known,S.Access.canReadTab(4) and peers or "–",S.Access.canReadTab(3) and orders or "–"}
    for i,widget in ipairs(page.metrics) do widget:SetText(tostring(values[i])) end
    page.homeName:SetText(S.me or "")
    page.homeGuild:SetText(G.guildName or "Keine Gilde")
    local member=G.roster[S.me]
    local level=member and member.level or C.call(UnitLevel,"player")
    local class=member and member.className or C.call(UnitClass,"player")
    if issecretvalue and issecretvalue(level) then level=nil end
    if issecretvalue and issecretvalue(class) then class=nil end
    page.homeClass:SetText((type(level)=="number" and "Stufe "..level.." · " or "")..(type(class)=="string" and class or "WoW Forever"))
    page.homeSync:SetText(S.db.settings.share and "Gildendatenaustausch aktiv" or "Gildendatenaustausch pausiert")
    page.professionEmpty:SetShown(#professions==0)
    for i,row in ipairs(page.professionRows) do
        local p=professions[i];row:SetShown(p~=nil)
        if p then
            row.icon:SetText("|T"..(U.professionIcon(p.id,p.name) or "Interface\\Icons\\INV_Misc_Book_09")..":26:26|t")
            row.label:SetText(p.name);row.rank:SetText(tostring(p.rank or 0).." / "..tostring(p.maximum or 0))
            local fraction=type(p.maximum)=="number" and p.maximum>0 and math.max(0,math.min(1,(p.rank or 0)/p.maximum)) or 0
            row.fill:SetShown(fraction>0);row.fill:SetWidth(math.max(1,280*fraction))
        end
    end
    local lines={}
    if S.Access.canReadTab(6) then
        local now=time()
        for _,event in ipairs(M.events(profiles,now)) do
            if event.startAt>=now then
                lines[#lines+1]=date("%d.%m. %H:%M",event.startAt).."   "..event.title.." · "..event.mainCount.." angemeldet"
                if #lines>=3 then break end
            end
        end
        if #lines==0 then lines[1]="Keine kommenden Termine eingetragen." end
    else lines[1]="Dein Gildenrang hat keinen Kalenderzugriff." end
    page.homeEvents:SetText(table.concat(lines,"\n\n"))
end

local function recipePage(page)
    page.search=edit(page,12,31,575,"Suche: Name, Rezept-ID oder Rezeptlink",240)
    page.search:SetScript("OnTextChanged",function() page.selected=nil;page.memberPage=1;U.dirty=true end)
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
    button(page,614,29,180,30,"Gildendaten abfragen",function() G.request() end)
    button(page,810,29,180,30,"Beruf erfassen",function() S.scan() end)
    text(page,8,73,992,36,"Beruf und Kategorie aufklappen. Vorhandene Kategorien werden automatisch ergänzt.",muted,12)
    page.list=U.createRecipeTree(page,8,112,440,378,12,function(recipe)
        page.selected=recipe.id;page.memberPage=1;U.dirty=true
    end)
    page.title=text(page,474,114,514,48,"Rezept auswählen",gold,18)
    page.ownCard=panel(page,474,165,514,83)
    page.ownName=text(page.ownCard,12,8,490,20,"",gold,14)
    page.ownStatus=text(page.ownCard,12,31,490,20,"",white,14)
    page.ownScan=text(page.ownCard,12,54,490,20,"",muted,12)
    page.memberFilter=dropdown(page,474,261,218,function(value) page.memberFilterValue=value;page.memberPage=1;U.dirty=true end)
    page.memberFilterValue="data"
    page.memberFilter:setOptions({{label="Mit Rezeptdaten",value="data"},{label="Alle Mitglieder",value="all"},
        {label="Kennt das Rezept",value="known"},{label="Rezept fehlt",value="missing"},
        {label="Veraltete Daten",value="stale"},{label="Ohne Rezeptdaten",value="unknown"}})
    page.memberSummary=text(page,704,261,282,42,"",muted,12)
    page.details=scrollText(page,474,310,496,175)
    page.memberPage=1
    button(page,474,501,70,30,"<",function() page.memberPage=math.max(1,page.memberPage-1);U.dirty=true end)
    page.memberCount=text(page,557,510,330,24,"",muted,12)
    button(page,900,501,70,30,">",function() page.memberPage=page.memberPage+1;U.dirty=true end)
end

local function settingsPage(page)
    text(page,25,20,470,30,"Darstellung & Einstellungen",gold,22)
    text(page,25,71,455,42,"Die Fensterhelligkeit verändert den Hintergrund.",muted,14)
    for i,value in ipairs({.025,.075,.15}) do
        button(page,25+(i-1)*151,112,140,34,({"Dunkel","Mittel","Hell"})[i],function()
            S.db.settings.brightness=value;U.style()
        end)
    end
    page.share=button(page,25,170,455,36,"",function()
        S.db.settings.share=not S.db.settings.share
        if S.db.settings.share then G.request() else
            G.queue={};G.queueIndex=1;G.transfers={};G.sendAt=nil;G.calendarQueue={};G.calendarIndex=1;G.calendarTransfers={};G.calendarAt=nil
            G.repairRequests={};G.repairAt=nil;S.Workshop.context(G.key)
        end
        U.dirty=true
    end)
    text(page,25,225,455,112,"Ausgetauscht werden Berufsrezepte, Materialgesuche, Aufträge, Termine und Anmeldungen. Persönliche Taschen-/Bankbestände, Gold, Chattexte und Ausrüstung bleiben lokal.",muted,14)
    button(page,25,346,455,34,"Fensterposition zurücksetzen",function()
        S.db.settings.position=nil;U.frame:ClearAllPoints();U.frame:SetPoint("CENTER")
    end)
    button(page,25,390,455,34,"Empfangene Gildendaten löschen",function()
        if G.key then
            local guild=S.db.guilds[G.key];guild.members={};guild.calendars={}
            if guild.workshop then guild.workshop.catalogs={};guild.workshop.orders={};guild.workshop.categories={};guild.workshop.offers={} end
            S.Workshop.invalidateCategories(false)
        end
        S.status("Empfangene Daten dieser Gilde lokal gelöscht.");U.dirty=true
    end)
    local worlds={normal="Normal PvE",pvp="PvP",rp="RP",rppvp="RP-PvP",hardcore="Hardcore"}
    text(page,25,456,455,70,"Salon Addon "..S.version.." · WoW Forever\nServer: "..(worlds[S.ruleset] or "Spielregeln unbekannt").."\nÖffnen: Minimap-Knopf oder /salon",muted,13)
    text(page,530,20,466,30,"Gildenabgleich",gold,22)
    button(page,530,65,466,34,"Gildendaten abgleichen",function() G.request() end)
    page.syncSummary=text(page,530,115,466,72,"",white,13)
    page.syncDetails=scrollText(page,530,195,450,335)
end

local function updateSettings(page)
    page.share.label:SetText("Gildendatenaustausch: "..(S.db.settings.share and "AN" or "AUS"))
    if not G.key then
        page.syncSummary:SetText("Keine Gilde");page.syncDetails:set("");page.lastSyncSummary=nil;page.lastSyncDetails=nil;return
    end
    local report=G.syncReport()
    local summary=report.online.." andere Mitglieder online · "..report.onlineProfiles.." mit Profildaten\n"
        ..report.profiles.." gespeicherte Profile · "..report.catalogs.." Handwerkskataloge\n"
        ..(not S.db.settings.share and "Datenaustausch pausiert" or report.outgoing>0 and (report.outgoing.." Datenpakete ausstehend")
            or report.planned and "Abgleich vorbereitet" or "Kein eigener Versand ausstehend")
    if S.db.settings.share and G.hourlyAt then
        summary=summary.."\nAutomatischer Abgleich in "..math.max(0,math.ceil((G.hourlyAt-GetTime())/60)).." Min."
    end
    if page.lastSyncSummary~=summary then page.syncSummary:SetText(summary);page.lastSyncSummary=summary end
    local lines={}
    for _,member in ipairs(report.members) do
        lines[#lines+1]=member.name..(member.online and " · online" or " · offline")..(member.version and (" · v"..member.version) or "")
        if member.professions~=nil then lines[#lines+1]=member.professions.." Berufe · "..member.recipes.." Rezepte"
            ..(member.profileAt and member.profileAt>0 and " · "..stamp(member.profileAt) or "")
        else lines[#lines+1]="Noch keine Berufsdaten empfangen" end
        lines[#lines+1]=(member.catalog~=nil and member.catalog.." Herstellereinträge" or "Kein Handwerkskatalog")
            ..(member.catalogAt and member.catalogAt>0 and " · "..stamp(member.catalogAt) or "")
        if member.profileProgress then lines[#lines+1]="Berufsprofil: "..member.profileProgress.." Pakete empfangen" end
        if member.catalogProgress then lines[#lines+1]="Handwerk: "..member.catalogProgress.." Pakete empfangen" end
        if member.stalled then lines[#lines+1]="Übertragung stockt. Bei Bedarf erneut abgleichen." end
        lines[#lines+1]=""
    end
    local details=#lines>0 and table.concat(lines,"\n") or "Keine anderen Online-Mitglieder oder gespeicherten Gildendaten vorhanden."
    if page.lastSyncDetails~=details then page.syncDetails:set(details);page.lastSyncDetails=details end
end

function U.style()
    if not U.frame then return end
    local value=S.db.settings.brightness
    local base=.075+value*.65
    paint(U.frame,base,base+.005,base+.025,.99)
end

local function fitWindow(frame)
    local scale=math.min(1,(UIParent:GetWidth()-30)/windowWidth,(UIParent:GetHeight()-30)/windowHeight)
    scale=math.max(.1,scale)
    if frame.salonScale~=scale then frame:SetScale(scale);frame.salonScale=scale end
end

function U.create()
    if U.frame then return end
    local f=CreateFrame("Frame","SalonAddonFrame",UIParent,"BackdropTemplate")
    U.frame=f;f:SetSize(windowWidth,windowHeight);f:SetFrameStrata("HIGH");f:SetClampedToScreen(true)
    fitWindow(f);f:SetMovable(true);f:EnableMouse(true);f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart",function(self) self:StartMoving() end)
    f:SetScript("OnDragStop",function(self)
        self:StopMovingOrSizing()
        local point,_,relative,x,y=self:GetPoint()
        S.db.settings.position={point=point,relative=relative,x=x,y=y}
    end)
    local pos=S.db.settings.position
    if pos then f:SetPoint(pos.point,UIParent,pos.relative,pos.x,pos.y) else f:SetPoint("CENTER") end
    U.sidebar=panel(f,8,8,206,674);U.sidebar:SetBackdropColor(unpack(theme.sidebar))
    image(U.sidebar,12,17,44,44,roseIcon)
    text(U.sidebar,65,21,130,22,"Salon Addon",gold,17)
    text(U.sidebar,65,46,130,35,"Schwarze Rose",muted,12)
    U.pageTitle=text(f,pageLeft+8,15,820,38,"Start",white,26)
    U.guildLabel=text(f,pageLeft+8,57,970,25,"",muted,13)
    button(f,windowWidth-43,14,30,30,"X",function() f:Hide() end)
    U.sidebarName=text(U.sidebar,15,612,177,25,"",white,13)
    U.sidebarVersion=text(U.sidebar,15,638,177,19,"WoW Forever · v"..S.version,muted,11)
    U.tabs={}
    for i,label in ipairs(labels) do
        local b=button(U.sidebar,10,102+(i-1)*52,186,46,label,function() U.select(i) end)
        b.label:ClearAllPoints();b.label:SetPoint("TOPLEFT",43,-14);b.label:SetSize(138,24);b.label:SetJustifyH("LEFT")
        text(b,12,11,26,26,"|TInterface\\Icons\\"..navIcons[i]..":23:23|t",white,12)
        b.indicator=text(b,2,15,9,22,">",gold,12)
        b:SetScript("OnLeave",function(self) self:SetBackdropBorderColor(unpack(self.selectedRow and gold or theme.sidebar)) end)
        U.tabs[i]=b
        local page=CreateFrame("Frame",nil,f);page:SetPoint("TOPLEFT",pageLeft,-pageTop);page:SetSize(1020,540);page:Hide();U.pages[i]=page
    end
    U.builders={home,U.workshopPage,U.ordersPage,recipePage,U.enchantmentPage,U.calendarPage,U.adminPage,settingsPage}
    U.statusLabel=text(f,pageLeft+8,658,1010,23,"",muted,12)
    f:SetScript("OnShow",function() fitWindow(f);U.dirty=true;if S.ready then S.windowOpened() end end)
    f:SetScript("OnHide",function()
        S.Workshop.invalidateCrafts()
        if U.editor then U.editor:Hide() end
        for _,page in ipairs(U.pages) do
            if page.search then page.search:ClearFocus() end
            if page.memberFilter then page.memberFilter.menu:Hide() end
            if page.workshop then page.quantity:ClearFocus();page.note:ClearFocus() end
        end
    end)
    UISpecialFrames=UISpecialFrames or {};table.insert(UISpecialFrames,"SalonAddonFrame")
    U.style();f:Hide();U.select(1)
end

function U.minimap()
    if not Minimap or U.mapButton then return end
    local b=CreateFrame("Button","SalonAddonMinimapButton",Minimap,"BackdropTemplate")
    U.mapButton=b;b:SetSize(28,28);b:SetPoint("TOPLEFT",Minimap,"TOPLEFT",-12,-2)
    b:SetFrameStrata("MEDIUM");paint(b,.03,.05,.10)
    image(b,2,2,24,24,minimapIcon)
    local badge=CreateFrame("Frame",nil,b,"BackdropTemplate")
    badge:SetSize(16,16);badge:SetPoint("TOPRIGHT",b,"TOPRIGHT",2,2);paint(badge,.72,.10,.12)
    badge:SetBackdropBorderColor(1,.70,.34,1);badge:Hide();b.orderBadge=badge
    b.orderCount=text(badge,0,1,16,14,"",white,10);b.orderCount:SetJustifyH("CENTER")
    b:SetScript("OnClick",function()
        if (U.unreadOrderCount or 0)>0 and S.Access.canReadTab(3) then
            U.create();U.frame:Show();U.select(3)
        else U.toggle() end
    end)
    b:SetScript("OnEnter",function(self)
        GameTooltip:SetOwner(self,"ANCHOR_LEFT");GameTooltip:SetText("Salon Addon")
        local count=U.unreadOrderCount or 0
        if count>0 then
            GameTooltip:AddLine(count..(count==1 and " Auftrag mit Neuigkeiten" or " Aufträge mit Neuigkeiten"),1,.35,.32)
            GameTooltip:AddLine("Aufträge öffnen",.88,.70,.34)
        else GameTooltip:AddLine("Gildenfenster öffnen",.88,.70,.34) end
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave",function() GameTooltip:Hide() end)
    if U.refreshOrderBadge then U.refreshOrderBadge() end
end

function U.toggle()
    U.create();U.frame:SetShown(not U.frame:IsShown());U.dirty=true
    U.update()
end

local function fillList(page)
    local catalog=M.catalog(G.profiles())
    local list={};local query=page.search:GetText()
    for _,recipe in ipairs(catalog) do
        if M.matches(recipe,query) then list[#list+1]=recipe end
    end
    page.filtered=list
    local categories=S.Workshop.categoryIndex()
    page.list:set(list,function(recipe) return {U.recipePath(recipe,categories)} end,function(recipe)
        local own=S.character.professions[recipe.professionID]
        local known=own and own.recipes[recipe.id]
        return (known and known.learned and "|cff63d78c[+]|r " or "")..recipe.name
    end,function(recipe) return recipe.id end,page.selected,"GUILD",query)
    local recipe=chosen(page)
    if recipe then page.title:SetText(recipe.name) else
        page.title:SetText(#list==0 and "Noch keine passenden Rezepte" or "Rezept auswählen")
        page.ownCard:Hide();page.memberFilter:Hide();page.memberSummary:SetText("")
        page.details:set("Öffne dein Berufsfenster zum Erfassen. Andere Gildencharaktere müssen ihre Berufe ebenfalls öffnen.\n\nRezeptgegenstand ins Suchfeld ziehen oder seinen Link einfügen und Enter drücken. Das Addon sucht nach dem Namen; den passenden Eintrag anschließend auswählen.")
        if page.memberCount then page.memberCount:SetText("") end
    end
    return recipe
end

local function guildDetails(page,recipe)
    local profiles=G.profiles();local now=time()
    local colors={known="ff63d78c",missing="fff08b83",stale="ffe7bd65",unknown="ff9caabd"}
    local function describe(name)
        local profile=profiles[name]
        local status,label=M.recipeStatus(recipe,profile,now)
        local profession=profile and profile.professions[recipe.professionID]
        return {name=name,status=status,label=colored(label,colors[status])
            ..(profession and (" · "..profession.rank.."/"..profession.maximum) or ""),
            scannedAt=profession and profession.scannedAt,
            online=G.isOnline(name)}
    end
    local own=describe(S.me)
    page.ownCard:Show();page.ownName:SetText("Du · "..S.me);page.ownStatus:SetText(own.label)
    page.ownScan:SetText(own.scannedAt and ("Beruf erfasst: "..stamp(own.scannedAt)) or "Öffne dein Berufsfenster, um die Daten zu erfassen.")
    local counts={known=0,missing=0,stale=0,unknown=0};local total=1;local rows={}
    local filter=page.memberFilterValue or "data"
    for name in pairs(G.roster) do
        if name~=S.me then
            total=total+1;local row=describe(name);counts[row.status]=counts[row.status]+1
            if filter=="all" or filter==row.status or (filter=="data" and row.status~="unknown") then rows[#rows+1]=row end
        end
    end
    local priority={missing=1,known=2,stale=3,unknown=4}
    table.sort(rows,function(a,b)
        if a.status~=b.status then return priority[a.status]<priority[b.status] end
        if a.online~=b.online then return a.online==true end
        return a.name<b.name
    end)
    local filters={data="Mit Rezeptdaten",all="Alle Mitglieder",known="Kennt das Rezept",missing="Rezept fehlt",stale="Veraltete Daten",unknown="Ohne Rezeptdaten"}
    page.memberFilter:Show();page.memberFilter.label:SetText(filters[filter].."  v")
    page.memberSummary:SetText(counts.known.." kennt · "..counts.missing.." fehlt\n"..counts.stale.." veraltet · "..counts.unknown.." ohne Daten")
    local maxPage=math.max(1,math.ceil(#rows/4));page.memberPage=math.max(1,math.min(page.memberPage,maxPage))
    local lines={}
    for i=(page.memberPage-1)*4+1,math.min(#rows,page.memberPage*4) do
        local row=rows[i]
        lines[#lines+1]=row.name..(row.online and " · online" or " · offline")
        lines[#lines+1]=row.label
        if row.scannedAt then lines[#lines+1]="Erfasst: "..stamp(row.scannedAt) end
        lines[#lines+1]=""
    end
    if #lines==0 then lines[1]="Keine weiteren Mitglieder mit passenden Rezeptdaten. Andere Charaktere müssen das Addon installiert und ihre Berufe geöffnet haben." end
    page.details:set(table.concat(lines,"\n"))
    page.memberCount:SetText(total.." Charaktere · "..#rows.." Treffer · "..page.memberPage.."/"..maxPage)
end

function U.update()
    if U.badgeDirty and U.refreshOrderBadge then U.badgeDirty=false;U.refreshOrderBadge() end
    if not U.frame or not U.frame:IsShown() or not U.dirty then return end
    U.dirty=false
    if not S.Access.canReadTab(U.tab) then U.select(1);return end
    U.guildLabel:SetText((G.guildName or "Keine Gilde").." · "..S.me.." · WoW Forever")
    U.sidebarName:SetText(S.me or "")
    U.statusLabel:SetText(S.notice or "Öffne deine Berufe, damit die Gilde deinen Rezeptstand erhält.")
    local page=U.pages[U.tab]
    if not page.built then return end
    if U.tab==1 then
        updateHome(page)
    elseif U.tab==2 then U.updateWorkshop(page)
    elseif U.tab==3 then U.updateOrders(page)
    elseif U.tab==4 then
        local recipe=fillList(page)
        if recipe then
            guildDetails(page,recipe)
        end
    elseif U.tab==5 then U.updateEnchantments(page)
    elseif U.tab==6 then U.updateCalendar(page)
    elseif U.tab==7 then U.updateAdmin(page)
    elseif U.tab==8 then
        updateSettings(page)
    end
end

local monthNames={"Januar","Februar","März","April","Mai","Juni","Juli","August","September","Oktober","November","Dezember"}
local normalBorder=theme.border
local function dayKey(day) return day.year*10000+day.month*100+day.day end
local function dateBounds()
    local now=time()
    return date("*t",now),date("*t",now+90*86400)
end
local function changeEventDate(f,delta)
    local day,month,year=f.dateInput:GetText():match("^(%d%d)%.(%d%d)%.(%d%d%d%d)$")
    day,month,year=tonumber(day),tonumber(month),tonumber(year)
    if not M.number(year,2020,2100) or not M.number(month,1,12) or not M.number(day,1,M.month(year,month)) then
        f.validation:SetText("Bitte Datum als TT.MM.JJJJ eingeben.");return
    end
    day=day+delta
    if day<1 then
        month=month-1;if month==0 then year=year-1;month=12 end
        day=M.month(year,month)
    elseif day>M.month(year,month) then
        day=1;month=month+1;if month==13 then year=year+1;month=1 end
    end
    local first,last=dateBounds();local key=dayKey({year=year,month=month,day=day})
    if key<dayKey(first) or key>dayKey(last) then
        f.validation:SetText("Termine sind bis zu 90 Tage im Voraus möglich.");return
    end
    f.dateInput:SetText(string.format("%02d.%02d.%04d",day,month,year));f.validation:SetText("")
end

local function changeEventTime(f,delta)
    local hour,minute=f.timeInput:GetText():match("^(%d%d):(%d%d)$")
    hour,minute=tonumber(hour),tonumber(minute)
    if not M.number(hour,0,23) or not M.number(minute,0,59) then
        f.validation:SetText("Bitte Uhrzeit als HH:MM eingeben.");return
    end
    local minutes=(hour*60+minute+delta)%1440
    f.timeInput:SetText(string.format("%02d:%02d",math.floor(minutes/60),minutes%60));f.validation:SetText("")
end

local function updateInstanceList(f)
    local event=f.kind=="EVENT"
    local query=f.instanceSearch:GetText()
    local rows={}
    if not event then
        for _,instance in ipairs(C.instanceCatalog(f.kind)) do
            if M.instanceMatches(instance,query) then rows[#rows+1]=instance end
        end
    end
    -- Keep custom instances available when browsing or when a search has no matches.
    local showCustom=not event and (not query:find("%S") or #rows==0)
    local count=#rows+(showCustom and 1 or 0)
    local size=#f.instanceRows
    local pages=math.max(1,math.ceil(count/size))
    f.instancePage=math.max(1,math.min(f.instancePage,pages))
    f.instanceCount:SetShown(not event);f.instancePrev:SetShown(not event);f.instanceNext:SetShown(not event)
    f.instanceCount:SetText(#rows.." Treffer · "..f.instancePage.." / "..pages)
    f.instancePrev:SetEnabled(f.instancePage>1);f.instanceNext:SetEnabled(f.instancePage<pages)
    for i,b in ipairs(f.instanceRows) do
        local n=(f.instancePage-1)*size+i
        b.instance=rows[n];b.custom=showCustom and n==count
        b:SetShown(b.instance~=nil or b.custom)
        if b.instance or b.custom then
            b.label:SetText(b.instance and (b.instance.name.." · "..b.instance.capacity.." Spieler") or "Andere Instanz")
            local selected=b.instance and f.instance and b.instance.id==f.instance.id or b.custom and f.customInstance
            b:SetBackdropBorderColor(unpack(selected and gold or normalBorder))
        end
    end
end

local function updateEventKind(f)
    local custom=f.kind=="EVENT" or f.customInstance
    local event=f.kind=="EVENT"
    f.titleInput:SetShown(custom);f.titleInput.hint:SetShown(custom)
    f.titleInput.hint:SetText(event and "Eventtitel" or "Name der Instanz")
    f.capacityButton:SetShown(not event and custom);f.capacityLabel:SetShown(not event and custom)
    f.capacityButton.label:SetText(tostring(f.capacity or (f.kind=="RAID" and 40 or 5)))
    f.instanceSummary:SetShown(not custom)
    local instance=f.instance
    if instance then
        f.instanceSummary:SetText(instance.name.."\n"..instance.capacity.." Plätze · "..(f.kind=="RAID" and 5 or 2).." Reserve"
            ..(f.kind=="DUNGEON" and instance.capacity==5 and "\n1 Tank · 1 Heiler · 3 Schaden" or ""))
    else f.instanceSummary:SetText("Bitte rechts eine Instanz auswählen.") end
    for _,b in ipairs(f.kindButtons) do b:SetBackdropBorderColor(unpack(b.kind==f.kind and gold or normalBorder)) end
    f.instanceHeading:SetText(event and "Gemeinsames Gildenevent" or f.kind=="RAID" and "Raid auswählen" or "Dungeon auswählen")
    f.instanceHint:SetShown(event)
    f.instanceSearch:SetShown(not event);f.instanceSearch.hint:SetShown(not event)
    f.instanceSearch.hint:SetText(f.kind=="RAID" and "Raid suchen (Name)" or "Dungeon suchen (Name)")
    updateInstanceList(f)
end

local function createEventEditor()
    local f=CreateFrame("Frame",nil,U.frame,"BackdropTemplate")
    f:Hide();f:SetSize(830,490);f:SetPoint("CENTER");f:SetFrameStrata("DIALOG");f:EnableMouse(true)
    paint(f,unpack(theme.surface))
    f.heading=text(f,24,16,550,30,"Termin anlegen",gold,20)
    text(f,24,57,340,20,"Terminart",muted,12)
    f.kindButtons={}
    for i,kind in ipairs({"DUNGEON","RAID","EVENT"}) do
        local b=button(f,24+(i-1)*119,78,112,32,M.kinds[kind],function(self)
            if f.kind==self.kind then return end
            f.kind=self.kind;f.instance=nil;f.customInstance=false;f.instancePage=1
            f.capacity=f.kind=="RAID" and 40 or 5;f.titleInput:SetText("");f.validation:SetText("")
            f.instanceSearch:ClearFocus();f.instanceSearch:SetText("");updateEventKind(f)
        end)
        b.kind=kind;f.kindButtons[i]=b
    end
    f.dateInput=edit(f,24,151,154,"Datum (TT.MM.JJJJ)",10)
    f.datePrev=button(f,187,149,82,30,"-1 Tag",function() changeEventDate(f,-1) end)
    f.dateNext=button(f,278,149,82,30,"+1 Tag",function() changeEventDate(f,1) end)
    f.timeInput=edit(f,24,218,154,"Uhrzeit (HH:MM)",5)
    f.timePrev=button(f,187,216,82,30,"-15 Min.",function() changeEventTime(f,-15) end)
    f.timeNext=button(f,278,216,82,30,"+15 Min.",function() changeEventTime(f,15) end)
    f.titleInput=edit(f,24,285,230,"Eventtitel",80)
    f.instanceSummary=text(f,24,267,344,66,"",gold,13)
    f.capacityLabel=text(f,264,266,110,18,"Gruppengröße",muted,12)
    f.capacityButton=button(f,264,283,96,30,"",function()
        local sizes=f.kind=="RAID" and {10,20,40} or {5,10}
        local selected=1
        for i,size in ipairs(sizes) do if f.capacity==size then selected=i%#sizes+1;break end end
        f.capacity=sizes[selected];updateEventKind(f)
    end)
    f.noteInput=edit(f,24,365,336,"Hinweis (optional)",180)
    f.instanceHeading=text(f,410,57,390,26,"",gold,16)
    f.instanceHint=text(f,410,99,390,100,"Wähle Datum und Uhrzeit und gib links einen Titel für das Event ein.",muted,14)
    f.instanceSearch=edit(f,410,111,390,"Dungeon suchen (Name)",80)
    f.instanceRows={}
    for i=1,6 do
        local b=button(f,410,144+(i-1)*37,390,34,"",function(self)
            if not self.instance and not self.custom then return end
            f.instance=self.instance;f.customInstance=self.custom==true
            if self.instance then f.capacity=self.instance.capacity
            else f.capacity=f.kind=="RAID" and 40 or 5;f.titleInput:SetText("") end
            f.validation:SetText("");updateEventKind(f)
        end)
        b.label:SetJustifyH("LEFT");f.instanceRows[i]=b
    end
    f.instancePrev=button(f,410,371,62,30,"<",function() f.instancePage=f.instancePage-1;updateInstanceList(f) end)
    f.instanceNext=button(f,738,371,62,30,">",function() f.instancePage=f.instancePage+1;updateInstanceList(f) end)
    f.instanceCount=text(f,486,378,238,22,"",muted,12);f.instanceCount:SetJustifyH("CENTER")
    f.instanceSearch:SetScript("OnTextChanged",function() f.instancePage=1;updateInstanceList(f) end)
    f.instanceSearch:SetScript("OnEnterPressed",function(self) self:ClearFocus() end)
    f.validation=text(f,24,405,776,34,"",muted,12)
    f.save=button(f,24,445,374,34,"Speichern",function()
        local when=C.parseDate(f.dateInput:GetText().." "..f.timeInput:GetText(),time())
        if not when then f.validation:SetText("Bitte einen zukünftigen Termin innerhalb der nächsten 90 Tage wählen.");return end
        if f.kind~="EVENT" and not f.instance and not f.customInstance then
            f.validation:SetText("Bitte zuerst eine Instanz auswählen.");return
        end
        local title=f.instance and f.instance.name or f.titleInput:GetText()
        local id=f.instance and f.instance.id
        local ok,notice
        if f.eventID then ok,notice=G.updateEvent(f.eventID,title,when,f.noteInput:GetText(),f.kind,id,f.capacity)
        else ok,notice=G.createEvent(title,when,f.noteInput:GetText(),f.kind,id,f.capacity) end
        S.status(notice)
        if ok then
            local page=U.pages[6];local day=date("*t",when)
            page.year=day.year;page.month=day.month;page.day=day.day;page.selected=f.eventID;page.eventPage=1
            f:Hide();U.dirty=true;U.update()
        else f.validation:SetText(notice) end
    end)
    f.cancel=button(f,426,445,374,34,"Abbrechen",function() f:Hide() end)
    f.delete=button(f,617,12,183,30,"Termin löschen",function()
        if f.eventID then G.removeEvent(f.eventID);f:Hide() end
    end)
    U.deleteEventButton=f.delete
    f:SetScript("OnHide",function()
        f.titleInput:ClearFocus();f.dateInput:ClearFocus();f.timeInput:ClearFocus();f.noteInput:ClearFocus();f.instanceSearch:ClearFocus()
    end)
    return f
end

function U.openEventEditor(day,event)
    if not G.key then S.status("Für Gildentermine musst du in einer Gilde sein.");return end
    if not S.Access.can("calendarWrite") then S.status("Dein Gildenrang hat kein Schreibrecht für Termine.");return end
    if not U.editor then U.editor=createEventEditor() end
    local f=U.editor
    f.eventID=event and event.id;f.kind=event and event.kind or "DUNGEON"
    f.instance=event and C.calendarInstance(f.kind,event.instanceID,event.title) or nil
    f.customInstance=event~=nil and f.kind~="EVENT" and not f.instance
    f.capacity=event and event.capacity or (f.kind=="RAID" and 40 or 5)
    f.instanceSearch:SetText("");f.instancePage=1
    if f.instance or f.customInstance then
        local rows=C.instanceCatalog(f.kind);local n=#rows+1
        for i,instance in ipairs(rows) do if f.instance and instance.id==f.instance.id then n=i;break end end
        f.instancePage=math.ceil(n/#f.instanceRows)
    end
    f.heading:SetText(event and "Eigenen Termin bearbeiten" or "Termin anlegen")
    f.titleInput:SetText(event and event.title or "")
    f.noteInput:SetText(event and event.note or "")
    local today,last=dateBounds();local chosenDay=event and date("*t",event.startAt) or day or today
    if not event and (dayKey(chosenDay)<dayKey(today) or dayKey(chosenDay)>dayKey(last)) then chosenDay=today end
    local hour=event and chosenDay.hour or 20;local minute=event and chosenDay.min or 0
    if not event and dayKey(chosenDay)==dayKey(today) and today.hour*60+today.min>=1200 then
        chosenDay=date("*t",time()+3600);hour=chosenDay.hour;minute=chosenDay.min
    end
    f.dateInput:SetText(string.format("%02d.%02d.%04d",chosenDay.day,chosenDay.month,chosenDay.year))
    f.timeInput:SetText(string.format("%02d:%02d",hour,minute))
    f.validation:SetText("");f.delete:SetShown(f.eventID~=nil);updateEventKind(f)
    f:Show()
end

local calendarRoles={"TANK","HEALER","DAMAGER"}
local classes={WARRIOR={"Krieger","Warrior","ffc79c6e"},PALADIN={"Paladin","Paladin","fff58cba"},HUNTER={"Jäger","Hunter","ffabd473"},
    ROGUE={"Schurke","Rogue","fffff569"},PRIEST={"Priester","Priest","ffffffff"},SHAMAN={"Schamane","Shaman","ff65a6ff"},MAGE={"Magier","Mage","ff69ccf0"},
    WARLOCK={"Hexenmeister","Warlock","ffa294df"},DRUID={"Druide","Druid","ffff9b47"},DEATHKNIGHT={"Todesritter","DeathKnight","ffff6b83"},
    MONK={"Mönch","Monk","ff00ff96"},DEMONHUNTER={"Dämonenjäger","DemonHunter","ffc681e3"},EVOKER={"Rufer","Evoker","ff69bda9"}}
local function participantClass(name)
    local member=G.roster[name]
    if not member then return nil end
    local class=classes[type(member.classFile)=="string" and member.classFile:upper() or ""]
    if not class and member.className then
        for _,definition in pairs(classes) do
            if member.className==definition[1] or member.className==definition[2] then class=definition;break end
        end
    end
    return class
end
local function participantLine(signup)
    local class=participantClass(signup.name)
    if not class then return signup.name.." · Klasse unbekannt" end
    return "|TInterface\\Icons\\ClassIcon_"..class[2]..":16:16|t "..colored(signup.name.." · "..class[1],class[3])
end
local function classSummary(event)
    local counts={}
    for _,signup in ipairs(event.signups) do
        if signup.status=="main" then
            local class=participantClass(signup.name);local label=class and class[1] or "Unbekannt"
            counts[label]=(counts[label] or 0)+1
        end
    end
    local summary={};for class,count in pairs(counts) do summary[#summary+1]=class.." ×"..count end;table.sort(summary)
    return table.concat(summary," · ")
end
local function eventOccupancy(event)
    if event.capacity then return event.mainCount.."/"..event.capacity.." Plätze · "..event.reserveCount.."/"..event.reserveLimit.." Reserve" end
    return event.mainCount.." angemeldet"
end
local function calendarEventLines(event)
    local lines={event.title,M.kinds[event.kind].." · "..stamp(event.startAt),"Ersteller: "..event.owner}
    lines[#lines+1]=eventOccupancy(event)
    local limits=event.kind=="DUNGEON" and event.capacity==5 and {TANK=1,HEALER=1,DAMAGER=3}
    local names={TANK={},HEALER={},DAMAGER={}};local reserve,overflow={},{}
    for _,signup in ipairs(event.signups) do
        if signup.status=="main" then
            local group=names[signup.role];group[#group+1]=participantLine(signup)
        elseif signup.status=="reserve" then reserve[#reserve+1]=roleNames[signup.role].." · "..participantLine(signup)
        elseif signup.status=="overflow" then overflow[#overflow+1]=roleNames[signup.role].." · "..participantLine(signup) end
    end
    local summary=classSummary(event)
    if summary~="" then lines[#lines+1]="Klassen · "..summary end
    for _,role in ipairs(calendarRoles) do
        local group=names[role]
        local count=tostring(#group)..(limits and "/"..limits[role] or "")
        lines[#lines+1]=roleNames[role].." ("..count..")"..(#group==0 and " · frei" or "")
        for _,participant in ipairs(group) do lines[#lines+1]=participant end
    end
    if #reserve>0 then
        lines[#lines+1]="Reserve:"
        for _,name in ipairs(reserve) do lines[#lines+1]=name end
    end
    if #overflow>0 then
        lines[#lines+1]="Ohne Zusage:"
        for _,name in ipairs(overflow) do lines[#lines+1]=name end
    end
    if event.note and event.note~="" then lines[#lines+1]="Hinweis: "..event.note end
    return lines
end

-- Reuse each existing day/row button as its mouse target; no nested icon frames.
local function calendarTooltip(widget,events)
    if not events or #events==0 then return end
    GameTooltip:SetOwner(widget,"ANCHOR_RIGHT")
    GameTooltip:SetText(#events==1 and events[1].title or "Termine an diesem Tag")
    for i=1,math.min(3,#events) do
        local lines=calendarEventLines(events[i])
        if #events>1 then GameTooltip:AddLine(lines[1],unpack(gold)) end
        for n=2,#lines do GameTooltip:AddLine(lines[n],.93,.94,.97,true) end
    end
    if #events>3 then GameTooltip:AddLine("Weitere Termine: Tag anklicken",unpack(muted)) end
    GameTooltip:Show()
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
    page.heading=text(page,70,12,318,30,"",gold,22)
    button(page,396,7,100,32,"Heute",function()
        local now=date("*t",time());page.year=now.year;page.month=now.month;page.day=now.day
        page.selected=nil;page.eventPage=1;U.dirty=true
    end)
    button(page,514,7,44,32,">",function() moveMonth(1) end)
    for i,day in ipairs({"Mo","Di","Mi","Do","Fr","Sa","So"}) do text(page,15+(i-1)*79,57,73,22,day,muted,13) end
    page.cells={}
    for i=1,42 do
        local b=button(page,8+((i-1)%7)*79,87+math.floor((i-1)/7)*66,76,63,"",function(self)
            if self.day then page.day=self.day;page.selected=nil;page.eventPage=1;U.dirty=true end
        end)
        b.label:SetJustifyH("LEFT");b.label:SetJustifyV("TOP");b.label:SetFont(STANDARD_TEXT_FONT,12)
        b:SetScript("OnEnter",function(self)
            self:SetBackdropBorderColor(unpack(gold));calendarTooltip(self,self.events)
        end)
        b:SetScript("OnLeave",function(self)
            self:SetBackdropBorderColor(unpack(self.day==page.day and gold or theme.separator));GameTooltip:Hide()
        end)
        page.cells[i]=b
    end
    text(page,8,501,550,35,"Dungeon · Raid · Event  |  Alle Zeiten sind lokale PC-Zeit.\nTermine bleiben bis 24 Stunden nach Beginn sichtbar.",muted,12)
    page.dayHeading=text(page,578,10,418,30,"",gold,18)
    page.eventRows={}
    for i=1,2 do
        local b=button(page,578,40+(i-1)*28,418,26,"",function(self) page.selected=self.event.id;U.dirty=true end)
        b.label:ClearAllPoints();b.label:SetPoint("TOPLEFT",8,-4);b.label:SetSize(402,22);b.label:SetJustifyH("LEFT")
        b:SetScript("OnEnter",function(self)
            self:SetBackdropBorderColor(unpack(gold));if self.event then calendarTooltip(self,{self.event}) end
        end)
        b:SetScript("OnLeave",function(self) self:SetBackdropBorderColor(unpack(normalBorder));GameTooltip:Hide() end)
        page.eventRows[i]=b
    end
    button(page,578,100,42,26,"<",function() page.eventPage=math.max(1,page.eventPage-1);U.dirty=true end)
    page.eventCount=text(page,638,106,280,22,"",muted,12)
    button(page,954,100,42,26,">",function() page.eventPage=page.eventPage+1;U.dirty=true end)
    page.detail=scrollText(page,578,136,408,58)
    page.participantHeading=text(page,578,199,160,20,"Teilnehmer",gold,15)
    page.participantCount=text(page,747,200,120,19,"",muted,12)
    local function moveParticipants(delta)
        page.participantOffset=math.max(1,(page.participantOffset or 1)+delta);U.dirty=true
    end
    page.participantPrev=button(page,924,195,32,22,"<",function() moveParticipants(-5) end)
    page.participantNext=button(page,964,195,32,22,">",function() moveParticipants(5) end)
    page.participantList=panel(page,578,221,418,189);page.participantRows={}
    page.participantList:EnableMouseWheel(true);page.participantList:SetScript("OnMouseWheel",function(_,delta) moveParticipants(-delta*3) end)
    for i=1,5 do
        local row=panel(page.participantList,1,1+(i-1)*37,416,36)
        row.icon=text(row,8,3,33,32,"",white,13)
        row.name=text(row,47,3,235,18,"",white,14)
        row.class=text(row,47,20,236,16,"",muted,11)
        row.role=text(row,287,3,120,18,"",gold,13);row.role:SetJustifyH("RIGHT")
        row.status=text(row,287,20,120,16,"",muted,11);row.status:SetJustifyH("RIGHT")
        row:EnableMouseWheel(true);row:SetScript("OnMouseWheel",function(_,delta) moveParticipants(-delta*3) end)
        page.participantRows[i]=row
    end
    page.invite=button(page,578,417,418,28,"Teilnehmer einladen",function()
        local _,notice=G.inviteEvent(page.selected);S.status(notice)
    end)
    page.invite:SetScript("OnEnter",function(self)
        self:SetBackdropBorderColor(unpack(gold));GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
        GameTooltip:SetText("Teilnehmer einladen");GameTooltip:AddLine("Alle bestätigten, online befindlichen Teilnehmer einladen. Reserveplätze bleiben frei.",.93,.94,.97,true);GameTooltip:Show()
    end)
    page.invite:SetScript("OnLeave",function(self) self:SetBackdropBorderColor(unpack(normalBorder));GameTooltip:Hide() end)
    for i,role in ipairs(calendarRoles) do
        button(page,578+(i-1)*142,450,134,30,roleNames[role],function()
            local _,notice=G.signup(page.selected,role);S.status(notice)
        end)
    end
    page.new=button(page,578,492,134,30,"Neu",function()
        U.openEventEditor({year=page.year,month=page.month,day=page.day})
    end)
    page.edit=button(page,720,492,134,30,"Bearbeiten",function()
        if page.selectedEvent and page.selectedEvent.owner==S.me then U.openEventEditor(nil,page.selectedEvent) end
    end)
    button(page,862,492,134,30,"Abmelden",function() local _,notice=G.signup(page.selected,nil);S.status(notice) end)
end

local function calendarSymbol(event,size)
    return "|T"..C.calendarIcon(event)..":"..size..":"..size.."|t"
end

local function updateParticipants(page,event)
    local rows={}
    if event then
        for _,status in ipairs({"main","reserve","overflow"}) do
            for _,role in ipairs(calendarRoles) do
                for _,signup in ipairs(event.signups) do
                    if signup.status==status and signup.role==role then rows[#rows+1]=signup end
                end
            end
        end
    end
    local visible=event~=nil
    for _,widget in ipairs({page.participantList,page.participantHeading,page.participantCount,page.participantPrev,page.participantNext}) do widget:SetShown(visible) end
    local size=#page.participantRows
    local offset=math.max(1,math.min(page.participantOffset or 1,math.max(1,#rows-size+1)))
    page.participantOffset=offset
    page.participantCount:SetText(#rows>0 and (offset.."–"..math.min(#rows,offset+size-1).." / "..#rows) or "0 Anmeldungen")
    page.participantPrev:SetEnabled(offset>1);page.participantNext:SetEnabled(offset+size<=#rows)
    for i,row in ipairs(page.participantRows) do
        local signup=rows[offset+i-1];row:SetShown(signup~=nil)
        if signup then
            local class=participantClass(signup.name);local member=G.roster[signup.name]
            local icon=class and "Interface\\Icons\\ClassIcon_"..class[2] or "Interface\\Icons\\INV_Misc_QuestionMark"
            row.icon:SetText("|T"..icon..":29:29|t")
            row.name:SetText(class and colored(signup.name,class[3]) or signup.name)
            local level=member and member.level
            if issecretvalue and issecretvalue(level) then level=nil end
            row.class:SetText((type(level)=="number" and "Stufe "..level.." · " or "")..(class and class[1] or "Klasse unbekannt"))
            row.role:SetText(roleNames[signup.role])
            row.status:SetText(signup.status=="main" and "Bestätigt" or signup.status=="reserve" and "Reserve" or "Ohne Zusage")
            rowStyle(row,signup.name==S.me,false,i%2==0)
        end
    end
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
        b.events=b.day and monthEvents[b.day] or nil
        b:SetShown(b.day~=nil)
        if b.day then
            local events=b.events or {}
            local count=#events
            local label=tostring(day)
            if count>0 then
                local symbols={}
                for n=1,math.min(3,count) do symbols[n]=calendarSymbol(events[n],18) end
                label=label.."\n"..count.." Termin"..(count==1 and "" or "e").."\n"..table.concat(symbols," ")
            end
            b.label:SetText(label)
            rowStyle(b,day==page.day,false,i%2==0)
        end
    end
    local eventRows=#page.eventRows
    page.eventPage=math.min(page.eventPage,math.max(1,math.ceil(#dayEvents/eventRows)))
    page.eventCount:SetText(#dayEvents.." Termine · "..page.eventPage.." / "..math.max(1,math.ceil(#dayEvents/eventRows)))
    local selected
    for _,event in ipairs(dayEvents) do if event.id==page.selected then selected=event end end
    if not selected and #dayEvents>0 then selected=dayEvents[1];page.selected=selected.id end
    page.selectedEvent=selected
    local ownSelected=selected~=nil and selected.owner==S.me
    page.edit:SetShown(ownSelected);page.invite:SetShown(selected~=nil)
    page.invite:SetEnabled(selected~=nil and selected.mainCount>0)
    for i,b in ipairs(page.eventRows) do
        local event=dayEvents[(page.eventPage-1)*eventRows+i];b.event=event;b:SetShown(event~=nil)
        if event then
            b.label:SetText(calendarSymbol(event,18).."  "..date("%H:%M",event.startAt).." · "..event.title)
            rowStyle(b,event.id==page.selected,false,i%2==0)
        end
    end
    if not selected then
        page.detailEventID=nil;C.call(page.detail.scroll.SetVerticalScroll,page.detail.scroll,0)
        page.detail.scroll:SetHeight(233);page.detail:set("Kein Termin an diesem Tag.\n\nMit „Neu“ einen Dungeon, Raid oder ein anderes Gildenevent eintragen.")
        updateParticipants(page,nil);return
    end
    local summary={"Ersteller: "..selected.owner.." · "..eventOccupancy(selected)}
    local roleCounts=selected.roleCounts
    local limits=selected.kind=="DUNGEON" and selected.capacity==5
    summary[#summary+1]="Tank "..roleCounts.TANK..(limits and "/1" or "").." · Heiler "..roleCounts.HEALER..(limits and "/1" or "").." · Schaden "..roleCounts.DAMAGER..(limits and "/3" or "")
    local classes=classSummary(selected);if classes~="" then summary[#summary+1]="Klassen · "..classes end
    if selected.note and selected.note~="" then summary[#summary+1]="Hinweis: "..selected.note end
    page.detail.scroll:SetHeight(58);page.detail:set(table.concat(summary,"\n"))
    if page.detailEventID~=selected.id then
        page.detailEventID=selected.id;page.participantOffset=1;C.call(page.detail.scroll.SetVerticalScroll,page.detail.scroll,0)
    end
    updateParticipants(page,selected)
end

function U.calendarWarning(event,phase)
    U.calendarWarnings=U.calendarWarnings or {}
    U.calendarWarnings[#U.calendarWarnings+1]={event=event,phase=phase}
    if not U.calendarWarningFrame then
        local f=CreateFrame("Frame",nil,UIParent,"BackdropTemplate")
        U.calendarWarningFrame=f;f:SetSize(710,104);f:SetPoint("TOP",UIParent,"TOP",0,-150)
        f:SetFrameStrata("FULLSCREEN_DIALOG");f:SetClampedToScreen(true);paint(f,.06,.035,.06,.94)
        f.icon=image(f,18,18,68,68)
        f.title=text(f,104,13,580,30,"",gold,21)
        f.message=text(f,104,47,580,48,"",white,17)
        f:Hide()
        function f:nextWarning()
            local notice=table.remove(U.calendarWarnings,1)
            if not notice then self:Hide();self:SetScript("OnUpdate",nil);return end
            local e=notice.event
            self.icon:SetTexture(C.calendarIcon(e))
            self.title:SetText((e.kind=="RAID" and "RAID" or "GILDENEVENT")..(notice.phase=="today" and " HEUTE" or " MORGEN"))
            self.message:SetText(e.title.."\n"..stamp(e.startAt))
            self.remaining=8;self:Show()
            self:SetScript("OnUpdate",function(frame,elapsed)
                frame.remaining=frame.remaining-elapsed
                if frame.remaining<=0 then frame:nextWarning() end
            end)
        end
    end
    local f=U.calendarWarningFrame
    if not f:IsShown() then f:nextWarning() end
end

function U.adminPage(page)
    page.mode="inactive";page.page=1
    text(page,15,12,950,30,"Gildenverwaltung",gold,22)
    button(page,15,62,220,32,"Inaktive Charaktere",function() page.mode="inactive";U.dirty=true end)
    button(page,251,62,220,32,"Rangrechte",function() page.mode="permissions";U.dirty=true end)
    page.inactive=CreateFrame("Frame",nil,page);page.inactive:SetPoint("TOPLEFT",0,-116);page.inactive:SetSize(1000,420)
    page.permissions=CreateFrame("Frame",nil,page);page.permissions:SetPoint("TOPLEFT",0,-116);page.permissions:SetSize(1000,420)
    local body=page.inactive
    page.days=edit(body,24,31,90,"Länger offline als (Tage)",4);page.days:SetText("30");page.days:SetNumeric(true);page.days.hint:SetWidth(232)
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
    local descriptions={"Gildenrezepte lesen","Eigenen Rezeptstand teilen","Kalender lesen","Eigene Termine und Anmeldungen schreiben","Adminbereich lesen"}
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
        local rows,unknown=M.inactive(G.roster,days,G.isOnline)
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
